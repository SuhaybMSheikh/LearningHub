using System;

namespace LearningHub.Account
{
    // Owner: Member B
    // Purpose: Calls AuthHelper.LogOut and redirects to the homepage.
    public partial class Logout : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // TODO (Member B): add role/session checks here if this page requires
            // login, e.g.:
            // if (!AuthHelper.IsLoggedIn(Session)) { Response.Redirect("~/Account/Login.aspx"); }

            if (!IsPostBack)
            {
                // TODO (Member B): load initial data from DBHelper here.
            }
        }
    }
}
