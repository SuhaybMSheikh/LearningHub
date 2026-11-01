using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Students
{
    public partial class PostDetail : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (!IsPostBack)
            {
                ViewState["ReplyToken"] = FormToken.Issue(Session);
                try { LoadPost(); }
                catch (SqlException ex) { pnlPost.Visible = false; PageErrors.ShowLoadError(lblMessage, ex); }
            }
        }

        private void LoadPost()
        {
            int postId;
            if (!int.TryParse(Request.QueryString["PostID"], out postId) || postId <= 0)
            {
                lblMessage.Text = "Choose a post from Discussions.";
                return;
            }
            DataTable posts = DBHelper.ExecuteQuery(
                @"SELECT p.Content, p.DatePosted, r.ResourceID, r.Title AS LessonTitle, u.FullName
                  FROM DiscussionPosts p
                  JOIN LearningResources r ON r.ResourceID = p.ResourceID
                  JOIN Users u ON u.UserID = p.UserID WHERE p.PostID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = postId });
            if (posts.Rows.Count == 0)
            {
                lblMessage.Text = "Post not found.";
                return;
            }
            DataRow post = posts.Rows[0];
            pnlPost.Visible = true;
            litLesson.Text = Convert.ToString(post["LessonTitle"]);
            litAuthor.Text = Convert.ToString(post["FullName"]);
            litContent.Text = Convert.ToString(post["Content"]);
            lblDate.Text = Convert.ToDateTime(post["DatePosted"]).ToString("g");
            hlBack.NavigateUrl = "~/Students/Discussion.aspx?LessonID=" + post["ResourceID"];
            gvComments.DataSource = DBHelper.ExecuteQuery(
                @"SELECT c.Content, c.DatePosted, u.FullName
                  FROM Comments c JOIN Users u ON u.UserID = c.UserID
                  WHERE c.PostID = @Id ORDER BY c.DatePosted, c.CommentID",
                new SqlParameter("@Id", SqlDbType.Int) { Value = postId });
            gvComments.DataBind();
        }

        protected void btnReply_Click(object sender, EventArgs e)
        {
            int postId;
            string content = txtReply.Text.Trim();
            if (!int.TryParse(Request.QueryString["PostID"], out postId) || postId <= 0 ||
                content.Length < 2 || content.Length > 1000)
            {
                lblMessage.Text = "Write a reply of 2–1000 characters.";
                return;
            }
            try
            {
                int exists = Convert.ToInt32(DBHelper.ExecuteScalar(
                    "SELECT COUNT(*) FROM DiscussionPosts WHERE PostID = @Id",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = postId }));
                if (exists == 0)
                {
                    lblMessage.Text = "Post not found.";
                    return;
                }
                // Spend this form's one-time token; re-sending the same form (Back + Resubmit) is refused.
                if (!FormToken.Use(Session, ViewState["ReplyToken"] as string))
                {
                    lblMessage.Text = "This reply was already submitted.";
                    return;
                }
                DBHelper.ExecuteNonQuery(
                    "INSERT INTO Comments (PostID, UserID, Content) VALUES (@PostId, @UserId, @Content)",
                    new SqlParameter("@PostId", SqlDbType.Int) { Value = postId },
                    new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) },
                    new SqlParameter("@Content", SqlDbType.NVarChar, -1) { Value = content });
            }
            catch (SqlException ex)
            {
                // Not saved: give the form a fresh token so the student can simply press Post reply again.
                ViewState["ReplyToken"] = FormToken.Issue(Session);
                PageErrors.ShowSaveError(lblMessage, ex);
                return;
            }
            Response.Redirect("~/Students/PostDetail.aspx?PostID=" + postId);
        }
    }
}