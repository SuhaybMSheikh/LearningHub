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
            hlLogout.Visible = isLoggedIn;
            hlProfile.Visible = isLoggedIn;
            hlProgress.Visible = isLoggedIn;
            hlDashboard.Visible = isLoggedIn && role == "Student";
            hlDashboard.NavigateUrl = AuthHelper.DashboardUrl(Session);

            hlAssessment.Visible = isLoggedIn && role == "Student";
            hlDiscussion.Visible = isLoggedIn && role == "Student";

            // Admin-only
            hlAdmin.Visible = isLoggedIn && role == "Admin";
        }
    }
}
