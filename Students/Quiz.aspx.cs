using System;

namespace LearningHub.Students
{
    // Phase 1 stub: quiz page.
    public partial class Quiz : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
        }
    }
}
