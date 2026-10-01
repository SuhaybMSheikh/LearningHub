using System;
namespace LearningHub.Account
{
    public partial class Logout : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            AuthHelper.LogOut(Session);
            Response.Redirect("~/Account/Login.aspx");
        }
    }
}
