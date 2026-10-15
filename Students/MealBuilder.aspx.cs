using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.HtmlControls;
using System.Web.UI.WebControls;

namespace LearningHub.Students
{
    public partial class MealBuilder : System.Web.UI.Page
    {
        private const decimal DailyCalories = 2000m;
        private const decimal DailyProtein = 50m;
        private const decimal DailyCarbs = 275m;
        private const decimal DailyFat = 78m;

        private Dictionary<int, decimal> Plate
        {
            get
            {
                var plate = Session["MealPlate"] as Dictionary<int, decimal>;
                if (plate == null)
                {
                    plate = new Dictionary<int, decimal>();
                    Session["MealPlate"] = plate;
                }
                return plate;
            }
        }

        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session))
            {
                Response.Redirect("~/Account/Login.aspx");
                return;
            }

            if (!IsPostBack)
            {
                BindCategories();
            }

            BindFoods();
            BindPlate();
        }

        private void BindCategories()
        {
            ddlFilter.DataSource = DBHelper.ExecuteQuery(
                "SELECT FoodCategoryID, CategoryName FROM FoodCategories ORDER BY CategoryName");
            ddlFilter.DataTextField = "CategoryName";
            ddlFilter.DataValueField = "FoodCategoryID";
            ddlFilter.DataBind();
            ddlFilter.Items.Insert(0, new ListItem("All categories", "0"));
        }

        private void BindFoods()
        {
            int categoryId;
            if (!int.TryParse(ddlFilter.SelectedValue, out categoryId)) categoryId = 0;

            DataTable foods = DBHelper.ExecuteQuery(
                @"SELECT f.FoodItemID, f.FoodName, f.ServingDescription, f.Calories,
                         f.ProteinGrams, f.CarbsGrams, f.FatGrams, c.CategoryName
                  FROM FoodItems f JOIN FoodCategories c ON c.FoodCategoryID = f.FoodCategoryID
                  WHERE @CategoryId = 0 OR f.FoodCategoryID = @CategoryId
                  ORDER BY f.FoodName",
                new SqlParameter("@CategoryId", SqlDbType.Int) { Value = categoryId });

            rptFoods.DataSource = foods;
            rptFoods.DataBind();
            pnlNoFoods.Visible = foods.Rows.Count == 0;
        }

        protected void AddFood_Command(object sender, CommandEventArgs e)
        {
            int foodId;
            if (!int.TryParse(Convert.ToString(e.CommandArgument), out foodId) || !FoodExists(foodId))
            {
                lblMessage.Text = "This ingredient is no longer available.";
                return;
            }

            decimal current;
            Plate.TryGetValue(foodId, out current);
            if (current >= 100m)
            {
                lblMessage.Text = "One ingredient cannot exceed 100 servings.";
                return;
            }

            Plate[foodId] = current + 1m;
            lblMessage.Text = current == 0m
                ? "Ingredient added to your bowl."
                : "Another serving was added.";
            BindPlate();
        }

        protected void rptPlate_ItemCommand(object source, RepeaterCommandEventArgs e)
        {
            int foodId;
            if (!int.TryParse(Convert.ToString(e.CommandArgument), out foodId)) return;

            decimal servings;
            if (!Plate.TryGetValue(foodId, out servings)) return;

            switch (e.CommandName)
            {
                case "increase":
                    if (servings >= 100m)
                    {
                        lblMessage.Text = "One ingredient cannot exceed 100 servings.";
                    }
                    else
                    {
                        Plate[foodId] = servings + 1m;
                        lblMessage.Text = "Serving increased.";
                    }
                    break;
                case "decrease":
                    if (servings <= 1m)
                    {
                        Plate.Remove(foodId);
                        lblMessage.Text = "Ingredient removed from your bowl.";
                    }
                    else
                    {
                        Plate[foodId] = servings - 1m;
                        lblMessage.Text = "Serving decreased.";
                    }
                    break;
                case "remove":
                    Plate.Remove(foodId);
                    lblMessage.Text = "Ingredient removed from your bowl.";
                    break;
            }

            BindPlate();
        }

        private bool FoodExists(int foodId)
        {
            return Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM FoodItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = foodId })) > 0;
        }

        private void BindPlate()
        {
            DataTable result = CreatePlateTable();
            decimal calories = 0m;
            decimal protein = 0m;
            decimal carbs = 0m;
            decimal fat = 0m;
            decimal totalServings = 0m;

            DataTable foods = DBHelper.ExecuteQuery(
                "SELECT FoodItemID, FoodName, ServingDescription, Calories, ProteinGrams, CarbsGrams, FatGrams FROM FoodItems ORDER BY FoodName");

            var availableIds = new HashSet<int>();
            foreach (DataRow food in foods.Rows)
            {
                int id = Convert.ToInt32(food["FoodItemID"]);
                availableIds.Add(id);

                decimal servings;
                if (!Plate.TryGetValue(id, out servings)) continue;

                decimal rowCalories = Convert.ToDecimal(food["Calories"]) * servings;
                decimal rowProtein = Convert.ToDecimal(food["ProteinGrams"]) * servings;
                decimal rowCarbs = Convert.ToDecimal(food["CarbsGrams"]) * servings;
                decimal rowFat = Convert.ToDecimal(food["FatGrams"]) * servings;
                result.Rows.Add(id, food["FoodName"], food["ServingDescription"], servings,
                    rowCalories, rowProtein, rowCarbs, rowFat);

                calories += rowCalories;
                protein += rowProtein;
                carbs += rowCarbs;
                fat += rowFat;
                totalServings += servings;
            }

            RemoveUnavailableFoods(availableIds);
            rptPlate.DataSource = result;
            rptPlate.DataBind();

            int ingredientCount = result.Rows.Count;
            pnlEmptyPlate.Visible = ingredientCount == 0;
            lblIngredientCount.Text = ingredientCount + (ingredientCount == 1 ? " ingredient" : " ingredients");
            lblServingCount.Text = totalServings.ToString("0.##") + (totalServings == 1m ? " serving" : " servings");

            lblCalories.Text = calories.ToString("0.##");
            lblProtein.Text = protein.ToString("0.##");
            lblCarbs.Text = carbs.ToString("0.##");
            lblFat.Text = fat.ToString("0.##");

            SetProgress(barProtein, lblProteinPercent, protein, DailyProtein);
            SetProgress(barCarbs, lblCarbsPercent, carbs, DailyCarbs);
            SetProgress(barFat, lblFatPercent, fat, DailyFat);

            lblDailyValues.Text = Percent(calories, DailyCalories) + "% calories, " +
                Percent(protein, DailyProtein) + "% protein, " + Percent(carbs, DailyCarbs) +
                "% carbs, and " + Percent(fat, DailyFat) + "% fat.";

            imgBowl.ImageUrl = GetBowlImage(ingredientCount);
            imgBowl.AlternateText = GetBowlAltText(ingredientCount);
            lblBowlCaption.Text = GetBowlCaption(ingredientCount);
        }

        private static DataTable CreatePlateTable()
        {
            var result = new DataTable();
            result.Columns.Add("FoodItemID", typeof(int));
            result.Columns.Add("FoodName", typeof(string));
            result.Columns.Add("ServingDescription", typeof(string));
            result.Columns.Add("Servings", typeof(decimal));
            result.Columns.Add("Calories", typeof(decimal));
            result.Columns.Add("ProteinGrams", typeof(decimal));
            result.Columns.Add("CarbsGrams", typeof(decimal));
            result.Columns.Add("FatGrams", typeof(decimal));
            return result;
        }

        private void RemoveUnavailableFoods(HashSet<int> availableIds)
        {
            var missingIds = new List<int>();
            foreach (int foodId in Plate.Keys)
            {
                if (!availableIds.Contains(foodId)) missingIds.Add(foodId);
            }
            foreach (int foodId in missingIds) Plate.Remove(foodId);
        }

        private static void SetProgress(HtmlGenericControl bar, Label label, decimal value, decimal dailyValue)
        {
            decimal percentage = Math.Round(value * 100m / dailyValue, 0);
            decimal width = Math.Min(percentage, 100m);
            bar.Style["width"] = width.ToString("0") + "%";
            bar.Attributes["aria-valuenow"] = percentage.ToString("0");
            bar.Attributes["aria-valuemin"] = "0";
            bar.Attributes["aria-valuemax"] = "100";
            label.Text = percentage.ToString("0") + "%";
        }

        private static string Percent(decimal value, decimal dailyValue)
        {
            return Math.Round(value * 100m / dailyValue, 0).ToString("0");
        }

        private static string GetBowlImage(int ingredientCount)
        {
            if (ingredientCount == 0) return "~/Content/Images/MealBuilder/bowl-empty.png";
            if (ingredientCount <= 2) return "~/Content/Images/MealBuilder/bowl-light.png";
            if (ingredientCount <= 4) return "~/Content/Images/MealBuilder/bowl-medium.png";
            return "~/Content/Images/MealBuilder/bowl-full.png";
        }

        private static string GetBowlAltText(int ingredientCount)
        {
            if (ingredientCount == 0) return "An empty white salad bowl";
            if (ingredientCount <= 2) return "A white bowl with a light serving of salad";
            if (ingredientCount <= 4) return "A white bowl with a medium serving of salad";
            return "A white bowl filled with a large salad";
        }

        private static string GetBowlCaption(int ingredientCount)
        {
            if (ingredientCount == 0) return "Your bowl is ready";
            if (ingredientCount <= 2) return "A fresh start";
            if (ingredientCount <= 4) return "Your bowl is filling up";
            return "A full, colorful meal";
        }

        protected string GetFoodImage(string foodName)
        {
            string name = (foodName ?? string.Empty).ToLowerInvariant();
            string image = "food.svg";

            if (name.Contains("apple")) image = "apple.svg";
            else if (name.Contains("banana")) image = "banana.svg";
            else if (name.Contains("blueberr")) image = "blueberries.svg";
            else if (name.Contains("strawberr")) image = "strawberries.svg";
            else if (name.Contains("grape")) image = "grapes.svg";
            else if (name.Contains("watermelon")) image = "watermelon.svg";
            else if (name.Contains("pineapple")) image = "pineapple.svg";
            else if (name.Contains("orange juice")) image = "orange-juice.svg";
            else if (name.Contains("orange")) image = "orange.svg";
            else if (name.Contains("carrot")) image = "carrots.svg";
            else if (name.Contains("broccoli")) image = "broccoli.svg";
            else if (name.Contains("spinach")) image = "spinach.svg";
            else if (name.Contains("tomato")) image = "tomato.svg";
            else if (name.Contains("sweet potato")) image = "sweet-potato.svg";
            else if (name.Contains("potato")) image = "potato.svg";
            else if (name.Contains("cucumber")) image = "cucumber.svg";
            else if (name.Contains("corn")) image = "sweet-corn.svg";
            else if (name.Contains("oatmeal")) image = "oatmeal.svg";
            else if (name.Contains("brown rice")) image = "brown-rice.svg";
            else if (name.Contains("white rice")) image = "white-rice.svg";
            else if (name.Contains("bread")) image = "bread.svg";
            else if (name.Contains("pasta")) image = "pasta.svg";
            else if (name.Contains("quinoa")) image = "quinoa.svg";
            else if (name.Contains("egg")) image = "egg.svg";
            else if (name.Contains("chicken")) image = "chicken.svg";
            else if (name.Contains("salmon")) image = "salmon.svg";
            else if (name.Contains("tuna")) image = "tuna.svg";
            else if (name.Contains("tofu")) image = "tofu.svg";
            else if (name.Contains("lentil")) image = "lentils.svg";
            else if (name.Contains("black bean")) image = "black-beans.svg";
            else if (name.Contains("chickpea")) image = "chickpeas.svg";
            else if (name.Contains("whole milk")) image = "whole-milk.svg";
            else if (name.Contains("skim milk")) image = "skim-milk.svg";
            else if (name.Contains("yogurt")) image = "yogurt.svg";
            else if (name.Contains("cheddar") || name.Contains("cheese")) image = "cheddar.svg";
            else if (name.Contains("olive oil")) image = "olive-oil.svg";
            else if (name.Contains("almond")) image = "almonds.svg";
            else if (name.Contains("peanut butter")) image = "peanut-butter.svg";
            else if (name.Contains("avocado")) image = "avocado.svg";
            else if (name.Contains("water")) image = "water.svg";

            return "~/Content/Images/MealBuilder/" + image;
        }

        protected void btnSave_Click(object sender, EventArgs e)
        {
            string name = txtPlanName.Text.Trim();
            if (name.Length < 3 || name.Length > 150)
            {
                lblMessage.Text = "Enter a meal name between 3 and 150 characters.";
                return;
            }
            if (Plate.Count == 0)
            {
                lblMessage.Text = "Add at least one ingredient before saving.";
                return;
            }

            int planId;
            try
            {
                using (SqlConnection connection = DBHelper.GetConnection())
                {
                    connection.Open();
                    using (SqlTransaction transaction = connection.BeginTransaction())
                    {
                        try
                        {
                            using (SqlCommand command = new SqlCommand(
                                @"INSERT INTO MealPlans (UserID, PlanName) OUTPUT INSERTED.MealPlanID
                                  VALUES (@UserId, @Name)", connection, transaction))
                            {
                                command.Parameters.Add("@UserId", SqlDbType.VarChar, 10).Value =
                                    AuthHelper.GetCurrentUserId(Session);
                                command.Parameters.Add("@Name", SqlDbType.NVarChar, 150).Value = name;
                                planId = Convert.ToInt32(command.ExecuteScalar());
                            }
                            foreach (KeyValuePair<int, decimal> item in Plate)
                            {
                                using (SqlCommand command = new SqlCommand(
                                    @"INSERT INTO MealPlanItems (MealPlanID, FoodItemID, Servings)
                                      VALUES (@PlanId, @FoodId, @Servings)", connection, transaction))
                                {
                                    command.Parameters.Add("@PlanId", SqlDbType.Int).Value = planId;
                                    command.Parameters.Add("@FoodId", SqlDbType.Int).Value = item.Key;
                                    SqlParameter servings = command.Parameters.Add("@Servings", SqlDbType.Decimal);
                                    servings.Precision = 10;
                                    servings.Scale = 2;
                                    servings.Value = item.Value;
                                    command.ExecuteNonQuery();
                                }
                            }
                            transaction.Commit();
                        }
                        catch
                        {
                            transaction.Rollback();
                            throw;
                        }
                    }
                }
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Meal plan save failed: {0}", ex);
                lblMessage.Text = "The meal could not be saved. Check that its ingredients are still available.";
                return;
            }

            Session.Remove("MealPlate");
            Response.Redirect("~/Students/MealPlanDetail.aspx?MealPlanID=" + planId);
        }
    }
}
