using System;
using System.Data.SqlClient;
using System.Net.Mail;

namespace LearningHub.Account
{
    public partial class VerifyEmail : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            Response.Cache.SetCacheability(System.Web.HttpCacheability.NoCache);
            Response.Cache.SetNoStore();
            if (AuthHelper.IsLoggedIn(Session))
            {
                Response.Redirect(AuthHelper.DashboardUrl(Session));
                return;
            }
            if (IsPostBack) return;

            string pendingEmail = Convert.ToString(Session[EmailVerificationService.PendingEmailSessionKey]);
            if (!string.IsNullOrWhiteSpace(pendingEmail)) txtEmail.Text = pendingEmail;

            string localDemoCode = Convert.ToString(
                Session[EmailVerificationService.PendingLocalDemoCodeSessionKey]);
            if (EmailVerificationService.IsSixDigitCode(localDemoCode) &&
                (Request.QueryString["demo"] == "1" || Request.QueryString["recent"] == "1"))
                ShowLocalDemo(localDemoCode);
            else if (Request.QueryString["sent"] == "1")
                ShowSuccess("We sent a six-digit verification code to your email.");
            else if (Request.QueryString["recent"] == "1")
                ShowSuccess("A code was sent recently. Check your email or wait one minute before requesting another code.");
        }

        protected void btnVerify_Click(object sender, EventArgs e)
        {
            Page.Validate("Verify");
            if (!Page.IsValid) return;

            string email = txtEmail.Text.Trim().ToLowerInvariant();
            string code = txtCode.Text.Trim();
            if (!AuthHelper.IsValidEmail(email) || !EmailVerificationService.IsSixDigitCode(code))
            {
                ShowError("Enter a valid email address and a six-digit verification code.");
                return;
            }

            try
            {
                EmailVerificationOutcome outcome = EmailVerificationService.VerifyCode(email, code);
                if (outcome == EmailVerificationOutcome.Success ||
                    outcome == EmailVerificationOutcome.AlreadyVerified)
                {
                    Session.Remove(EmailVerificationService.PendingEmailSessionKey);
                    Session.Remove(EmailVerificationService.PendingLocalDemoCodeSessionKey);
                    Response.Redirect("~/Account/Login.aspx?emailVerified=1");
                    return;
                }
                if (outcome == EmailVerificationOutcome.Expired)
                    ShowError("This code has expired. Request a new code and try again.");
                else if (outcome == EmailVerificationOutcome.TooManyAttempts)
                    ShowError("Too many incorrect attempts. Request a new code and try again.");
                else
                    ShowError("The verification code is incorrect or has already been used.");
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Email verification failed: {0}", ex);
                ShowError("We could not verify your email right now. Please try again shortly.");
            }
        }

        protected void btnResend_Click(object sender, EventArgs e)
        {
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            if (!AuthHelper.IsValidEmail(email))
            {
                ShowError("Enter a valid email address before requesting a new code.");
                return;
            }

            Session[EmailVerificationService.PendingEmailSessionKey] = email;
            try
            {
                EmailVerificationDeliveryResult delivery =
                    EmailVerificationService.TrySendForEmail(Request, email);
                if (delivery.IsLocalDemo)
                {
                    Session[EmailVerificationService.PendingLocalDemoCodeSessionKey] = delivery.LocalDemoCode;
                    ShowLocalDemo(delivery.LocalDemoCode);
                }
                else
                {
                    Session.Remove(EmailVerificationService.PendingLocalDemoCodeSessionKey);
                    ShowSuccess("If this account still needs verification, a new six-digit code has been sent.");
                }
            }
            catch (VerificationRateLimitException ex)
            {
                string localDemoCode = Convert.ToString(
                    Session[EmailVerificationService.PendingLocalDemoCodeSessionKey]);
                if (EmailVerificationService.IsSixDigitCode(localDemoCode))
                    ShowLocalDemo(localDemoCode);
                else
                    ShowSuccess(ex.Message);
            }
            catch (SmtpException ex)
            {
                System.Diagnostics.Trace.TraceError("Verification code resend failed: {0}", ex);
                ShowError("We could not send a verification code. Check the mail configuration and try again.");
            }
            catch (InvalidOperationException ex)
            {
                System.Diagnostics.Trace.TraceError("Verification email configuration failure: {0}", ex);
                ShowError("Email verification is not configured correctly. Please contact the administrator.");
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Verification code resend database failure: {0}", ex);
                ShowError("We could not request a new code right now. Please try again shortly.");
            }
        }

        private void ShowError(string message)
        {
            pnlSent.Visible = false;
            lblMessage.Text = message;
            lblMessage.Visible = true;
        }

        private void ShowSuccess(string message)
        {
            lblMessage.Visible = false;
            litSentMessage.Text = message;
            pnlSent.Visible = true;
        }

        private void ShowLocalDemo(string code)
        {
            lblMessage.Visible = false;
            litSentMessage.Text = "Gmail is not configured on this local computer. " +
                "Local demo mode is active. Use verification code <strong>" +
                System.Web.HttpUtility.HtmlEncode(code) + "</strong>.";
            pnlSent.Visible = true;
        }
    }
}
