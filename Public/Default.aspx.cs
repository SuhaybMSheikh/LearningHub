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
            if (!IsPostBack) LoadFeaturedLessons();
        }

        // Presentation data only: reuse the team's table and shared connection helper.
        private void LoadFeaturedLessons()
        {
            try
            {
                var lessons = DBHelper.ExecuteQuery(
                    @"SELECT TOP (3) r.ResourceID, r.Title, c.CategoryName,
                             LEFT(COALESCE(r.Description, N''), 180) AS Preview
                      FROM LearningResources r JOIN Categories c ON c.CategoryID = r.CategoryID
                      ORDER BY r.DateCreated DESC, r.ResourceID DESC");
                rptFeatured.DataSource = lessons;
                rptFeatured.DataBind();
                pnlFeaturedMessage.Visible = lessons.Rows.Count == 0;
                litFeaturedMessage.Text = "Lessons are on their way. Please check back soon.";
            }
            catch (System.Data.SqlClient.SqlException exception)
            {
                System.Diagnostics.Trace.TraceError("Featured lessons unavailable: {0}", exception);
                pnlFeaturedMessage.Visible = true;
                litFeaturedMessage.Text = "Lesson previews are temporarily unavailable. Please try again later.";
            }
        }
    }
}
