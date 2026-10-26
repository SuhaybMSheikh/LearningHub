using System;

namespace LearningHub.Account
{
    public partial class MyEnrollments : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            Response.Redirect("~/Students/Dashboard.aspx#lessons");
        }
    }
}