using System;

namespace LearningHub.Admin
{
    // Owner: Member D
    // Purpose: Moderation screen - Admin can delete inappropriate DiscussionPosts/Comments.
    public partial class ManageDiscussions : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // TODO (Member D): add role/session checks here if this page requires
            // login, e.g.:
            // if (!AuthHelper.IsLoggedIn(Session)) { Response.Redirect("~/Account/Login.aspx"); }

            if (!IsPostBack)
            {
                // TODO (Member D): load initial data from DBHelper here.
            }
        }
    }
}
