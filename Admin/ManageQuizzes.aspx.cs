using System;
namespace LearningHub.Admin
{
    // Compatibility route for bookmarks; quiz authoring now belongs to each lesson.
    public partial class ManageQuizzes : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e) { Response.Redirect("~/Admin/ManageResources.aspx"); }
    }
}
