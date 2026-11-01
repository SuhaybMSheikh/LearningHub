using System;

namespace LearningHub
{
    public partial class SiteMaster : System.Web.UI.MasterPage
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            bool isLoggedIn = AuthHelper.IsLoggedIn(Session);
            string role = AuthHelper.GetCurrentUserRole(Session);

            // Guest-only links
            hlLogin.Visible = !isLoggedIn;
            hlRegister.Visible = !isLoggedIn;

            // Logged-in-only links
            lbLogout.Visible = isLoggedIn;
            hlDashboard.Visible = isLoggedIn && role == "Student";
            hlDashboard.NavigateUrl = AuthHelper.DashboardUrl(Session);
            hlBrowse.Visible = !(isLoggedIn && role == "Student");

            // Student-only shortcuts
            bool isStudent = isLoggedIn && role == "Student";
            hlQuizzes.Visible = isStudent;
            hlMealBuilder.Visible = isStudent;
            hlMyPlans.Visible = isStudent;

            // Admin-only
            hlAdmin.Visible = isLoggedIn && role == "Admin";
        }

        // Logout is a postback (POST) from any page. The page's ViewState is tied to this user's
        // session (ViewStateUserKey in Global.asax), so another website cannot forge this click.
        protected void lbLogout_Click(object sender, EventArgs e)
        {
            AuthHelper.LogOut(Session);
            Response.Redirect("~/Account/Login.aspx");
        }
    }
}
