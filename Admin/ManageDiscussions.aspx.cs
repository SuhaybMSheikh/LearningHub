using System;

namespace LearningHub.Admin
{
    // Owner: Member D
    // Purpose: Moderation screen - Admin can delete inappropriate DiscussionPosts/Comments.
    public partial class ManageDiscussions : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");

            if (!IsPostBack)
            {
                // TODO (Member D): load initial data from DBHelper here.
            }
        }
    }
}
