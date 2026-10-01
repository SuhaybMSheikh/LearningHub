using System;

namespace LearningHub.Member
{
    // Owner: Member C
    // Purpose: Shows the score saved to Submissions after an attempt.
    public partial class AssessmentResult : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");

            if (!IsPostBack)
            {
                // TODO (Member C): load initial data from DBHelper here.
            }
        }
    }
}
