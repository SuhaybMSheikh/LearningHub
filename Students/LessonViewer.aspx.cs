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
            try { LoadLesson(); }
            catch (SqlException ex)
            {
                pnlLesson.Visible = false;
                pnlLessonList.Visible = false;
                PageErrors.ShowLoadError(lblMessage, ex);
            }
        }

        private void LoadLesson()
        {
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
            var sectionHtml = new System.Text.StringBuilder();
            DataTable sections = DBHelper.ExecuteQuery(@"IF OBJECT_ID('dbo.LessonSections','U') IS NOT NULL
                SELECT SectionID, Title, Body FROM LessonSections WHERE ResourceID=@Id ORDER BY SortOrder", new SqlParameter("@Id", lessonId));
            foreach (DataRow section in sections.Rows)
            {
                sectionHtml.Append("<section class='lesson-section'><h2>").Append(Server.HtmlEncode(Convert.ToString(section["Title"]))).Append("</h2>");
                DataTable blocks = DBHelper.ExecuteQuery(@"SELECT b.BlockType,b.Body,b.MediaID FROM LessonBlocks b WHERE b.SectionID=@Id ORDER BY b.SortOrder", new SqlParameter("@Id", section["SectionID"]));
                foreach (DataRow block in blocks.Rows)
                {
                    if (Convert.ToString(block["BlockType"]) == "text")
                    {
                        sectionHtml.Append("<p style='white-space:pre-wrap'>").Append(Server.HtmlEncode(Convert.ToString(block["Body"]))).Append("</p>");
                        continue;
                    }
                    string url = ResolveUrl("~/LessonMedia.ashx?id=" + block["MediaID"]);
                    if (Convert.ToString(block["BlockType"]) == "image")
                        sectionHtml.Append("<img loading='lazy' src='").Append(url).Append("' alt='").Append(Server.HtmlEncode(Convert.ToString(section["Title"]))).Append("' />");
                    else sectionHtml.Append("<video controls preload='metadata' src='").Append(url).Append("'>Your browser cannot play this video. <a href='").Append(url).Append("'>Download video</a></video>");
                }
                sectionHtml.Append("</section>");
            }
            litSections.Text = sectionHtml.ToString();
            hlDiscussion.NavigateUrl = "~/Students/Discussion.aspx?LessonID=" + lessonId;

            object progress = DBHelper.ExecuteScalar(
                "SELECT TOP 1 ProgressStatus FROM Enrollments WHERE UserID = @UserId AND ResourceID = @LessonId ORDER BY EnrollmentID DESC",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) },
                new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId });
            bool completed = progress != null && Convert.ToString(progress) == "Completed";
            lblProgress.Text = completed ? "Completed" : "Not completed yet";
            btnComplete.Visible = !completed;

            object quizId = DBHelper.ExecuteScalar(
                "SELECT TOP 1 AssessmentID FROM Assessments WHERE ResourceID = @LessonID AND IsDeleted=0 AND EXISTS (SELECT 1 FROM Questions WHERE Questions.AssessmentID = Assessments.AssessmentID)",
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
            int saved;
            try
            {
                // Only insert progress for a lesson that still exists (it may have been deleted meanwhile).
                saved = DBHelper.ExecuteNonQuery(
                    @"IF EXISTS (SELECT 1 FROM Enrollments WHERE UserID = @UserId AND ResourceID = @LessonId)
                          UPDATE Enrollments SET ProgressStatus = N'Completed'
                          WHERE UserID = @UserId AND ResourceID = @LessonId
                      ELSE
                          INSERT INTO Enrollments (UserID, ResourceID, ProgressStatus)
                          SELECT @UserId, ResourceID, N'Completed' FROM LearningResources WHERE ResourceID = @LessonId",
                    new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = userId },
                    new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId });
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Mark complete failed: {0}", ex);
                // 2627/2601 = duplicate (UQ_Enrollments_UserLesson): the progress row already exists, so it is recorded.
                saved = ex.Number == 2627 || ex.Number == 2601 ? 1 : 0;
            }
            if (saved == 0)
            {
                lblMessage.Text = "This lesson is no longer available.";
                return;
            }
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