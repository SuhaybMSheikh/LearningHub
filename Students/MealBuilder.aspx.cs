using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.IO;
using System.Web;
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

        // FoodItems.BuilderSection values.
        private const int BaseSection = 1;
        private const int MainSection = 2;
        private const int ExtrasSection = 3;

        private const string ImageFolder = "~/Content/Images/MealBuilder/";

        private DataTable foods;
        private int baseFoodId;

        protected class BuilderSectionView
        {
            public int Number { get; set; }
            public string Title { get; set; }
            public string Hint { get; set; }
            public bool Locked { get; set; }
            public DataView Foods { get; set; }
            public int Count { get { return Foods.Count; } }
        }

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

        protected bool HasBase
        {
            get { return baseFoodId != 0; }
        }

        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session))
            {
                Response.Redirect("~/Account/Login.aspx");
                return;
            }

            try
            {
                foods = DBHelper.ExecuteQuery(
                    @"SELECT f.FoodItemID, f.FoodName, f.ServingDescription, f.Calories,
                             f.ProteinGrams, f.CarbsGrams, f.FatGrams, f.BuilderSection, f.ServedIn,
                             c.CategoryName
                      FROM FoodItems f JOIN FoodCategories c ON c.FoodCategoryID = f.FoodCategoryID
                      ORDER BY f.FoodName");
            }
            catch (SqlException ex)
            {
                // Leave the student's plate (kept in Session) untouched; the buttons below do nothing
                // while foods is null, and the page works again on the next refresh.
                foods = null;
                PageErrors.ShowLoadError(lblMessage, ex);
                return;
            }

            if (!IsPostBack)
            {
                RefreshBuilder();
            }
            else
            {
                // On a click, do NOT rebind the lists yet: ASP.NET restores the buttons exactly as the
                // student saw them, so each button keeps its own food ID even if an Admin added or
                // removed foods in the meantime. The click handler refreshes the page afterwards.
                RemoveUnavailableFoods();
                baseFoodId = FindBaseFoodId();
            }
        }

        private void RefreshBuilder()
        {
            RemoveUnavailableFoods();
            baseFoodId = FindBaseFoodId();
            BindPlate();
            BindSections();
        }

        private void BindSections()
        {
            rptSections.DataSource = new List<BuilderSectionView>
            {
                CreateSection(BaseSection, "Choose your base",
                    "Pick one. It decides whether your meal is served on a plate or in a bowl."),
                CreateSection(MainSection, "Add main ingredients",
                    "Add as many fruits, proteins and vegetables as you like."),
                CreateSection(ExtrasSection, "Toppings & sides",
                    "Finish with a drink, dairy, beans or nuts.")
            };
            rptSections.DataBind();
            pnlNoFoods.Visible = foods.Rows.Count == 0;
        }

        private BuilderSectionView CreateSection(int number, string title, string hint)
        {
            return new BuilderSectionView
            {
                Number = number,
                Title = title,
                Hint = hint,
                Locked = number != BaseSection && !HasBase,
                Foods = new DataView(foods, "BuilderSection = " + number, "FoodName", DataViewRowState.CurrentRows)
            };
        }

        protected void AddFood_Command(object sender, CommandEventArgs e)
        {
            if (foods == null) return;   // food list could not be loaded on this request
            int foodId;
            DataRow food = int.TryParse(Convert.ToString(e.CommandArgument), out foodId) ? FindFood(foodId) : null;
            if (food == null)
            {
                lblMessage.Text = "This ingredient is no longer available.";
                RefreshBuilder();
                return;
            }

            if (GetSection(food) == BaseSection)
            {
                AddBase(food, foodId);
            }
            else if (!HasBase)
            {
                lblMessage.Text = "Pick a base from step 1 first.";
            }
            else
            {
                decimal current;
                Plate.TryGetValue(foodId, out current);
                if (current >= 100m)
                {
                    lblMessage.Text = "One ingredient cannot exceed 100 servings.";
                }
                else
                {
                    Plate[foodId] = current + 1m;
                    lblMessage.Text = current == 0m
                        ? "Ingredient added to your meal."
                        : "Another serving was added.";
                }
            }

            RefreshBuilder();
        }

        private void AddBase(DataRow food, int foodId)
        {
            if (baseFoodId == foodId)
            {
                lblMessage.Text = "This is already your base. Use the + button in your meal to add servings.";
                return;
            }

            bool swapped = HasBase;
            if (swapped) Plate.Remove(baseFoodId);
            Plate[foodId] = 1m;

            string vessel = GetVesselName(Convert.ToString(food["ServedIn"]));
            lblMessage.Text = swapped
                ? "Base swapped. Your meal is now served " + vessel + "."
                : "Base added. Your meal is served " + vessel + ". Now add your main ingredients.";
        }

        protected void rptPlate_ItemCommand(object source, RepeaterCommandEventArgs e)
        {
            if (foods == null) return;   // food list could not be loaded on this request
            int foodId;
            if (!int.TryParse(Convert.ToString(e.CommandArgument), out foodId)) return;

            decimal servings;
            if (!Plate.TryGetValue(foodId, out servings)) return;

            string removedMessage = foodId == baseFoodId
                ? "Base removed. Pick a new base to keep building."
                : "Ingredient removed from your meal.";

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
                        lblMessage.Text = removedMessage;
                    }
                    else
                    {
                        Plate[foodId] = servings - 1m;
                        lblMessage.Text = "Serving decreased.";
                    }
                    break;
                case "remove":
                    Plate.Remove(foodId);
                    lblMessage.Text = removedMessage;
                    break;
            }

            RefreshBuilder();
        }

        private DataRow FindFood(int foodId)
        {
            foreach (DataRow food in foods.Rows)
            {
                if (Convert.ToInt32(food["FoodItemID"]) == foodId) return food;
            }
            return null;
        }

        private static int GetSection(DataRow food)
        {
            return Convert.ToInt32(food["BuilderSection"]);
        }

        // The base is the first base-section food in the meal (foods are sorted by name).
        private int FindBaseFoodId()
        {
            foreach (DataRow food in foods.Rows)
            {
                int id = Convert.ToInt32(food["FoodItemID"]);
                if (GetSection(food) == BaseSection && Plate.ContainsKey(id)) return id;
            }
            return 0;
        }

        private void BindPlate()
        {
            DataTable result = CreatePlateTable();
            decimal calories = 0m;
            decimal protein = 0m;
            decimal carbs = 0m;
            decimal fat = 0m;
            decimal totalServings = 0m;
            string servedIn = null;

            foreach (DataRow food in foods.Rows)
            {
                int id = Convert.ToInt32(food["FoodItemID"]);
                decimal servings;
                if (!Plate.TryGetValue(id, out servings)) continue;

                bool isBase = id == baseFoodId;
                decimal rowCalories = Convert.ToDecimal(food["Calories"]) * servings;
                decimal rowProtein = Convert.ToDecimal(food["ProteinGrams"]) * servings;
                decimal rowCarbs = Convert.ToDecimal(food["CarbsGrams"]) * servings;
                decimal rowFat = Convert.ToDecimal(food["FatGrams"]) * servings;

                DataRow row = result.NewRow();
                row.ItemArray = new object[] { id, food["FoodName"], food["ServingDescription"], servings,
                    rowCalories, rowProtein, rowCarbs, rowFat, isBase };
                if (isBase)
                {
                    result.Rows.InsertAt(row, 0);
                    servedIn = Convert.ToString(food["ServedIn"]);
                }
                else
                {
                    result.Rows.Add(row);
                }

                calories += rowCalories;
                protein += rowProtein;
                carbs += rowCarbs;
                fat += rowFat;
                totalServings += servings;
            }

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

            int extrasCount = HasBase ? ingredientCount - 1 : ingredientCount;
            SetMealImage(HasBase ? servedIn : null, extrasCount);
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
            result.Columns.Add("IsBase", typeof(bool));
            return result;
        }

        private void RemoveUnavailableFoods()
        {
            var availableIds = new HashSet<int>();
            foreach (DataRow food in foods.Rows) availableIds.Add(Convert.ToInt32(food["FoodItemID"]));

            var missingIds = new List<int>();
            foreach (int foodId in Plate.Keys)
            {
                if (!availableIds.Contains(foodId)) missingIds.Add(foodId);
            }
            foreach (int foodId in missingIds) Plate.Remove(foodId);
        }

        private static void SetProgress(HtmlGenericControl bar, Label label, decimal value, decimal dailyValue)
        {
            // AwayFromZero: 12.5% shows as 13%, the same rounding as quiz scores (C#'s default would give 12%).
            decimal percentage = Math.Round(value * 100m / dailyValue, 0, MidpointRounding.AwayFromZero);
            decimal width = Math.Min(percentage, 100m);
            bar.Style["width"] = width.ToString("0") + "%";
            bar.Attributes["aria-valuenow"] = percentage.ToString("0");
            bar.Attributes["aria-valuemin"] = "0";
            bar.Attributes["aria-valuemax"] = "100";
            label.Text = percentage.ToString("0") + "%";
        }

        private static string Percent(decimal value, decimal dailyValue)
        {
            return Math.Round(value * 100m / dailyValue, 0, MidpointRounding.AwayFromZero).ToString("0");
        }

        // No base: cutting board. With a base: plate-*, bowl-* or sandwich-* (bread on a plate),
        // filling up as main ingredients and toppings are added (0-1 light, 2-3 medium, 4+ full).
        private void SetMealImage(string servedIn, int extrasCount)
        {
            if (string.IsNullOrEmpty(servedIn))
            {
                imgBowl.ImageUrl = GetArtwork("cutting-board");
                imgBowl.AlternateText = "An empty wooden cutting board";
                lblBowlCaption.Text = "Pick a base to start your meal";
                return;
            }

            string vessel = servedIn == "Bowl" ? "bowl" : servedIn == "Sandwich" ? "sandwich" : "plate";
            string stage = extrasCount <= 1 ? "light" : extrasCount <= 3 ? "medium" : "full";
            imgBowl.ImageUrl = GetArtwork(vessel + "-" + stage);

            if (vessel == "sandwich")
            {
                if (stage == "light")
                {
                    imgBowl.AlternateText = "A slice of bread on a plate with a few toppings";
                    lblBowlCaption.Text = "A fresh start";
                }
                else if (stage == "medium")
                {
                    imgBowl.AlternateText = "An open sandwich on a plate with several toppings";
                    lblBowlCaption.Text = "Your sandwich is stacking up";
                }
                else
                {
                    imgBowl.AlternateText = "A fully loaded open sandwich on a plate";
                    lblBowlCaption.Text = "A fully loaded sandwich";
                }
            }
            else if (stage == "light")
            {
                imgBowl.AlternateText = "A " + vessel + " with a light serving of food";
                lblBowlCaption.Text = "A fresh start";
            }
            else if (stage == "medium")
            {
                imgBowl.AlternateText = "A " + vessel + " with a medium serving of food";
                lblBowlCaption.Text = "Your " + vessel + " is filling up";
            }
            else
            {
                imgBowl.AlternateText = "A " + vessel + " filled with a full meal";
                lblBowlCaption.Text = "A full, colorful meal";
            }
        }

        // Uses the PNG artwork when it exists, otherwise the SVG placeholder.
        private string GetArtwork(string name)
        {
            string png = ImageFolder + name + ".png";
            return File.Exists(Server.MapPath(png)) ? png : ImageFolder + name + ".svg";
        }

        private static string GetVesselName(string servedIn)
        {
            if (servedIn == "Bowl") return "in a bowl";
            if (servedIn == "Sandwich") return "as a sandwich";
            return "on a plate";
        }

        protected bool CanAdd(object foodId, object section)
        {
            int id = Convert.ToInt32(foodId);
            return Convert.ToInt32(section) == BaseSection ? id != baseFoodId : HasBase;
        }

        protected string GetCardCssClass(object foodId, object section)
        {
            if (Convert.ToInt32(section) == BaseSection)
                return Convert.ToInt32(foodId) == baseFoodId ? " is-selected" : string.Empty;
            return HasBase ? string.Empty : " is-locked";
        }

        protected string GetAddButtonText(object foodId, object section)
        {
            if (Convert.ToInt32(section) != BaseSection) return "Add to meal";
            if (Convert.ToInt32(foodId) == baseFoodId) return "Your current base";
            return HasBase ? "Swap to this base" : "Use as base";
        }

        protected string GetServedInTag(object section, object servedIn)
        {
            if (Convert.ToInt32(section) != BaseSection || servedIn == DBNull.Value) return string.Empty;
            string value = Convert.ToString(servedIn);
            return "<span class=\"ingredient-tag ingredient-tag-" + HttpUtility.HtmlAttributeEncode(value.ToLowerInvariant()) +
                "\">Served " + HttpUtility.HtmlEncode(GetVesselName(value)) + "</span>";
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

            return ImageFolder + image;
        }

        protected void btnSave_Click(object sender, EventArgs e)
        {
            if (foods == null) return;   // food list could not be loaded on this request
            string name = txtPlanName.Text.Trim();
            if (name.Length < 3 || name.Length > 150)
            {
                lblMessage.Text = "Enter a meal name between 3 and 150 characters.";
                return;
            }
            if (!HasBase)
            {
                lblMessage.Text = "Pick a base from step 1 before saving.";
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
                                // Copy the food's current nutrition values into the plan, so the saved
                                // totals stay the same even if an Admin edits the food later.
                                using (SqlCommand command = new SqlCommand(
                                    @"INSERT INTO MealPlanItems (MealPlanID, FoodItemID, Servings, Calories, ProteinGrams, CarbsGrams, FatGrams)
                                      SELECT @PlanId, FoodItemID, @Servings, Calories, ProteinGrams, CarbsGrams, FatGrams
                                      FROM FoodItems WHERE FoodItemID = @FoodId", connection, transaction))
                                {
                                    command.Parameters.Add("@PlanId", SqlDbType.Int).Value = planId;
                                    command.Parameters.Add("@FoodId", SqlDbType.Int).Value = item.Key;
                                    SqlParameter servings = command.Parameters.Add("@Servings", SqlDbType.Decimal);
                                    servings.Precision = 10;
                                    servings.Scale = 2;
                                    servings.Value = item.Value;
                                    if (command.ExecuteNonQuery() != 1)
                                    {
                                        // The food was deleted while it was on the plate.
                                        transaction.Rollback();
                                        lblMessage.Text = "The meal could not be saved. Check that its ingredients are still available.";
                                        return;
                                    }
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
