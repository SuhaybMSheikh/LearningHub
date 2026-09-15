using System;

namespace LearningHub.Public
{
    // Owner: Member A
    // Purpose: Static info page about the platform (objectives/mission from the proposal report).
    public partial class About : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // TODO (Member A): add role/session checks here if this page requires
            // login, e.g.:
            // if (!AuthHelper.IsLoggedIn(Session)) { Response.Redirect("~/Account/Login.aspx"); }

            if (!IsPostBack)
            {
                // TODO (Member A): load initial data from DBHelper here.
            }
        }
    }
}
