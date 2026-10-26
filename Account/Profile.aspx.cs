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
            if (!IsPostBack) LoadProfile();
        }

        private void LoadProfile()
        {
            DataTable users = DBHelper.ExecuteQuery(
                "SELECT FullName, Email, Role, DateRegistered, IsEmailVerified FROM Users WHERE UserID = @Id",
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) });
            if (users.Rows.Count != 1) return;
            DataRow user = users.Rows[0];
            txtFullName.Text = Convert.ToString(user["FullName"]);
            txtEmail.Text = Convert.ToString(user["Email"]);
            lblRole.Text = Convert.ToString(user["Role"]);
            lblEmailStatus.Text = Convert.ToBoolean(user["IsEmailVerified"]) ? "Verified" : "Pending verification";
            lblJoined.Text = Convert.ToDateTime(user["DateRegistered"]).ToString("yyyy-MM-dd");
        }

        protected void btnSave_Click(object sender, EventArgs e)
        {
            Page.Validate("Profile");
            if (!Page.IsValid) return;
            string name = txtFullName.Text.Trim();
            string email = txtEmail.Text.Trim().ToLowerInvariant();
            if (name.Length < 2 || name.Length > 100 || !AuthHelper.IsValidEmail(email))
            {
                lblMessage.Text = "Use a name of 2–100 characters and a valid email address.";
                return;
            }
            string userId = AuthHelper.GetCurrentUserId(Session);
            int duplicate = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM Users WHERE LOWER(Email) = @Email AND UserID <> @Id",
                new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email },
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId }));
            if (duplicate > 0)
            {
                lblMessage.Text = "That email is already used by another account.";
                return;
            }
            try
            {
                DBHelper.ExecuteNonQuery(
                    "UPDATE Users SET FullName=@Name, Email=@Email WHERE UserID=@Id",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                    new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email },
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = userId });
                Session["FullName"] = name;
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Profile update failed: {0}", ex);
                lblMessage.Text = ex.Number == 2601 || ex.Number == 2627
                    ? "That email is already used by another account." : "Could not save your profile.";
                return;
            }
            lblMessage.Text = "Profile saved.";
        }
    }
}
