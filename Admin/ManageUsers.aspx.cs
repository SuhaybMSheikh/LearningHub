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
            if (!IsPostBack)
            {
                try { BindUsers(); }
                catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
            }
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
            DataTable users;
            try
            {
                users = DBHelper.ExecuteQuery(
                    "SELECT FullName, Role FROM Users WHERE UserID = @Id",
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
            }
            catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); return; }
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
            DataTable users;
            try
            {
                users = DBHelper.ExecuteQuery(
                    "SELECT Role FROM Users WHERE UserID = @Id",
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
            }
            catch (SqlException ex) { PageErrors.ShowSaveError(lblMessage, ex); return; }
            if (users.Rows.Count == 0)
            {
                lblMessage.Text = "User not found.";
                return;
            }
            // One statement both checks and changes the role, so two Admins demoting each other at the
            // same moment cannot leave the site with no Admin. UPDLOCK/HOLDLOCK makes the second
            // statement wait for the first, then count again. A demotion is allowed only while more
            // than one Admin exists.
            int changed;
            try
            {
                changed = DBHelper.ExecuteNonQuery(
                    @"UPDATE Users SET Role = @Role
                      WHERE UserID = @Id
                        AND (@Role = N'Admin' OR Role <> N'Admin'
                             OR (SELECT COUNT(*) FROM Users WITH (UPDLOCK, HOLDLOCK) WHERE Role = N'Admin') > 1)",
                    new SqlParameter("@Role", SqlDbType.NVarChar, 20) { Value = role },
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Role change failed: {0}", ex);
                lblMessage.Text = "Could not save the role. Please try again.";
                return;
            }
            if (changed == 0)
            {
                lblMessage.Text = "The last Admin account must remain an Admin.";
                return;
            }
            ClearSelection();
            lblMessage.Text = "Role saved.";
            try { BindUsers(); }
            catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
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
            int related;
            try
            {
                related = Convert.ToInt32(DBHelper.ExecuteScalar(
                    @"SELECT (SELECT COUNT(*) FROM LearningResources WHERE CreatedBy = @Id) +
                             (SELECT COUNT(*) FROM Enrollments WHERE UserID = @Id) +
                             (SELECT COUNT(*) FROM Submissions WHERE UserID = @Id) +
                             (SELECT COUNT(*) FROM DiscussionPosts WHERE UserID = @Id) +
                             (SELECT COUNT(*) FROM Comments WHERE UserID = @Id) +
                             (SELECT COUNT(*) FROM MealPlans WHERE UserID = @Id)",
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id }));
            }
            catch (SqlException ex) { PageErrors.ShowSaveError(lblMessage, ex); return; }
            if (related > 0)
            {
                lblMessage.Text = "This user has activity and cannot be deleted here.";
                return;
            }
            try
            {
                // ExecuteNonQuery returns how many rows were deleted (0 if another tab already deleted it).
                int deleted = DBHelper.ExecuteNonQuery("DELETE FROM Users WHERE UserID = @Id",
                    new SqlParameter("@Id", SqlDbType.VarChar, 10) { Value = id });
                ClearSelection();
                BindUsers();
                lblMessage.Text = deleted == 1 ? "User deleted." : "This user was already deleted.";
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
