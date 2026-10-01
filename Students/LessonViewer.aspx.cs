using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    public partial class LessonViewer : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");

            int lessonId;
            if (!int.TryParse(Request.QueryString["LessonID"], out lessonId) || lessonId <= 0)
            {
                ShowLessonList();
                return;
            }

            DataTable lesson = DBHelper.ExecuteQuery(
                "SELECT Title, Description FROM LearningResources WHERE ResourceID = @LessonID",
                new SqlParameter("@LessonID", SqlDbType.Int) { Value = lessonId });
            if (lesson.Rows.Count == 0)
            {
                lblMessage.Text = "Lesson not found.";
                ShowLessonList();
                return;
            }

            pnlLesson.Visible = true;
            litTitle.Text = Convert.ToString(lesson.Rows[0]["Title"]);
            string content = Convert.ToString(lesson.Rows[0]["Description"]);
            litContent.Text = string.IsNullOrWhiteSpace(content)
                ? "This lesson has no content yet." : content;
            hlDiscussion.NavigateUrl = "~/Students/Discussion.aspx?LessonID=" + lessonId;

            object progress = DBHelper.ExecuteScalar(
                "SELECT TOP 1 ProgressStatus FROM Enrollments WHERE UserID = @UserId AND ResourceID = @LessonId ORDER BY EnrollmentID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) },
                new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId });
            bool completed = progress != null && Convert.ToString(progress) == "Completed";
            lblProgress.Text = completed ? "Completed" : "Not completed yet";
            btnComplete.Visible = !completed;

            object quizId = DBHelper.ExecuteScalar(
                "SELECT TOP 1 AssessmentID FROM Assessments WHERE ResourceID = @LessonID AND EXISTS (SELECT 1 FROM Questions WHERE Questions.AssessmentID = Assessments.AssessmentID)",
                new SqlParameter("@LessonID", SqlDbType.Int) { Value = lessonId });
            if (quizId != null)
            {
                hlQuiz.NavigateUrl = "~/Students/Quiz.aspx?QuizID=" + quizId;
                hlQuiz.Visible = true;
            }
        }

        protected void btnComplete_Click(object sender, EventArgs e)
        {
            int lessonId;
            if (!int.TryParse(Request.QueryString["LessonID"], out lessonId) || lessonId <= 0) return;
            string userId = AuthHelper.GetCurrentUserId(Session);
            DBHelper.ExecuteNonQuery(
                @"IF EXISTS (SELECT 1 FROM Enrollments WHERE UserID = @UserId AND ResourceID = @LessonId)
                      UPDATE Enrollments SET ProgressStatus = N'Completed'
                      WHERE UserID = @UserId AND ResourceID = @LessonId
                  ELSE
                      INSERT INTO Enrollments (UserID, ResourceID, ProgressStatus)
                      VALUES (@UserId, @LessonId, N'Completed')",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId },
                new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId });
            Response.Redirect("~/Students/LessonViewer.aspx?LessonID=" + lessonId);
        }

        private void ShowLessonList()
        {
            pnlLessonList.Visible = true;
            DataTable lessons = DBHelper.ExecuteQuery(
                "SELECT ResourceID, Title FROM LearningResources ORDER BY Title");
            gvLessons.DataSource = lessons;
            gvLessons.DataBind();
            if (lessons.Rows.Count == 0)
                lblMessage.Text = "No lessons are available yet.";
        }
    }
}