using System;

namespace LearningHub.Students
{
    // Owner: Member C
    // Purpose: Loads Questions for an AssessmentID and lets the member submit answers.
    public partial class Assessment : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // TODO (Member C): add role/session checks here if this page requires
            // login, e.g.:
            // if (!AuthHelper.IsLoggedIn(Session)) { Response.Redirect("~/Account/Login.aspx"); }

            if (!IsPostBack)
            {
                // TODO (Member C): load initial data from DBHelper here.
            }
        }
    }
}
