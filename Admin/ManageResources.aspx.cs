using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    // Uses the current Categories and LearningResources tables for lesson CRUD.
    public partial class ManageResources : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");
            if (!IsPostBack) BindAll();
        }

        private void BindAll()
        {
            BindCategories();
            BindResources();
        }

        private void BindCategories()
        {
            DataTable categories = DBHelper.ExecuteQuery(
                "SELECT CategoryID, CategoryName FROM Categories ORDER BY CategoryName");
            gvCategories.DataSource = categories;
            gvCategories.DataBind();
            ddlResourceCategory.DataSource = categories;
            ddlResourceCategory.DataTextField = "CategoryName";
            ddlResourceCategory.DataValueField = "CategoryID";
            ddlResourceCategory.DataBind();
            ddlResourceCategory.Items.Insert(0, new ListItem("Choose a category", ""));
        }

        private void BindResources()
        {
            gvResources.DataSource = DBHelper.ExecuteQuery(
                @"SELECT r.ResourceID, r.Title, c.CategoryName, r.DateCreated
                  FROM LearningResources r JOIN Categories c ON c.CategoryID = r.CategoryID
                  ORDER BY r.DateCreated DESC, r.ResourceID DESC");
            gvResources.DataBind();
        }

        protected void btnSaveCategory_Click(object sender, EventArgs e)
        {
            Page.Validate("Category");
            if (!Page.IsValid) return;
            string name = txtCategoryName.Text.Trim();
            int id = ViewState["EditCategoryId"] == null ? 0 : (int)ViewState["EditCategoryId"];
            if (name.Length < 2 || name.Length > 100)
            {
                lblCategoryMessage.Text = "Use 2–100 characters for the category name.";
                return;
            }
            int duplicate = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM Categories WHERE LOWER(CategoryName) = LOWER(@Name) AND CategoryID <> @Id",
                new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (duplicate > 0)
            {
                lblCategoryMessage.Text = "That category already exists.";
                return;
            }
            if (id == 0)
                DBHelper.ExecuteNonQuery("INSERT INTO Categories (CategoryName) VALUES (@Name)",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name });
            else
                DBHelper.ExecuteNonQuery("UPDATE Categories SET CategoryName = @Name WHERE CategoryID = @Id",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearCategory();
            ClearResource();
            BindAll();
            lblCategoryMessage.Text = "Category saved.";
        }

        protected void gvCategories_SelectedIndexChanged(object sender, EventArgs e)
        {
            int id = Convert.ToInt32(gvCategories.SelectedDataKey.Value);
            DataTable category = DBHelper.ExecuteQuery("SELECT CategoryName FROM Categories WHERE CategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            if (category.Rows.Count == 0) return;
            ViewState["EditCategoryId"] = id;
            txtCategoryName.Text = Convert.ToString(category.Rows[0]["CategoryName"]);
            btnSaveCategory.Text = "Save category";
        }

        protected void gvCategories_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvCategories.DataKeys[e.RowIndex].Value);
            int lessons = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM LearningResources WHERE CategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (lessons > 0)
            {
                lblCategoryMessage.Text = "Delete or move this category's lessons first.";
                return;
            }
            DBHelper.ExecuteNonQuery("DELETE FROM Categories WHERE CategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearCategory();
            ClearResource();
            BindAll();
            lblCategoryMessage.Text = "Category deleted.";
        }

        protected void btnCancelCategory_Click(object sender, EventArgs e) { ClearCategory(); }
        private void ClearCategory()
        {
            ViewState["EditCategoryId"] = null;
            txtCategoryName.Text = "";
            btnSaveCategory.Text = "Add category";
        }

        protected void btnSaveResource_Click(object sender, EventArgs e)
        {
            Page.Validate("Resource");
            if (!Page.IsValid) return;
            string title = txtTitle.Text.Trim();
            string content = txtDescription.Text.Trim();
            int categoryId;
            if (title.Length < 3 || title.Length > 150 || content.Length < 20 || content.Length > 4000 ||
                !int.TryParse(ddlResourceCategory.SelectedValue, out categoryId))
            {
                lblResourceMessage.Text = "Use a title of 3–150 characters, at least 20 characters of content, and choose a category.";
                return;
            }
            int categoryExists = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM Categories WHERE CategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = categoryId }));
            if (categoryExists == 0)
            {
                lblResourceMessage.Text = "Choose an existing category.";
                return;
            }
            int id = ViewState["EditResourceId"] == null ? 0 : (int)ViewState["EditResourceId"];
            if (id == 0)
                DBHelper.ExecuteNonQuery(
                    "INSERT INTO LearningResources (Title, Description, CategoryID, CreatedBy) VALUES (@Title, @Description, @CategoryId, @CreatedBy)",
                    new SqlParameter("@Title", SqlDbType.NVarChar, 150) { Value = title },
                    new SqlParameter("@Description", SqlDbType.NVarChar, -1) { Value = content },
                    new SqlParameter("@CategoryId", SqlDbType.Int) { Value = categoryId },
                    new SqlParameter("@CreatedBy", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) });
            else
                DBHelper.ExecuteNonQuery(
                    "UPDATE LearningResources SET Title = @Title, Description = @Description, CategoryID = @CategoryId WHERE ResourceID = @Id",
                    new SqlParameter("@Title", SqlDbType.NVarChar, 150) { Value = title },
                    new SqlParameter("@Description", SqlDbType.NVarChar, -1) { Value = content },
                    new SqlParameter("@CategoryId", SqlDbType.Int) { Value = categoryId },
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearResource();
            BindResources();
            lblResourceMessage.Text = "Lesson saved.";
        }

        protected void gvResources_SelectedIndexChanged(object sender, EventArgs e)
        {
            int id = Convert.ToInt32(gvResources.SelectedDataKey.Value);
            DataTable resource = DBHelper.ExecuteQuery(
                "SELECT Title, Description, CategoryID FROM LearningResources WHERE ResourceID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            if (resource.Rows.Count == 0) return;
            ViewState["EditResourceId"] = id;
            txtTitle.Text = Convert.ToString(resource.Rows[0]["Title"]);
            txtDescription.Text = Convert.ToString(resource.Rows[0]["Description"]);
            ddlResourceCategory.SelectedValue = Convert.ToString(resource.Rows[0]["CategoryID"]);
            btnSaveResource.Text = "Save lesson";
        }

        protected void gvResources_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvResources.DataKeys[e.RowIndex].Value);
            try
            {
                DBHelper.ExecuteNonQuery("DELETE FROM LearningResources WHERE ResourceID = @Id",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
                ClearResource();
                BindResources();
                lblResourceMessage.Text = "Lesson deleted.";
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Lesson deletion failed: {0}", ex);
                lblResourceMessage.Text = ex.Number == 547
                    ? "This lesson has related activity and cannot be deleted yet."
                    : "Could not delete the lesson.";
            }
        }

        protected void btnCancelResource_Click(object sender, EventArgs e) { ClearResource(); }
        private void ClearResource()
        {
            ViewState["EditResourceId"] = null;
            txtTitle.Text = "";
            txtDescription.Text = "";
            ddlResourceCategory.ClearSelection();
            btnSaveResource.Text = "Add lesson";
        }
    }
}