using System;
using System.Web;
using System.Web.UI;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub
{
    public partial class Global : System.Web.HttpApplication
    {
        protected void Application_Start(object sender, EventArgs e)
        {
            // Validators use built-in Web Forms scripts; no jQuery dependency is required.
        }

        protected void Application_PreRequestHandlerExecute(object sender, EventArgs e)
        {
            var page = Context.Handler as Page;
            if (page == null || Context.Session == null) return;
            page.PreInit += delegate { page.ViewStateUserKey = Session.SessionID; };
            string path = Request.AppRelativeCurrentExecutionFilePath;
            bool admin = path.StartsWith("~/Admin/", StringComparison.OrdinalIgnoreCase);
            bool student = path.StartsWith("~/Students/", StringComparison.OrdinalIgnoreCase);
            bool account = path.Equals("~/Account/Profile.aspx", StringComparison.OrdinalIgnoreCase);

            // Signed authentication cookies are required even if a session ID is known.
            if (User.Identity.IsAuthenticated)
            {
                string userId;
                if (!AuthHelper.TryNormalizeUserId(User.Identity.Name, out userId))
                {
                    AuthHelper.LogOut(Session);
                    Response.Redirect("~/Account/Login.aspx");
                    return;
                }
                try
                {
                    // Refresh roles so revocation takes effect on the next request.
                    DataTable users = DBHelper.ExecuteQuery("SELECT FullName, Role, IsEmailVerified FROM dbo.Users WHERE UserID = @Id",
                        new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId });
                    if (users.Rows.Count != 1 || !AuthHelper.IsSupportedRole(users.Rows[0]["Role"].ToString()) ||
                        !Convert.ToBoolean(users.Rows[0]["IsEmailVerified"]))
                    {
                        AuthHelper.LogOut(Session);
                        Response.Redirect("~/Account/Login.aspx");
                        return;
                    }
                    Session["UserID"] = userId;
                    Session["FullName"] = users.Rows[0]["FullName"].ToString();
                    Session["Role"] = users.Rows[0]["Role"].ToString();
                }
                catch (SqlException ex)
                {
                    System.Diagnostics.Trace.TraceError("Session database failure: {0}", ex);
                    AuthHelper.LogOut(Session);
                    Response.Redirect("~/Account/Login.aspx");
                    return;
                }
            }
            if (admin || student || account)
            {
                Response.Cache.SetCacheability(HttpCacheability.NoCache);
                Response.Cache.SetNoStore();
                if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
                if (admin && AuthHelper.GetCurrentUserRole(Session) != "Admin")
                    Response.Redirect("~/Students/Dashboard.aspx");
                if (student && AuthHelper.GetCurrentUserRole(Session) == "Admin")
                    Response.Redirect("~/Admin/Dashboard.aspx");
            }
        }

        protected void Session_Start(object sender, EventArgs e)
        {
            // Runs at the start of every new user session.
            Session["Role"] = "Guest";
        }

        protected void Application_Error(object sender, EventArgs e)
        {
            Exception error = Server.GetLastError();
            if (error != null) System.Diagnostics.Trace.TraceError("Unhandled request error: {0}", error);
            // Text containing < or > (e.g. "<b>") is blocked by ASP.NET request validation.
            // Explain that to the user instead of showing a general error.
            if (error != null && error.GetBaseException() is HttpRequestValidationException)
            {
                Server.ClearError();
                Response.Redirect("~/Public/Error.aspx?reason=html", false);
                Context.ApplicationInstance.CompleteRequest();
            }
            // Every other error falls through to the customErrors page in Web.config.
        }

        protected void Session_End(object sender, EventArgs e)
        {
        }

        protected void Application_End(object sender, EventArgs e)
        {
        }


    }
}
