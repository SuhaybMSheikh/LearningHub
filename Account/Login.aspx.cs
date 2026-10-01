using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Account
{
    public partial class Login : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (AuthHelper.IsLoggedIn(Session)) Response.Redirect(AuthHelper.DashboardUrl(Session));
            pnlRegistered.Visible = !IsPostBack && Request.QueryString["registered"] == "1";
        }
        protected void btnLogin_Click(object sender, EventArgs e)
        {
            Page.Validate("Login");
            if (!Page.IsValid) return;
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            if (!AuthHelper.IsValidEmail(email) || string.IsNullOrEmpty(txtPassword.Text) || txtPassword.Text.Length > 128)
            {
                ShowError("Enter a valid email and a password of no more than 128 characters.");
                return;
            }
            if (LoginThrottle.IsBlocked(email))
            {
                ShowError("Too many unsuccessful attempts. Please try again in five minutes.");
                return;
            }
            string destination = null;
            try
            {
                DataTable result = DBHelper.ExecuteQuery(
                    "SELECT UserID, FullName, Role, PasswordHash FROM dbo.Users WHERE LOWER(Email) = @Email",
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email });
                DataRow row = result.Rows.Count == 1 ? result.Rows[0] : null;
                if (row == null || !AuthHelper.VerifyPassword(txtPassword.Text, row["PasswordHash"].ToString()) ||
                    !AuthHelper.IsSupportedRole(row["Role"].ToString()))
                {
                    LoginThrottle.RecordFailure(email);
                    ShowError("The email or password is incorrect.");
                    return;
                }
                if (!row["PasswordHash"].ToString().StartsWith("PBKDF2-SHA256$", StringComparison.Ordinal))
                    DBHelper.ExecuteNonQuery("UPDATE dbo.Users SET PasswordHash = @Hash WHERE UserID = @Id",
                        new SqlParameter("@Hash", AuthHelper.HashPassword(txtPassword.Text)), new SqlParameter("@Id", row["UserID"]));
                LoginThrottle.Clear(email);
                AuthHelper.LogIn(Session, row["UserID"].ToString(), row["FullName"].ToString(), row["Role"].ToString());
                destination = AuthHelper.DashboardUrl(Session);
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Login database failure: {0}", ex);
                ShowError("We cannot connect to the account service right now. Please try again shortly.");
            }
            if (destination != null) Response.Redirect(destination);
        }
        private void ShowError(string message) { lblMessage.Text = message; lblMessage.Visible = true; }
    }
}
