using System;

namespace LearningHub.Students
{
    // Student dashboard welcome.
    public partial class Dashboard : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");

            string name = AuthHelper.GetCurrentUserName(Session);
            lblWelcome.Text = string.IsNullOrWhiteSpace(name)
                ? "Welcome to your dashboard."
                : "Welcome, " + Server.HtmlEncode(name) + "!";
        }
    }
}
