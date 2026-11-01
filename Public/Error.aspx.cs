namespace LearningHub.Public
{
    // Friendly error page; Global.asax sends reason=html when the user typed < or > characters.
    public partial class Error : System.Web.UI.Page
    {
        protected void Page_Load(object sender, System.EventArgs e)
        {
            bool htmlInput = Request.QueryString["reason"] == "html";
            phHtml.Visible = htmlInput;
            phGeneral.Visible = !htmlInput;
            Response.StatusCode = htmlInput ? 400 : 500;
            // Keep IIS from replacing this page with its own error page.
            Response.TrySkipIisCustomErrors = true;
        }
    }
}
