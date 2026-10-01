using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    public partial class ManageDiscussions : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");
            if (!IsPostBack) BindAll();
        }

        private void BindAll()
        {
            gvPosts.DataSource = DBHelper.ExecuteQuery(
                @"SELECT p.PostID, LEFT(p.Content, 160) AS Preview, r.Title AS LessonTitle, u.FullName
                  FROM DiscussionPosts p
                  JOIN LearningResources r ON r.ResourceID = p.ResourceID
                  JOIN Users u ON u.UserID = p.UserID ORDER BY p.DatePosted DESC, p.PostID DESC");
            gvPosts.DataBind();
            gvComments.DataSource = DBHelper.ExecuteQuery(
                @"SELECT c.CommentID, LEFT(c.Content, 160) AS Preview, u.FullName
                  FROM Comments c JOIN Users u ON u.UserID = c.UserID
                  ORDER BY c.DatePosted DESC, c.CommentID DESC");
            gvComments.DataBind();
        }

        protected void gvPosts_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvPosts.DataKeys[e.RowIndex].Value);
            DBHelper.ExecuteNonQuery(
                @"SET XACT_ABORT ON; BEGIN TRANSACTION;
                  DELETE FROM Comments WHERE PostID = @Id;
                  DELETE FROM DiscussionPosts WHERE PostID = @Id;
                  COMMIT TRANSACTION;",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            BindAll();
            lblMessage.Text = "Post and its replies deleted.";
        }

        protected void gvComments_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvComments.DataKeys[e.RowIndex].Value);
            DBHelper.ExecuteNonQuery("DELETE FROM Comments WHERE CommentID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            BindAll();
            lblMessage.Text = "Reply deleted.";
        }
    }
}