using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;
namespace LearningHub.Admin
{
    public partial class DiscussionDetail : System.Web.UI.Page
    {
        private int PostId {get{int id;return int.TryParse(Request.QueryString["id"],out id)&&id>0?id:0;}}
        protected void Page_Load(object sender,EventArgs e)
        {
            if(!AuthHelper.IsLoggedIn(Session)||AuthHelper.GetCurrentUserRole(Session)!="Admin"){Response.Redirect("~/Account/Login.aspx");return;}
            if(!IsPostBack)BindThread();
        }
        private void BindThread()
        {
            DataTable post=DBHelper.ExecuteQuery("SELECT p.Content,p.DatePosted,r.Title,u.FullName FROM DiscussionPosts p JOIN LearningResources r ON r.ResourceID=p.ResourceID JOIN Users u ON u.UserID=p.UserID WHERE p.PostID=@Id",new SqlParameter("@Id",PostId));
            pnlThread.Visible=post.Rows.Count==1;
            if(post.Rows.Count==0){lblMessage.Text="Discussion not found or already deleted.";return;}
            litLesson.Text=Convert.ToString(post.Rows[0]["Title"]);litPost.Text=Convert.ToString(post.Rows[0]["Content"]);
            litAuthor.Text=Convert.ToString(post.Rows[0]["FullName"])+" - "+Convert.ToDateTime(post.Rows[0]["DatePosted"]).ToString("dd MMM yyyy HH:mm");
            gvReplies.DataSource=DBHelper.ExecuteQuery("SELECT c.CommentID,c.Content,c.DatePosted,u.FullName FROM Comments c JOIN Users u ON u.UserID=c.UserID WHERE c.PostID=@Id ORDER BY c.DatePosted,c.CommentID",new SqlParameter("@Id",PostId));gvReplies.DataBind();
        }
        protected void btnDelete_Click(object sender,EventArgs e)
        {
            // The batch returns how many posts were deleted (0 if another tab already deleted the thread).
            try{int deleted=Convert.ToInt32(DBHelper.ExecuteScalar("SET XACT_ABORT ON;DECLARE @Deleted INT;BEGIN TRANSACTION;DELETE FROM Comments WHERE PostID=@Id;DELETE FROM DiscussionPosts WHERE PostID=@Id;SET @Deleted=@@ROWCOUNT;COMMIT;SELECT @Deleted;",new SqlParameter("@Id",PostId)));
                if(deleted==0){pnlThread.Visible=false;lblMessage.Text="This thread was already deleted.";return;}
                Response.Redirect("~/Admin/ManageDiscussions.aspx?deleted=1",false);Context.ApplicationInstance.CompleteRequest();}
            catch(SqlException ex){System.Diagnostics.Trace.TraceError("Thread delete: {0}",ex);lblMessage.Text="Could not delete this thread.";}
        }
        protected void gvReplies_RowDeleting(object sender,GridViewDeleteEventArgs e)
        {
            e.Cancel=true;int id=Convert.ToInt32(gvReplies.DataKeys[e.RowIndex].Value);
            try{int deleted=DBHelper.ExecuteNonQuery("DELETE FROM Comments WHERE CommentID=@Id AND PostID=@Post",new SqlParameter("@Id",id),new SqlParameter("@Post",PostId));BindThread();lblMessage.Text=deleted==1?"Reply deleted.":"Reply was already deleted.";}
            catch(SqlException ex){System.Diagnostics.Trace.TraceError("Reply delete: {0}",ex);lblMessage.Text="Could not delete this reply.";}
        }
    }
}