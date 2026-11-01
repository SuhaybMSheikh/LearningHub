using System;
using System.Data.SqlClient;
using System.Net.Mail;

namespace LearningHub.Account
{
    public partial class ForgotPassword : System.Web.UI.Page
    {
        public const string ResetEmailSessionKey = "PasswordResetEmail";

        protected void Page_Load(object sender, EventArgs e)
        {
            if (AuthHelper.IsLoggedIn(Session)) Response.Redirect(AuthHelper.DashboardUrl(Session));
        }

        protected void btnSend_Click(object sender, EventArgs e)
        {
            Page.Validate("Forgot");
            if (!Page.IsValid) return;
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            if (!AuthHelper.IsValidEmail(email))
            {
                ShowError("Enter a valid email address.");
                return;
            }
            try
            {
                // Sends a code only if an account uses this email; the next page says the same either way.
                PasswordResetService.RequestReset(email);
            }
            catch (SmtpException ex)
            {
                System.Diagnostics.Trace.TraceError("Password reset email failed: {0}", ex);
                ShowError("We could not send the email right now. Please try again later.");
                return;
            }
            catch (InvalidOperationException ex)
            {
                System.Diagnostics.Trace.TraceError("Password reset email is not configured: {0}", ex);
                ShowError("Email is not configured correctly. Please contact the administrator.");
                return;
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Password reset request failed: {0}", ex);
                ShowError("We cannot process your request right now. Please try again shortly.");
                return;
            }
            Session[ResetEmailSessionKey] = email;
            // Post-Redirect-Get: refreshing the next page does not send another email.
            Response.Redirect("~/Account/ResetPassword.aspx?sent=1");
        }

        private void ShowError(string message)
        {
            lblMessage.Text = message;
            lblMessage.Visible = true;
        }
    }
}
