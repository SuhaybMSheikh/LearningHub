using System;
using System.Data.SqlClient;

namespace LearningHub.Account
{
    // Owner: Member B
    public partial class Register : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
        }

        protected void btnRegister_Click(object sender, EventArgs e)
        {
            if (!Page.IsValid) return;

            string fullName = txtFullName.Text.Trim();
            string email = txtEmail.Text.Trim();
            string hashedPassword = AuthHelper.HashPassword(txtPassword.Text);

            // TODO (Member B): check for a duplicate email first and show a friendly
            // message instead of letting the UNIQUE constraint throw a raw SQL error.
            try
            {
                DBHelper.ExecuteNonQuery(
                    "INSERT INTO Users (FullName, Email, PasswordHash, Role) VALUES (@FullName, @Email, @PasswordHash, 'Member')",
                    new SqlParameter("@FullName", fullName),
                    new SqlParameter("@Email", email),
                    new SqlParameter("@PasswordHash", hashedPassword));

                lblMessage.ForeColor = System.Drawing.Color.Green;
                lblMessage.Text = "Registration successful. You can now log in.";
            }
            catch (SqlException)
            {
                lblMessage.ForeColor = System.Drawing.Color.Red;
                lblMessage.Text = "That email may already be registered, or a database error occurred.";
            }
        }
    }
}
