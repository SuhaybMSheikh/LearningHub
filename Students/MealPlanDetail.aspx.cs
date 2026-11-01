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
            try { LoadPlan(planId); }
            catch (SqlException ex) { pnlPlan.Visible = false; PageErrors.ShowLoadError(lblMessage, ex); }
        }

        private void LoadPlan(int planId)
        {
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
                // i.Calories etc. are the values saved with the plan, not today's FoodItems values.
                @"SELECT f.FoodName, f.ServingDescription, i.Servings,
                         i.Servings * i.Calories AS Calories,
                         i.Servings * i.ProteinGrams AS ProteinGrams,
                         i.Servings * i.CarbsGrams AS CarbsGrams,
                         i.Servings * i.FatGrams AS FatGrams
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
            // AwayFromZero: 12.5% shows as 13%, the same rounding as quiz scores and the Meal Builder.
            return Math.Round(value * 100m / dailyValue, 0, MidpointRounding.AwayFromZero).ToString("0");
        }

        protected void btnDelete_Click(object sender, EventArgs e)
        {
            int planId;
            if (!int.TryParse(Request.QueryString["MealPlanID"], out planId) || planId <= 0) return;
            int deleted;
            try
            {
                // Items first (foreign key), then the plan, in one transaction.
                // "AND UserID = @UserId" means a student can only ever delete their own plans.
                deleted = Convert.ToInt32(DBHelper.ExecuteScalar(
                    @"SET XACT_ABORT ON;
                      DECLARE @Deleted INT;
                      BEGIN TRANSACTION;
                      DELETE i FROM MealPlanItems i JOIN MealPlans p ON p.MealPlanID = i.MealPlanID
                      WHERE p.MealPlanID = @Id AND p.UserID = @UserId;
                      DELETE FROM MealPlans WHERE MealPlanID = @Id AND UserID = @UserId;
                      SET @Deleted = @@ROWCOUNT;
                      COMMIT;
                      SELECT @Deleted;",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = planId },
                    new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) }));
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Meal plan delete failed: {0}", ex);
                lblMessage.Text = "Could not delete this plan. Please try again.";
                return;
            }
            if (deleted == 0)
            {
                pnlPlan.Visible = false;
                lblMessage.Text = "Meal plan not found or already deleted.";
                return;
            }
            Response.Redirect("~/Students/MyMealPlans.aspx?deleted=1");
        }
    }
}