using System;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub.Account
{
    // Owner: Member B
    public partial class Login : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (AuthHelper.IsLoggedIn(Session))
            {
                Response.Redirect("~/Member/Dashboard.aspx");
            }
        }

        protected void btnLogin_Click(object sender, EventArgs e)
        {
            if (!Page.IsValid) return;

            string email = txtEmail.Text.Trim();
            string hashedPassword = AuthHelper.HashPassword(txtPassword.Text);

            // TODO (Member B): confirm column/table names match your final schema.
            DataTable result = DBHelper.ExecuteQuery(
                "SELECT UserID, FullName, Role FROM Users WHERE Email = @Email AND PasswordHash = @PasswordHash",
                new SqlParameter("@Email", email),
                new SqlParameter("@PasswordHash", hashedPassword));

            if (result.Rows.Count == 1)
            {
                DataRow row = result.Rows[0];
                AuthHelper.LogIn(
                    Session,
                    Convert.ToInt32(row["UserID"]),
                    row["FullName"].ToString(),
                    row["Role"].ToString());

                Response.Redirect("~/Member/Dashboard.aspx");
            }
            else
            {
                lblMessage.Text = "Invalid email or password.";
            }
        }
    }
}
