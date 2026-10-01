using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    // Shows a lesson from the current LearningResources table.
    public partial class LessonViewer : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (IsPostBack) return;

            int lessonId;
            if (!int.TryParse(Request.QueryString["LessonID"], out lessonId) || lessonId <= 0)
            {
                ShowLessonList();
                return;
            }

            DataTable lesson = DBHelper.ExecuteQuery(
                "SELECT Title, Description FROM LearningResources WHERE ResourceID = @LessonID",
                new SqlParameter("@LessonID", lessonId));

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
                ? "This lesson has no content yet."
                : content;
            object quizId = DBHelper.ExecuteScalar(
                "SELECT TOP 1 AssessmentID FROM Assessments WHERE ResourceID = @LessonID AND EXISTS (SELECT 1 FROM Questions WHERE Questions.AssessmentID = Assessments.AssessmentID)",
                new SqlParameter("@LessonID", lessonId));
            if (quizId != null)
            {
                hlQuiz.NavigateUrl = "~/Students/Quiz.aspx?QuizID=" + quizId;
                hlQuiz.Visible = true;
            }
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
