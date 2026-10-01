using System;

namespace LearningHub.Admin
{
    // Food management is a later phase; only the Admin guard is needed now.
    public partial class ManageFood : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");
        }
    }
}