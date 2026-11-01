using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;
namespace LearningHub.Admin
{
    public partial class ManageDiscussions : System.Web.UI.Page
    {
        protected void Page_Load(object sender,EventArgs e)
        {
            if(!AuthHelper.IsLoggedIn(Session)||AuthHelper.GetCurrentUserRole(Session)!="Admin"){Response.Redirect("~/Account/Login.aspx");return;}
            if(IsPostBack)return;
            try
            {
                ddlLesson.DataSource=DBHelper.ExecuteQuery("SELECT ResourceID,Title FROM LearningResources ORDER BY Title");ddlLesson.DataTextField="Title";ddlLesson.DataValueField="ResourceID";ddlLesson.DataBind();ddlLesson.Items.Insert(0,new ListItem("All lessons","0"));
                BindPosts();if(Request.QueryString["deleted"]=="1")lblMessage.Text="Thread and its replies deleted.";
            }
            catch(SqlException ex){PageErrors.ShowLoadError(lblMessage,ex);}
        }
        protected void btnFilter_Click(object sender,EventArgs e){lblMessage.Text="";try{BindPosts();}catch(SqlException ex){PageErrors.ShowLoadError(lblMessage,ex);}}
        private void BindPosts()
        {
            int lesson;int.TryParse(ddlLesson.SelectedValue,out lesson);
            DataTable posts=DBHelper.ExecuteQuery(@"SELECT p.PostID,LEFT(p.Content,160) AS Preview,p.DatePosted,r.Title AS LessonTitle,u.FullName,
                (SELECT COUNT(*) FROM Comments c WHERE c.PostID=p.PostID) AS Replies
                FROM DiscussionPosts p JOIN LearningResources r ON r.ResourceID=p.ResourceID JOIN Users u ON u.UserID=p.UserID
                WHERE (@Lesson=0 OR p.ResourceID=@Lesson) AND (@Search=N'' OR CHARINDEX(@Search,p.Content)>0 OR CHARINDEX(@Search,u.FullName)>0
                    OR EXISTS(SELECT 1 FROM Comments c JOIN Users cu ON cu.UserID=c.UserID WHERE c.PostID=p.PostID AND (CHARINDEX(@Search,c.Content)>0 OR CHARINDEX(@Search,cu.FullName)>0)))
                ORDER BY p.DatePosted DESC,p.PostID DESC",new SqlParameter("@Lesson",lesson),new SqlParameter("@Search",SqlDbType.NVarChar,150){Value=txtSearch.Text.Trim()});
            gvPosts.DataSource=posts;gvPosts.DataBind();lblCount.Text=posts.Rows.Count+" discussion(s)";
        }
        protected void gvPosts_RowDeleting(object sender,GridViewDeleteEventArgs e)
        {
            e.Cancel=true;int id=Convert.ToInt32(gvPosts.DataKeys[e.RowIndex].Value);
            // The batch returns how many posts were deleted (0 if another tab already deleted the thread).
            try { int deleted=Convert.ToInt32(DBHelper.ExecuteScalar("SET XACT_ABORT ON;DECLARE @Deleted INT;BEGIN TRANSACTION;DELETE FROM Comments WHERE PostID=@Id;DELETE FROM DiscussionPosts WHERE PostID=@Id;SET @Deleted=@@ROWCOUNT;COMMIT;SELECT @Deleted;",new SqlParameter("@Id",id)));BindPosts();lblMessage.Text=deleted==1?"Thread and its replies deleted.":"This thread was already deleted."; }
            catch(SqlException ex){System.Diagnostics.Trace.TraceError("Thread delete: {0}",ex);lblMessage.Text="Could not delete the thread. Please try again.";}
        }
    }
}