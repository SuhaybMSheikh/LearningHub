using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    public partial class Dashboard : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (IsPostBack) return;

            string userId = AuthHelper.GetCurrentUserId(Session);
            DataRow totals = DBHelper.ExecuteQuery(
                @"SELECT (SELECT COUNT(DISTINCT ResourceID) FROM Enrollments
                          WHERE UserID = @UserId AND ProgressStatus = N'Completed') AS Completed,
                         (SELECT COUNT(*) FROM Submissions WHERE UserID = @UserId) AS Quizzes,
                         (SELECT AVG(CAST(Score AS DECIMAL(5,1))) FROM Submissions
                          WHERE UserID = @UserId) AS AverageScore,
                         (SELECT COUNT(*) FROM MealPlans WHERE UserID = @UserId) AS Plans",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId }).Rows[0];
            lblCompleted.Text = Convert.ToString(totals["Completed"]);
            lblQuizzes.Text = Convert.ToString(totals["Quizzes"]);
            lblAverage.Text = totals["AverageScore"] == DBNull.Value
                ? "No quizzes yet" : Convert.ToDecimal(totals["AverageScore"]).ToString("0.#") + "%";
            lblPlans.Text = Convert.ToString(totals["Plans"]);

            gvRecentPlans.DataSource = DBHelper.ExecuteQuery(
                @"SELECT TOP 3 MealPlanID, PlanName, DateCreated FROM MealPlans
                  WHERE UserID = @UserId ORDER BY DateCreated DESC, MealPlanID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            gvRecentPlans.DataBind();
        }
    }
}