using System;

namespace LearningHub.Students
{
    // Owner: Member C
    // Purpose: Lists DiscussionPosts for a resource; lets members create a new post.
    public partial class Discussion : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");

            if (!IsPostBack)
            {
                // TODO (Member C): load initial data from DBHelper here.
            }
        }
    }
}
