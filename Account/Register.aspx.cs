using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Account
{
    public partial class Register : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (AuthHelper.IsLoggedIn(Session)) Response.Redirect(AuthHelper.DashboardUrl(Session));
        }
        protected void btnRegister_Click(object sender, EventArgs e)
        {
            Page.Validate("Register");
            if (!Page.IsValid) return;
            string fullName = txtFullName.Text.Trim();
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            if (fullName.Length < 2 || fullName.Length > 100 || !AuthHelper.IsValidEmail(email) ||
                !AuthHelper.IsStrongPassword(txtPassword.Text) || txtPassword.Text != txtConfirmPassword.Text)
            {
                ShowError("Check your name, email and password requirements, then confirm that both passwords match.");
                return;
            }
            bool created = false;
            try
            {
                if (Convert.ToInt32(DBHelper.ExecuteScalar("SELECT COUNT(*) FROM dbo.Users WHERE LOWER(Email) = @Email",
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email })) > 0)
                {
                    ShowError("An account with that email already exists. Please sign in instead.");
                    return;
                }
                // Only student accounts can be created by public registration.
                DBHelper.ExecuteNonQuery(
                    "INSERT INTO dbo.Users (FullName, Email, PasswordHash, Role) VALUES (@Name, @Email, @Hash, 'Student')",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = fullName },
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email },
                    new SqlParameter("@Hash", SqlDbType.NVarChar, 256) { Value = AuthHelper.HashPassword(txtPassword.Text) });
                created = true;
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Registration database failure: {0}", ex);
                ShowError(ex.Number == 2601 || ex.Number == 2627
                    ? "An account with that email already exists. Please sign in instead."
                    : "We cannot create your account right now. Please try again shortly.");
            }
            if (created) Response.Redirect("~/Account/Login.aspx?registered=1");
        }
        private void ShowError(string message) { lblMessage.Text = message; lblMessage.Visible = true; }
    }
}
