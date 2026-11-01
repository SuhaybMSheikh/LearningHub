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
            if (!AuthHelper.IsValidFullName(fullName))
            {
                ShowError("Enter a name containing 2 to 100 characters and at least one letter.");
                return;
            }
            if (!AuthHelper.IsValidEmail(email))
            {
                ShowError("Enter a valid email address of no more than 150 characters.");
                return;
            }
            if (!AuthHelper.IsStrongPassword(txtPassword.Text))
            {
                ShowError("Create a 10 to 128 character password with uppercase, lowercase, number and symbol characters.");
                return;
            }
            if (txtPassword.Text != txtConfirmPassword.Text)
            {
                ShowError("Your passwords do not match.");
                return;
            }
            string userId = null;
            try
            {
                // An account that was never verified within 7 days is treated as abandoned and removed, so the
                // real owner of the email can register. Unverified accounts cannot sign in, so they have no
                // lessons, quizzes or plans to lose (their verification and reset codes are removed with them).
                DBHelper.ExecuteNonQuery(
                    @"DELETE FROM dbo.Users WHERE LOWER(Email) = @Email AND IsEmailVerified = 0
                      AND DateRegistered < DATEADD(DAY, -7, GETDATE())",
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email });
                object verified = DBHelper.ExecuteScalar("SELECT TOP 1 IsEmailVerified FROM dbo.Users WHERE LOWER(Email) = @Email",
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email });
                if (verified != null)
                {
                    ShowError(Convert.ToBoolean(verified)
                        ? "An account with that email already exists. Please sign in instead."
                        : "An account with that email is waiting for email verification. Check your inbox for the code, " +
                          "or use \"Forgot your password?\" on the sign-in page to set a new password.");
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
                EmailVerificationDeliveryResult delivery =
                    EmailVerificationService.CreateAndSend(Request, userId, email, fullName);
                Session[EmailVerificationService.PendingEmailSessionKey] = email;
                StoreDelivery(delivery);
                Response.Redirect(delivery.IsLocalDemo
                    ? "~/Account/VerifyEmail.aspx?demo=1"
                    : "~/Account/VerifyEmail.aspx?sent=1");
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

        private void StoreDelivery(EmailVerificationDeliveryResult delivery)
        {
            if (delivery.IsLocalDemo)
                Session[EmailVerificationService.PendingLocalDemoCodeSessionKey] = delivery.LocalDemoCode;
            else
                Session.Remove(EmailVerificationService.PendingLocalDemoCodeSessionKey);
        }

        private void ShowError(string message) { lblMessage.Text = message; lblMessage.Visible = true; }
    }
}
