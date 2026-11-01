using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    public partial class MyMealPlans : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (IsPostBack) return;
            if (Request.QueryString["deleted"] == "1") lblMessage.Text = "Meal plan deleted.";
            try { LoadPlans(); }
            catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
        }

        private void LoadPlans()
        {
            gvPlans.DataSource = DBHelper.ExecuteQuery(
                @"SELECT p.MealPlanID, p.PlanName, p.DateCreated,
                         COUNT(i.MealPlanItemID) AS ItemCount,
                         COALESCE(SUM(i.Servings * i.Calories), 0) AS Calories
                  FROM MealPlans p
                  LEFT JOIN MealPlanItems i ON i.MealPlanID = p.MealPlanID
                  WHERE p.UserID = @UserId
                  GROUP BY p.MealPlanID, p.PlanName, p.DateCreated
                  ORDER BY p.DateCreated DESC, p.MealPlanID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10)
                { Value = AuthHelper.GetCurrentUserId(Session) });
            gvPlans.DataBind();
        }
    }
}