using System;

namespace LearningHub.Students
{
    // Owner: Member C
    // Purpose: Shows one DiscussionPost plus its Comments; lets members reply.
    public partial class PostDetail : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // TODO (Member C): add role/session checks here if this page requires
            // login, e.g.:
            // if (!AuthHelper.IsLoggedIn(Session)) { Response.Redirect("~/Account/Login.aspx"); }

            if (!IsPostBack)
            {
                // TODO (Member C): load initial data from DBHelper here.
            }
        }
    }
}
