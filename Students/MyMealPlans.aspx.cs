using System;

namespace LearningHub.Students
{
    // Phase 1 stub: saved meal plans page.
    public partial class MyMealPlans : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
        }
    }
}
