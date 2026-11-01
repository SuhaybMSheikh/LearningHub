using System;
using System.Data.SqlClient;

namespace LearningHub.Account
{
    public partial class ResetPassword : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            Response.Cache.SetNoStore();
            if (AuthHelper.IsLoggedIn(Session)) Response.Redirect(AuthHelper.DashboardUrl(Session));
            if (IsPostBack) return;
            txtEmail.Text = Convert.ToString(Session[ForgotPassword.ResetEmailSessionKey]);
            pnlSent.Visible = Request.QueryString["sent"] == "1";
        }

        protected void btnReset_Click(object sender, EventArgs e)
        {
            Page.Validate("Reset");
            if (!Page.IsValid) return;
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            string code = txtCode.Text.Trim();
            // Server-side checks, in case the browser validators were bypassed.
            if (!AuthHelper.IsValidEmail(email) || !EmailVerificationService.IsSixDigitCode(code))
            {
                ShowError("Enter your email address and the six-digit code.");
                return;
            }
            if (!AuthHelper.IsStrongPassword(txtNewPassword.Text))
            {
                ShowError("Use 10-128 characters, with uppercase and lowercase letters, a number and a symbol.");
                return;
            }
            if (txtNewPassword.Text != txtConfirmPassword.Text)
            {
                ShowError("The new passwords do not match.");
                return;
            }

            PasswordResetOutcome outcome;
            try
            {
                outcome = PasswordResetService.ResetPassword(email, code, txtNewPassword.Text);
            }
            catch (SqlException ex)
            {
                PageErrors.ShowSaveError(lblMessage, ex);
                return;
            }
            if (outcome == PasswordResetOutcome.Success)
            {
                LoginThrottle.Clear(email);
                Session.Remove(ForgotPassword.ResetEmailSessionKey);
                Response.Redirect("~/Account/Login.aspx?passwordReset=1");
                return;
            }
            if (outcome == PasswordResetOutcome.Expired)
                ShowError("This code has expired. Request a new code and try again.");
            else if (outcome == PasswordResetOutcome.TooManyAttempts)
                ShowError("Too many incorrect attempts. Request a new code and try again.");
            else
                ShowError("The email or code is incorrect, or the code was already used.");
        }

        private void ShowError(string message)
        {
            pnlSent.Visible = false;
            lblMessage.Text = message;
            lblMessage.Visible = true;
        }
    }
}
