using System;

namespace LearningHub
{
    public partial class SiteMaster : System.Web.UI.MasterPage
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            bool isLoggedIn = AuthHelper.IsLoggedIn(Session);
            string role = AuthHelper.GetCurrentUserRole(Session); // "Guest" | "Member" | "Admin"

            // Guest-only links
            hlLogin.Visible = !isLoggedIn;
            hlRegister.Visible = !isLoggedIn;

            // Logged-in-only links
            hlLogout.Visible = isLoggedIn;
            hlProfile.Visible = isLoggedIn;
            hlDashboard.Visible = isLoggedIn;

            // Member + Admin can use learning features
            hlAssessment.Visible = (role == "Member" || role == "Admin");
            hlDiscussion.Visible = (role == "Member" || role == "Admin");

            // Admin-only
            hlAdmin.Visible = (role == "Admin");
        }
    }
}
