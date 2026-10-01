namespace LearningHub.Public
{
    // Public home page; no login is required.
    public partial class Default : System.Web.UI.Page
    {
        protected void Page_Load(object sender, System.EventArgs e)
        {
            bool signedIn = AuthHelper.IsLoggedIn(Session);
            pnlGuest.Visible = !signedIn;
            pnlSignedIn.Visible = signedIn;
            pnlMealGuest.Visible = !signedIn;
            pnlMealStudent.Visible = signedIn && AuthHelper.GetCurrentUserRole(Session) == "Student";
            hlDashboard.NavigateUrl = AuthHelper.DashboardUrl(Session);
        }
    }
}