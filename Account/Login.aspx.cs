using System;
using System.Data;
using System.Data.SqlClient;
using System.Net.Mail;

namespace LearningHub.Account
{
    public partial class Login : System.Web.UI.Page
    {
        // Checked when the email is unknown, so every failed login takes the same time
        // and the response time does not reveal which emails are registered.
        private static readonly string TimingDummyHash = AuthHelper.HashPassword(Guid.NewGuid().ToString());

        protected void Page_Load(object sender, EventArgs e)
        {
            if (AuthHelper.IsLoggedIn(Session)) Response.Redirect(AuthHelper.DashboardUrl(Session));
            if (!IsPostBack)
            {
                pnlRegistered.Visible = Request.QueryString["registered"] == "1";
                pnlEmailVerified.Visible = Request.QueryString["emailVerified"] == "1";
                pnlPasswordReset.Visible = Request.QueryString["passwordReset"] == "1";
            }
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
                    "SELECT UserID, FullName, Role, PasswordHash, IsEmailVerified FROM dbo.Users WHERE LOWER(Email) = @Email",
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email });
                DataRow row = result.Rows.Count == 1 ? result.Rows[0] : null;
                string storedHash = row == null ? TimingDummyHash : row["PasswordHash"].ToString();
                bool passwordMatches = AuthHelper.VerifyPassword(txtPassword.Text, storedHash);
                if (row == null || !passwordMatches || !AuthHelper.IsSupportedRole(row["Role"].ToString()))
                {
                    LoginThrottle.RecordFailure(email);
                    ShowError("The email or password is incorrect.");
                    return;
                }
                if (!row["PasswordHash"].ToString().StartsWith("PBKDF2-SHA256$", StringComparison.Ordinal))
                    DBHelper.ExecuteNonQuery("UPDATE dbo.Users SET PasswordHash = @Hash WHERE UserID = @Id",
                        new SqlParameter("@Hash", AuthHelper.HashPassword(txtPassword.Text)), new SqlParameter("@Id", row["UserID"]));

                string userId = row["UserID"].ToString();
                if (!Convert.ToBoolean(row["IsEmailVerified"]))
                {
                    Session[EmailVerificationService.PendingEmailSessionKey] = email;
                    EmailVerificationDeliveryResult delivery = EmailVerificationService.CreateAndSend(
                        Request, userId, email, row["FullName"].ToString());
                    StoreDelivery(delivery);
                    LoginThrottle.Clear(email);
                    destination = delivery.IsLocalDemo
                        ? "~/Account/VerifyEmail.aspx?demo=1"
                        : "~/Account/VerifyEmail.aspx?sent=1";
                }
                else
                {
                    LoginThrottle.Clear(email);
                    AuthHelper.LogIn(Session, userId, row["FullName"].ToString(), row["Role"].ToString());
                    destination = AuthHelper.DashboardUrl(Session);
                }
            }
            catch (VerificationRateLimitException)
            {
                LoginThrottle.Clear(email);
                Session[EmailVerificationService.PendingEmailSessionKey] = email;
                destination = "~/Account/VerifyEmail.aspx?recent=1";
            }
            catch (SmtpException ex)
            {
                System.Diagnostics.Trace.TraceError("Login verification email failure: {0}", ex);
                ShowError("We could not send the verification email. Check the mail configuration and try again.");
            }
            catch (InvalidOperationException ex)
            {
                System.Diagnostics.Trace.TraceError("Login verification configuration failure: {0}", ex);
                ShowError("Email verification is not configured correctly. Please contact the administrator.");
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Login database failure: {0}", ex);
                ShowError("We cannot connect to the account service right now. Please try again shortly.");
            }
            if (destination != null) Response.Redirect(destination);
        }

        private void StoreDelivery(EmailVerificationDeliveryResult delivery)
        {
            if (delivery.IsLocalDemo)
                Session[EmailVerificationService.PendingLocalDemoCodeSessionKey] = delivery.LocalDemoCode;
            else
                Session.Remove(EmailVerificationService.PendingLocalDemoCodeSessionKey);
        }

        private void ShowError(string message)
        {
            lblMessage.CssClass = "form-error";
            lblMessage.Text = message;
            lblMessage.Visible = true;
        }
    }
}
