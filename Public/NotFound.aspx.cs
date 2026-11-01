namespace LearningHub.Public
{
    // Friendly "page not found" page.
    public partial class NotFound : System.Web.UI.Page
    {
        protected void Page_Load(object sender, System.EventArgs e)
        {
            Response.StatusCode = 404;
            // Keep IIS from replacing this page with its own error page.
            Response.TrySkipIisCustomErrors = true;
        }
    }
}
