using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    public partial class ManageUsers : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");
            if (!IsPostBack) BindUsers();
        }

        private void BindUsers()
        {
            gvUsers.DataSource = DBHelper.ExecuteQuery(
                @"SELECT UserID, FullName, Email, Role, DateRegistered,
                    CASE WHEN IsEmailVerified=1 THEN N'Verified' ELSE N'Pending' END AS EmailStatus
                  FROM Users ORDER BY TRY_CONVERT(INT, UserID)");
            gvUsers.DataBind();
        }

        protected void gvUsers_SelectedIndexChanged(object sender, EventArgs e)
        {
            string id = Convert.ToString(gvUsers.SelectedDataKey.Value);
            DataTable users = DBHelper.ExecuteQuery(
                "SELECT FullName, Role FROM Users WHERE UserID = @Id",
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
            if (users.Rows.Count == 0) return;
            ViewState["EditUserId"] = id;
            litSelected.Text = Convert.ToString(users.Rows[0]["FullName"]);
            ddlRole.SelectedValue = Convert.ToString(users.Rows[0]["Role"]) == "Admin" ? "Admin" : "Student";
            pnlRole.Visible = true;
        }

        protected void btnSaveRole_Click(object sender, EventArgs e)
        {
            string id = Convert.ToString(ViewState["EditUserId"]);
            string role = ddlRole.SelectedValue;
            if (string.IsNullOrEmpty(id) || (role != "Student" && role != "Admin"))
            {
                lblMessage.Text = "Choose a user and a valid role.";
                return;
            }
            if (id == AuthHelper.GetCurrentUserId(Session))
            {
                lblMessage.Text = "You cannot change your own role here.";
                return;
            }
            DataTable users = DBHelper.ExecuteQuery(
                "SELECT Role FROM Users WHERE UserID = @Id",
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
            if (users.Rows.Count == 0)
            {
                lblMessage.Text = "User not found.";
                return;
            }
            if (Convert.ToString(users.Rows[0]["Role"]) == "Admin" && role != "Admin" &&
                Convert.ToInt32(DBHelper.ExecuteScalar("SELECT COUNT(*) FROM Users WHERE Role = N'Admin'")) <= 1)
            {
                lblMessage.Text = "The last Admin account must remain an Admin.";
                return;
            }
            DBHelper.ExecuteNonQuery("UPDATE Users SET Role = @Role WHERE UserID = @Id",
                new SqlParameter("@Role", SqlDbType.NVarChar, 20) { Value = role },
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
            ClearSelection();
            BindUsers();
            lblMessage.Text = "Role saved.";
        }

        protected void gvUsers_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            string id = Convert.ToString(gvUsers.DataKeys[e.RowIndex].Value);
            if (id == AuthHelper.GetCurrentUserId(Session))
            {
                lblMessage.Text = "You cannot delete your own account.";
                return;
            }
            int related = Convert.ToInt32(DBHelper.ExecuteScalar(
                @"SELECT (SELECT COUNT(*) FROM LearningResources WHERE CreatedBy = @Id) +
                         (SELECT COUNT(*) FROM Enrollments WHERE UserID = @Id) +
                         (SELECT COUNT(*) FROM Submissions WHERE UserID = @Id) +
                         (SELECT COUNT(*) FROM DiscussionPosts WHERE UserID = @Id) +
                         (SELECT COUNT(*) FROM Comments WHERE UserID = @Id) +
                         (SELECT COUNT(*) FROM MealPlans WHERE UserID = @Id)",
                new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id }));
            if (related > 0)
            {
                lblMessage.Text = "This user has activity and cannot be deleted here.";
                return;
            }
            try
            {
                DBHelper.ExecuteNonQuery("DELETE FROM Users WHERE UserID = @Id",
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
                ClearSelection();
                BindUsers();
                lblMessage.Text = "User deleted.";
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("User deletion failed: {0}", ex);
                lblMessage.Text = "Could not delete this user.";
            }
        }

        protected void btnClear_Click(object sender, EventArgs e) { ClearSelection(); }
        private void ClearSelection()
        {
            ViewState["EditUserId"] = null;
            pnlRole.Visible = false;
        }
    }
}
