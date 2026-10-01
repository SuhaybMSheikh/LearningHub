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
            gvPlans.DataSource = DBHelper.ExecuteQuery(
                @"SELECT p.MealPlanID, p.PlanName, p.DateCreated,
                         COUNT(i.MealPlanItemID) AS ItemCount,
                         COALESCE(SUM(i.Servings * f.Calories), 0) AS Calories
                  FROM MealPlans p
                  LEFT JOIN MealPlanItems i ON i.MealPlanID = p.MealPlanID
                  LEFT JOIN FoodItems f ON f.FoodItemID = i.FoodItemID
                  WHERE p.UserID = @UserId
                  GROUP BY p.MealPlanID, p.PlanName, p.DateCreated
                  ORDER BY p.DateCreated DESC, p.MealPlanID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10)
                { Value = AuthHelper.GetCurrentUserId(Session) });
            gvPlans.DataBind();
        }
    }
}