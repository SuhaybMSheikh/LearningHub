using System;
namespace LearningHub.Account
{
    public partial class Logout : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // Nobody to sign out: go to the login page.
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
        }

        // Only a POST (this button, or the Logout link in the menu) signs the user out.
        protected void btnLogout_Click(object sender, EventArgs e)
        {
            AuthHelper.LogOut(Session);
            Response.Redirect("~/Account/Login.aspx");
        }
    }
}
