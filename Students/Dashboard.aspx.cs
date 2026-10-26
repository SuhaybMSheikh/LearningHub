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

            gvEnrollments.DataSource = DBHelper.ExecuteQuery(
                @"SELECT e.ResourceID, r.Title, e.ProgressStatus
                  FROM Enrollments e JOIN LearningResources r ON r.ResourceID = e.ResourceID
                  WHERE e.UserID = @UserId ORDER BY r.Title",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            gvEnrollments.DataBind();

            gvQuizzes.DataSource = DBHelper.ExecuteQuery(
                @"SELECT TOP 5 s.SubmissionID, a.Title, s.Score
                  FROM Submissions s JOIN Assessments a ON a.AssessmentID = s.AssessmentID
                  WHERE s.UserID = @UserId ORDER BY s.DateSubmitted DESC, s.SubmissionID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            gvQuizzes.DataBind();

            gvRecentPlans.DataSource = DBHelper.ExecuteQuery(
                @"SELECT TOP 3 MealPlanID, PlanName, DateCreated FROM MealPlans
                  WHERE UserID = @UserId ORDER BY DateCreated DESC, MealPlanID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            gvRecentPlans.DataBind();
        }

        protected void lbOpenProfile_Click(object sender, EventArgs e)
        {
            LoadProfile();
            lblMessage.Text = "";
            ShowProfile(true);
        }

        protected void lbBack_Click(object sender, EventArgs e)
        {
            ShowProfile(false);
        }

        private void ShowProfile(bool show)
        {
            pnlProfile.Visible = show;
            pnlDashboard.Visible = !show;
        }

        private void LoadProfile()
        {
            DataTable users = DBHelper.ExecuteQuery(
                "SELECT FullName, Email, Role, DateRegistered FROM Users WHERE UserID = @Id",
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) });
            if (users.Rows.Count != 1) return;
            DataRow user = users.Rows[0];
            txtFullName.Text = Convert.ToString(user["FullName"]);
            txtEmail.Text = Convert.ToString(user["Email"]);
            lblRole.Text = Convert.ToString(user["Role"]);
            lblJoined.Text = Convert.ToDateTime(user["DateRegistered"]).ToString("yyyy-MM-dd");
        }

        protected void btnSave_Click(object sender, EventArgs e)
        {
            Page.Validate("Profile");
            if (!Page.IsValid) return;
            string name = txtFullName.Text.Trim();
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            if (name.Length < 2 || name.Length > 100 || !AuthHelper.IsValidEmail(email))
            {
                lblMessage.Text = "Use a name of 2–100 characters and a valid email address.";
                return;
            }
            string userId = AuthHelper.GetCurrentUserId(Session);
            int duplicate = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM Users WHERE LOWER(Email) = @Email AND UserID <> @Id",
                new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email },
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId }));
            if (duplicate > 0)
            {
                lblMessage.Text = "That email is already used by another account.";
                return;
            }
            try
            {
                DBHelper.ExecuteNonQuery(
                    "UPDATE Users SET FullName = @Name, Email = @Email WHERE UserID = @Id",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email },
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId });
                Session["FullName"] = name;
                lblMessage.Text = "Profile saved.";
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Profile update failed: {0}", ex);
                lblMessage.Text = ex.Number == 2601 || ex.Number == 2627
                    ? "That email is already used by another account." : "Could not save your profile.";
            }
        }
    }
}