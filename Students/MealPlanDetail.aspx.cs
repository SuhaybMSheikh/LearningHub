using System;

namespace LearningHub.Students
{
    // Phase 1 stub: meal plan detail page.
    public partial class MealPlanDetail : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
        }
    }
}
