using System;

namespace LearningHub.Admin
{
    // Owner: Member D
    // Purpose: Summary stats (user count, submissions, posts) pulled live from the DB. Requires Role == Admin.
    public partial class Dashboard : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");

            if (!IsPostBack)
            {
                // TODO (Member D): load initial data from DBHelper here.
            }
        }
    }
}
