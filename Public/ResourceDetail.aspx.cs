using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Public
{
    public partial class ResourceDetail : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (IsPostBack) return;

            int resourceId;
            if (!int.TryParse(Request.QueryString["ResourceID"], out resourceId) || resourceId <= 0)
            {
                lblMessage.Text = "Choose a lesson from Browse Lessons.";
                return;
            }

            DataTable lessons;
            try
            {
                lessons = DBHelper.ExecuteQuery(
                    @"SELECT r.Title, r.Description, c.CategoryName
                      FROM LearningResources r JOIN Categories c ON c.CategoryID = r.CategoryID
                      WHERE r.ResourceID = @Id",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = resourceId });
            }
            catch (SqlException ex)
            {
                PageErrors.ShowLoadError(lblMessage, ex);
                return;
            }
            if (lessons.Rows.Count == 0)
            {
                lblMessage.Text = "Lesson not found.";
                return;
            }

            DataRow lesson = lessons.Rows[0];
            string description = Convert.ToString(lesson["Description"]);
            pnlLesson.Visible = true;
            litTitle.Text = Convert.ToString(lesson["Title"]);
            litCategory.Text = Convert.ToString(lesson["CategoryName"]);
            if (string.IsNullOrWhiteSpace(description))
                litPreview.Text = "No preview available yet.";
            else
            {
                int previewLength = Math.Min(280, Math.Max(1, description.Length / 2));
                litPreview.Text = description.Substring(0, previewLength).TrimEnd() + "...";
            }
            pnlGuest.Visible = !AuthHelper.IsLoggedIn(Session);
            pnlStudent.Visible = AuthHelper.GetCurrentUserRole(Session) == "Student";
            hlReadLesson.NavigateUrl = "~/Students/LessonViewer.aspx?LessonID=" + resourceId;
        }
    }
}