using System;
using System.Data;
using System.Data.SqlClient;
using System.Net.Mail;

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
            string userId = null;
            try
            {
                if (Convert.ToInt32(DBHelper.ExecuteScalar("SELECT COUNT(*) FROM dbo.Users WHERE LOWER(Email) = @Email",
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email })) > 0)
                {
                    ShowError("An account with that email already exists. Please sign in instead.");
                    return;
                }
                // Only student accounts can be created by public registration.
                object created = DBHelper.ExecuteScalar(
                    @"INSERT INTO dbo.Users (FullName, Email, PasswordHash, Role, IsEmailVerified)
                      OUTPUT INSERTED.UserID VALUES (@Name, @Email, @Hash, 'Student', 0)",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = fullName },
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email },
                    new SqlParameter("@Hash", SqlDbType.NVarChar, 256) { Value = AuthHelper.HashPassword(txtPassword.Text) });
                userId = Convert.ToString(created);
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Registration database failure: {0}", ex);
                ShowError(ex.Number == 2601 || ex.Number == 2627
                    ? "An account with that email already exists. Please sign in instead."
                    : "We cannot create your account right now. Please try again shortly.");
            }
            if (string.IsNullOrEmpty(userId)) return;
            try
            {
                EmailVerificationService.CreateAndSend(userId, email, fullName);
                Session[EmailVerificationService.PendingEmailSessionKey] = email;
                Response.Redirect("~/Account/VerifyEmail.aspx?sent=1");
            }
            catch (VerificationRateLimitException)
            {
                Session[EmailVerificationService.PendingEmailSessionKey] = email;
                Response.Redirect("~/Account/VerifyEmail.aspx?recent=1");
            }
            catch (SmtpException ex)
            {
                System.Diagnostics.Trace.TraceError("Registration verification email failure: {0}", ex);
                ShowError("Your account was created, but we could not send the verification code. Sign in to try again.");
            }
            catch (InvalidOperationException ex)
            {
                System.Diagnostics.Trace.TraceError("Registration verification configuration failure: {0}", ex);
                ShowError("Your account was created, but email verification is not configured. Contact the administrator.");
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Registration verification database failure: {0}", ex);
                ShowError("Your account was created, but the verification request could not be saved. Sign in to try again.");
            }
        }
        private void ShowError(string message) { lblMessage.Text = message; lblMessage.Visible = true; }
    }
}
