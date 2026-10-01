using System;

namespace LearningHub.Account
{
    // Owner: Member B
    // Purpose: Shows/edits the logged-in user's own details. Requires login.
    public partial class StudentProfile : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // TODO (Member B): add role/session checks here if this page requires
            // login, e.g.:
            // if (!AuthHelper.IsLoggedIn(Session)) { Response.Redirect("~/Account/Login.aspx"); }

            if (!IsPostBack)
            {
                // TODO (Member B): load initial data from DBHelper here.
            }
        }
    }
}
