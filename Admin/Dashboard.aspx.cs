using System;
using System.Data;

namespace LearningHub.Admin
{
    public partial class Dashboard : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");
            if (IsPostBack) return;

            DataRow totals = DBHelper.ExecuteQuery(
                @"SELECT (SELECT COUNT(*) FROM Users) AS Users,
                         (SELECT COUNT(*) FROM LearningResources) AS Lessons,
                         (SELECT COUNT(*) FROM Submissions) AS Submissions,
                         (SELECT COUNT(*) FROM MealPlans) AS MealPlans,
                         (SELECT COUNT(*) FROM DiscussionPosts) AS Posts").Rows[0];
            lblUsers.Text = Convert.ToString(totals["Users"]);
            lblLessons.Text = Convert.ToString(totals["Lessons"]);
            lblSubmissions.Text = Convert.ToString(totals["Submissions"]);
            lblMealPlans.Text = Convert.ToString(totals["MealPlans"]);
            lblPosts.Text = Convert.ToString(totals["Posts"]);

            gvPopularFoods.DataSource = DBHelper.ExecuteQuery(
                @"SELECT TOP 5 f.FoodName, COUNT(DISTINCT i.MealPlanID) AS PlansUsingFood,
                         SUM(i.Servings) AS TotalServings
                  FROM MealPlanItems i JOIN FoodItems f ON f.FoodItemID = i.FoodItemID
                  GROUP BY f.FoodItemID, f.FoodName
                  ORDER BY COUNT(DISTINCT i.MealPlanID) DESC, SUM(i.Servings) DESC, f.FoodName");
            gvPopularFoods.DataBind();
        }
    }
}