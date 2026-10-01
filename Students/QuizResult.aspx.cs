using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    // Reads saved results; refreshing this page never creates another submission.
    public partial class QuizResult : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (IsPostBack) return;
            string userId = AuthHelper.GetCurrentUserId(Session);
            int submissionId;
            if (int.TryParse(Request.QueryString["SubmissionID"], out submissionId) && submissionId > 0)
            {
                DataTable result = DBHelper.ExecuteQuery(
                    @"SELECT s.Score, s.DateSubmitted, a.Title AS QuizTitle, r.Title AS LessonTitle
                      FROM Submissions s JOIN Assessments a ON a.AssessmentID = s.AssessmentID
                      JOIN LearningResources r ON r.ResourceID = a.ResourceID
                      WHERE s.SubmissionID = @Id AND s.UserID = @UserId",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = submissionId },
                    new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
                if (result.Rows.Count == 1)
                {
                    pnlResult.Visible = true;
                    litQuizTitle.Text = Convert.ToString(result.Rows[0]["QuizTitle"]);
                    litLessonTitle.Text = Convert.ToString(result.Rows[0]["LessonTitle"]);
                    lblScore.Text = Convert.ToInt32(result.Rows[0]["Score"]) + "%";
                    lblDate.Text = Convert.ToDateTime(result.Rows[0]["DateSubmitted"]).ToString("g");
                }
                else lblMessage.Text = "Result not found.";
            }
            gvResults.DataSource = DBHelper.ExecuteQuery(
                @"SELECT s.SubmissionID, s.Score, s.DateSubmitted, a.Title AS QuizTitle, r.Title AS LessonTitle
                  FROM Submissions s JOIN Assessments a ON a.AssessmentID = s.AssessmentID
                  JOIN LearningResources r ON r.ResourceID = a.ResourceID
                  WHERE s.UserID = @UserId ORDER BY s.DateSubmitted DESC, s.SubmissionID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId });
            gvResults.DataBind();
        }
    }
}