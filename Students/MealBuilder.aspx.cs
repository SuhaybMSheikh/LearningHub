using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web.UI.WebControls;

namespace LearningHub.Students
{
    public partial class MealBuilder : System.Web.UI.Page
    {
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
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (!IsPostBack)
            {
                ddlFilter.DataSource = DBHelper.ExecuteQuery(
                    "SELECT FoodCategoryID, CategoryName FROM FoodCategories ORDER BY CategoryName");
                ddlFilter.DataTextField = "CategoryName";
                ddlFilter.DataValueField = "FoodCategoryID";
                ddlFilter.DataBind();
                ddlFilter.Items.Insert(0, new ListItem("All categories", "0"));
                BindFoods();
                BindPlate();
            }
        }

        protected void ddlFilter_SelectedIndexChanged(object sender, EventArgs e)
        {
            BindFoods();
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
            gvFoods.DataSource = foods;
            gvFoods.DataBind();
            ddlFood.DataSource = foods;
            ddlFood.DataTextField = "FoodName";
            ddlFood.DataValueField = "FoodItemID";
            ddlFood.DataBind();
            ddlFood.Items.Insert(0, new ListItem("Choose a food", ""));
        }

        protected void btnAdd_Click(object sender, EventArgs e)
        {
            int foodId;
            decimal servings;
            if (!int.TryParse(ddlFood.SelectedValue, out foodId) ||
                !decimal.TryParse(txtServings.Text.Trim(), NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out servings) ||
                servings <= 0 || servings > 100 || decimal.Round(servings, 2) != servings)
            {
                lblMessage.Text = "Choose a food and enter 0.01–100 servings with at most two decimal places.";
                return;
            }
            int exists = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM FoodItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = foodId }));
            if (exists == 0)
            {
                lblMessage.Text = "This food is no longer available.";
                return;
            }
            decimal current;
            Plate.TryGetValue(foodId, out current);
            if (current + servings > 100)
            {
                lblMessage.Text = "The total for one food cannot exceed 100 servings.";
                return;
            }
            Plate[foodId] = current + servings;
            txtServings.Text = "1";
            lblMessage.Text = "Food added to your plate.";
            BindPlate();
        }

        protected void gvPlate_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int foodId = Convert.ToInt32(gvPlate.DataKeys[e.RowIndex].Value);
            Plate.Remove(foodId);
            BindPlate();
            lblMessage.Text = "Food removed from your plate.";
        }

        private void BindPlate()
        {
            DataTable result = new DataTable();
            result.Columns.Add("FoodItemID", typeof(int));
            result.Columns.Add("FoodName", typeof(string));
            result.Columns.Add("ServingDescription", typeof(string));
            result.Columns.Add("Servings", typeof(decimal));
            result.Columns.Add("Calories", typeof(decimal));
            result.Columns.Add("ProteinGrams", typeof(decimal));
            result.Columns.Add("CarbsGrams", typeof(decimal));
            result.Columns.Add("FatGrams", typeof(decimal));
            decimal calories = 0, protein = 0, carbs = 0, fat = 0;
            DataTable foods = DBHelper.ExecuteQuery(
                "SELECT FoodItemID, FoodName, ServingDescription, Calories, ProteinGrams, CarbsGrams, FatGrams FROM FoodItems");
            foreach (DataRow food in foods.Rows)
            {
                int id = Convert.ToInt32(food["FoodItemID"]);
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
            }
            gvPlate.DataSource = result;
            gvPlate.DataBind();
            lblCalories.Text = calories.ToString("0.##");
            lblProtein.Text = protein.ToString("0.##");
            lblCarbs.Text = carbs.ToString("0.##");
            lblFat.Text = fat.ToString("0.##");
            lblDailyValues.Text = Percent(calories, 2000m) + "% calories, " +
                Percent(protein, 50m) + "% protein, " + Percent(carbs, 275m) +
                "% carbs, " + Percent(fat, 78m) + "% fat.";
        }

        private static string Percent(decimal value, decimal dailyValue)
        {
            return Math.Round(value * 100m / dailyValue, 0).ToString("0");
        }

        protected void btnSave_Click(object sender, EventArgs e)
        {
            string name = txtPlanName.Text.Trim();
            if (name.Length < 3 || name.Length > 150)
            {
                lblMessage.Text = "Enter a plan name of 3–150 characters.";
                return;
            }
            if (Plate.Count == 0)
            {
                lblMessage.Text = "Add at least one food before saving.";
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
                                    command.Parameters.Add("@Servings", SqlDbType.Decimal).Value = item.Value;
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
                lblMessage.Text = "Could not save the plan. Check that its foods are still available.";
                return;
            }
            Session.Remove("MealPlate");
            Response.Redirect("~/Students/MealPlanDetail.aspx?MealPlanID=" + planId);
        }
    }
}