using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Account
{
    public partial class StudentProfile : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (!IsPostBack)
            {
                try { LoadProfile(); }
                catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
            }
        }

        private void LoadProfile()
        {
            DataTable users = DBHelper.ExecuteQuery(
                "SELECT FullName, Email, Role, DateRegistered, IsEmailVerified FROM Users WHERE UserID = @Id",
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) });
            if (users.Rows.Count != 1) return;
            DataRow user = users.Rows[0];
            txtFullName.Text = Convert.ToString(user["FullName"]);
            lblEmail.Text = Convert.ToString(user["Email"]);
            lblRole.Text = Convert.ToString(user["Role"]);
            lblEmailStatus.Text = Convert.ToBoolean(user["IsEmailVerified"]) ? "Verified" : "Pending verification";
            lblJoined.Text = Convert.ToDateTime(user["DateRegistered"]).ToString("yyyy-MM-dd");
        }

        // Saves the name only; the email cannot be changed from this page.
        protected void btnSave_Click(object sender, EventArgs e)
        {
            Page.Validate("Profile");
            if (!Page.IsValid) return;
            string name = txtFullName.Text.Trim();
            // Same name rule as the Register page (2-100 characters, at least one letter).
            if (!AuthHelper.IsValidFullName(name))
            {
                lblMessage.Text = "Enter a name containing 2 to 100 characters and at least one letter.";
                return;
            }
            try
            {
                DBHelper.ExecuteNonQuery(
                    "UPDATE Users SET FullName=@Name WHERE UserID=@Id",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) });
                Session["FullName"] = name;
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Profile update failed: {0}", ex);
                lblMessage.Text = "Could not save your profile.";
                return;
            }
            lblMessage.Text = "Profile saved.";
        }

        protected void btnChangePassword_Click(object sender, EventArgs e)
        {
            Page.Validate("Password");
            if (!Page.IsValid) return;
            string userId = AuthHelper.GetCurrentUserId(Session);
            DataTable users;
            try
            {
                users = DBHelper.ExecuteQuery(
                    "SELECT Email, PasswordHash FROM Users WHERE UserID = @Id",
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId });
            }
            catch (SqlException ex) { PageErrors.ShowSaveError(lblPasswordMessage, ex); return; }
            if (users.Rows.Count != 1) return;
            string email = Convert.ToString(users.Rows[0]["Email"]).ToLowerInvariant();

            // Reuse the login limit so the current password cannot be guessed here either.
            if (LoginThrottle.IsBlocked(email))
            {
                lblPasswordMessage.Text = "Too many incorrect attempts. Please try again in five minutes.";
                return;
            }
            if (!AuthHelper.VerifyPassword(txtCurrentPassword.Text, Convert.ToString(users.Rows[0]["PasswordHash"])))
            {
                LoginThrottle.RecordFailure(email);
                lblPasswordMessage.Text = "Your current password is incorrect.";
                return;
            }
            // Server-side checks, in case the browser validators were bypassed.
            if (!AuthHelper.IsStrongPassword(txtNewPassword.Text))
            {
                lblPasswordMessage.Text = "Use 10-128 characters, with uppercase and lowercase letters, a number and a symbol.";
                return;
            }
            if (txtNewPassword.Text != txtConfirmPassword.Text)
            {
                lblPasswordMessage.Text = "The new passwords do not match.";
                return;
            }
            if (txtNewPassword.Text == txtCurrentPassword.Text)
            {
                lblPasswordMessage.Text = "Choose a new password that is different from your current one.";
                return;
            }
            try
            {
                DBHelper.ExecuteNonQuery(
                    "UPDATE Users SET PasswordHash=@Hash WHERE UserID=@Id",
                    new SqlParameter("@Hash", SqlDbType.NVarChar, 256) { Value = AuthHelper.HashPassword(txtNewPassword.Text) },
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId });
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Password change failed: {0}", ex);
                lblPasswordMessage.Text = "Could not change your password. Please try again.";
                return;
            }
            LoginThrottle.Clear(email);
            lblPasswordMessage.Text = "Password changed. Use your new password next time you sign in.";
        }
    }
}
