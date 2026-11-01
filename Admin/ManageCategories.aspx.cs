using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    // Add, rename and delete lesson categories (Categories) and food categories (FoodCategories).
    // Duplicate names are refused by the UNIQUE constraints and in-use categories by the foreign keys
    // (see Database/AddDataIntegrityConstraints.sql); this page turns those errors into friendly messages.
    public partial class ManageCategories : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session) || AuthHelper.GetCurrentUserRole(Session) != "Admin") { Response.Redirect("~/Account/Login.aspx"); return; }
            if (!IsPostBack) { BindLessonCategories(); BindFoodCategories(); }
        }

        private void BindLessonCategories()
        {
            gvLessonCategories.DataSource = DBHelper.ExecuteQuery(
                @"SELECT c.CategoryID, c.CategoryName,
                         (SELECT COUNT(*) FROM LearningResources r WHERE r.CategoryID = c.CategoryID) AS UsedBy
                  FROM Categories c ORDER BY c.CategoryName");
            gvLessonCategories.DataBind();
        }

        private void BindFoodCategories()
        {
            gvFoodCategories.DataSource = DBHelper.ExecuteQuery(
                @"SELECT c.FoodCategoryID, c.CategoryName,
                         (SELECT COUNT(*) FROM FoodItems f WHERE f.FoodCategoryID = c.FoodCategoryID) AS UsedBy
                  FROM FoodCategories c ORDER BY c.CategoryName");
            gvFoodCategories.DataBind();
        }

        // ---------- Lesson categories ----------
        protected void btnAddLessonCategory_Click(object sender, EventArgs e)
        {
            Page.Validate("LessonCategory");
            if (!Page.IsValid) return;
            if (Save("INSERT INTO Categories (CategoryName) VALUES (@Name)", txtNewLessonCategory.Text, 0, "Lesson category added."))
                txtNewLessonCategory.Text = "";
            BindLessonCategories();
        }
        protected void gvLessonCategories_RowEditing(object sender, GridViewEditEventArgs e)
        {
            gvLessonCategories.EditIndex = e.NewEditIndex;
            BindLessonCategories();
        }
        protected void gvLessonCategories_RowCancelingEdit(object sender, GridViewCancelEditEventArgs e)
        {
            gvLessonCategories.EditIndex = -1;
            BindLessonCategories();
        }
        protected void gvLessonCategories_RowUpdating(object sender, GridViewUpdateEventArgs e)
        {
            int id = Convert.ToInt32(gvLessonCategories.DataKeys[e.RowIndex].Value);
            string name = ((TextBox)gvLessonCategories.Rows[e.RowIndex].FindControl("txtName")).Text;
            if (Save("UPDATE Categories SET CategoryName = @Name WHERE CategoryID = @Id", name, id, "Lesson category renamed."))
                gvLessonCategories.EditIndex = -1;
            BindLessonCategories();
        }
        protected void gvLessonCategories_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvLessonCategories.DataKeys[e.RowIndex].Value);
            Delete("DELETE FROM Categories WHERE CategoryID = @Id", id, "lessons");
            BindLessonCategories();
        }

        // ---------- Food categories ----------
        protected void btnAddFoodCategory_Click(object sender, EventArgs e)
        {
            Page.Validate("FoodCategory");
            if (!Page.IsValid) return;
            if (Save("INSERT INTO FoodCategories (CategoryName) VALUES (@Name)", txtNewFoodCategory.Text, 0, "Food category added."))
                txtNewFoodCategory.Text = "";
            BindFoodCategories();
        }
        protected void gvFoodCategories_RowEditing(object sender, GridViewEditEventArgs e)
        {
            gvFoodCategories.EditIndex = e.NewEditIndex;
            BindFoodCategories();
        }
        protected void gvFoodCategories_RowCancelingEdit(object sender, GridViewCancelEditEventArgs e)
        {
            gvFoodCategories.EditIndex = -1;
            BindFoodCategories();
        }
        protected void gvFoodCategories_RowUpdating(object sender, GridViewUpdateEventArgs e)
        {
            int id = Convert.ToInt32(gvFoodCategories.DataKeys[e.RowIndex].Value);
            string name = ((TextBox)gvFoodCategories.Rows[e.RowIndex].FindControl("txtName")).Text;
            if (Save("UPDATE FoodCategories SET CategoryName = @Name WHERE FoodCategoryID = @Id", name, id, "Food category renamed."))
                gvFoodCategories.EditIndex = -1;
            BindFoodCategories();
        }
        protected void gvFoodCategories_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvFoodCategories.DataKeys[e.RowIndex].Value);
            Delete("DELETE FROM FoodCategories WHERE FoodCategoryID = @Id", id, "foods");
            BindFoodCategories();
        }

        // ---------- Shared helpers (the SQL text always comes from the handlers above, never from the user) ----------
        // Runs an INSERT or UPDATE with a validated name. Returns true when it was saved.
        private bool Save(string sql, string rawName, int id, string successMessage)
        {
            string name = (rawName ?? "").Trim();
            if (name.Length < 2 || name.Length > 100)
            {
                lblMessage.Text = "Use 2-100 characters for the category name.";
                return false;
            }
            try
            {
                int rows = DBHelper.ExecuteNonQuery(sql,
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
                lblMessage.Text = rows == 1 ? successMessage : "This category no longer exists.";
                return true;
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Category save failed: {0}", ex);
                // 2627/2601 = duplicate name (UNIQUE constraint; names are compared without letter case).
                lblMessage.Text = ex.Number == 2627 || ex.Number == 2601
                    ? "A category called \"" + System.Web.HttpUtility.HtmlEncode(name) + "\" already exists."
                    : "Could not save the category. Please try again.";
                return false;
            }
        }

        // Deletes a category; the foreign key refuses it while lessons/foods still use it.
        private void Delete(string sql, int id, string usedByWord)
        {
            try
            {
                int rows = DBHelper.ExecuteNonQuery(sql, new SqlParameter("@Id", SqlDbType.Int) { Value = id });
                lblMessage.Text = rows == 1 ? "Category deleted." : "This category was already deleted.";
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Category delete failed: {0}", ex);
                lblMessage.Text = ex.Number == 547
                    ? "This category still has " + usedByWord + ". Move or delete them first, then delete the category."
                    : "Could not delete the category. Please try again.";
            }
        }
    }
}
