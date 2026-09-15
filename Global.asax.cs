using System;
using System.Web;
using System.Web.UI;

namespace LearningHub
{
    public partial class Global : System.Web.HttpApplication
    {
        protected void Application_Start(object sender, EventArgs e)
        {
            ScriptManager.ScriptResourceMapping.AddDefinition("jquery", new ScriptResourceDefinition { Path = "~/Scripts/jquery-3.6.0.min.js", DebugPath = "~/Scripts/jquery-3.6.0.js", CdnPath = "https://code.jquery.com/jquery-3.6.0.min.js", CdnDebugPath = "https://code.jquery.com/jquery-3.6.0.js" });
        }

        protected void Session_Start(object sender, EventArgs e)
        {
            // Runs at the start of every new user session.
            Session["Role"] = "Guest";
        }

        protected void Application_Error(object sender, EventArgs e)
        {
            // TODO: optional - log unhandled errors here.
        }

        protected void Session_End(object sender, EventArgs e)
        {
        }

        protected void Application_End(object sender, EventArgs e)
        {
        }


    }
}
