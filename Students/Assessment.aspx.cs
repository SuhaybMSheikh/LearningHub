using System;

namespace LearningHub.Students
{
    // Keeps older Assessment links working with the Quiz page.
    public partial class Assessment : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            int id;
            string url = "~/Students/Quiz.aspx";
            if (int.TryParse(Request.QueryString["AssessmentID"], out id) && id > 0)
                url += "?QuizID=" + id;
            Response.Redirect(url);
        }
    }
}