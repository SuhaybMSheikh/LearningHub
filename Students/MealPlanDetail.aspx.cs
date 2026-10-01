using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    public partial class MealPlanDetail : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (IsPostBack) return;
            int planId;
            if (!int.TryParse(Request.QueryString["MealPlanID"], out planId) || planId <= 0)
            {
                lblMessage.Text = "Choose a plan from My Meal Plans.";
                return;
            }
            string userId = AuthHelper.GetCurrentUserId(Session);
            DataTable plan = DBHelper.ExecuteQuery(
                "SELECT PlanName, DateCreated FROM MealPlans WHERE MealPlanID = @Id AND UserID = @UserId",
                new SqlParameter("@Id", SqlDbType.Int) { Value = planId },
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            if (plan.Rows.Count == 0)
            {
                lblMessage.Text = "Meal plan not found.";
                return;
            }
            pnlPlan.Visible = true;
            litPlanName.Text = Convert.ToString(plan.Rows[0]["PlanName"]);
            lblSaved.Text = Convert.ToDateTime(plan.Rows[0]["DateCreated"]).ToString("g");
            DataTable items = DBHelper.ExecuteQuery(
                @"SELECT f.FoodName, f.ServingDescription, i.Servings,
                         i.Servings * f.Calories AS Calories,
                         i.Servings * f.ProteinGrams AS ProteinGrams,
                         i.Servings * f.CarbsGrams AS CarbsGrams,
                         i.Servings * f.FatGrams AS FatGrams
                  FROM MealPlanItems i
                  JOIN MealPlans p ON p.MealPlanID = i.MealPlanID
                  JOIN FoodItems f ON f.FoodItemID = i.FoodItemID
                  WHERE i.MealPlanID = @Id AND p.UserID = @UserId
                  ORDER BY i.MealPlanItemID",
                new SqlParameter("@Id", SqlDbType.Int) { Value = planId },
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            gvItems.DataSource = items;
            gvItems.DataBind();
            decimal calories = 0, protein = 0, carbs = 0, fat = 0;
            foreach (DataRow item in items.Rows)
            {
                calories += Convert.ToDecimal(item["Calories"]);
                protein += Convert.ToDecimal(item["ProteinGrams"]);
                carbs += Convert.ToDecimal(item["CarbsGrams"]);
                fat += Convert.ToDecimal(item["FatGrams"]);
            }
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
    }
}