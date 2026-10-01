using System;

namespace LearningHub.Students
{
    // Phase 1 stub: meal builder page.
    public partial class MealBuilder : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
        }
    }
}
