using System;

namespace LearningHub.Students
{
    // Keeps older Assessment Result links working with saved quiz results.
    public partial class AssessmentResult : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            int id;
            string url = "~/Students/QuizResult.aspx";
            if (int.TryParse(Request.QueryString["SubmissionID"], out id) && id > 0)
                url += "?SubmissionID=" + id;
            Response.Redirect(url);
        }
    }
}