using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Students
{
    public partial class Discussion : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (!IsPostBack)
            {
                if (Request.QueryString["posted"] == "1") lblMessage.Text = "Discussion posted.";
                ViewState["PostToken"] = FormToken.Issue(Session);
                try
                {
                    ddlLesson.DataSource = DBHelper.ExecuteQuery(
                        "SELECT ResourceID, Title FROM LearningResources ORDER BY Title");
                    ddlLesson.DataTextField = "Title";
                    ddlLesson.DataValueField = "ResourceID";
                    ddlLesson.DataBind();
                    ddlLesson.Items.Insert(0, new ListItem("All lessons", "0"));
                    int lessonId;
                    if (int.TryParse(Request.QueryString["LessonID"], out lessonId) &&
                        ddlLesson.Items.FindByValue(lessonId.ToString()) != null)
                        ddlLesson.SelectedValue = lessonId.ToString();
                    BindPosts();
                }
                catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
            }
        }

        protected void ddlLesson_SelectedIndexChanged(object sender, EventArgs e)
        {
            try { BindPosts(); }
            catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
        }

        private void BindPosts()
        {
            int lessonId;
            if (!int.TryParse(ddlLesson.SelectedValue, out lessonId)) lessonId = 0;
            gvPosts.DataSource = DBHelper.ExecuteQuery(
                @"SELECT TOP 50 p.PostID, LEFT(p.Content, 160) AS Preview,
                         r.Title AS LessonTitle, u.FullName, p.DatePosted,
                         (SELECT COUNT(*) FROM Comments c WHERE c.PostID = p.PostID) AS Replies
                  FROM DiscussionPosts p
                  JOIN LearningResources r ON r.ResourceID = p.ResourceID
                  JOIN Users u ON u.UserID = p.UserID
                  WHERE @LessonId = 0 OR p.ResourceID = @LessonId
                  ORDER BY p.DatePosted DESC, p.PostID DESC",
                new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId });
            gvPosts.DataBind();
        }

        protected void btnPost_Click(object sender, EventArgs e)
        {
            int lessonId;
            string content = txtPost.Text.Trim();
            if (!int.TryParse(ddlLesson.SelectedValue, out lessonId) || lessonId <= 0 ||
                content.Length < 10 || content.Length > 2000)
            {
                lblMessage.Text = "Choose a lesson and write 10–2000 characters.";
                return;
            }
            try
            {
                int exists = Convert.ToInt32(DBHelper.ExecuteScalar(
                    "SELECT COUNT(*) FROM LearningResources WHERE ResourceID = @Id",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = lessonId }));
                if (exists == 0)
                {
                    lblMessage.Text = "Choose an existing lesson.";
                    return;
                }
                // Spend this form's one-time token; re-sending the same form (Back + Resubmit) is refused.
                if (!FormToken.Use(Session, ViewState["PostToken"] as string))
                {
                    lblMessage.Text = "This post was already submitted.";
                    return;
                }
                DBHelper.ExecuteNonQuery(
                    "INSERT INTO DiscussionPosts (UserID, ResourceID, Content) VALUES (@UserId, @LessonId, @Content)",
                    new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) },
                    new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId },
                    new SqlParameter("@Content", SqlDbType.NVarChar, -1) { Value = content });
            }
            catch (SqlException ex)
            {
                // Not saved: give the form a fresh token so the student can simply press Post again.
                ViewState["PostToken"] = FormToken.Issue(Session);
                PageErrors.ShowSaveError(lblMessage, ex);
                return;
            }
            // Post-Redirect-Get: reloading the page after this redirect cannot post the message again.
            Response.Redirect("~/Students/Discussion.aspx?LessonID=" + lessonId + "&posted=1");
        }
    }
}