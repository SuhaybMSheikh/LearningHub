using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Public
{
    public partial class Browse : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                try
                {
                    ddlCategory.DataSource = DBHelper.ExecuteQuery(
                        "SELECT CategoryID, CategoryName FROM Categories ORDER BY CategoryName");
                    ddlCategory.DataTextField = "CategoryName";
                    ddlCategory.DataValueField = "CategoryID";
                    ddlCategory.DataBind();
                    ddlCategory.Items.Insert(0, new ListItem("All categories", ""));
                    LoadResources();
                }
                catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
            }
        }

        protected void btnSearch_Click(object sender, EventArgs e)
        {
            try { LoadResources(); }
            catch (SqlException ex) { PageErrors.ShowLoadError(lblMessage, ex); }
        }

        private void LoadResources()
        {
            string search = txtSearch.Text.Trim();
            if (search.Length > 100)
            {
                lblMessage.Text = "Keep your search under 100 characters.";
                return;
            }

            int categoryId;
            if (!int.TryParse(ddlCategory.SelectedValue, out categoryId)) categoryId = 0;
            DataTable resources = DBHelper.ExecuteQuery(
                @"SELECT r.ResourceID, r.Title, c.CategoryName,
                         LEFT(COALESCE(r.Description, N''), 180) AS Preview
                  FROM LearningResources r
                  JOIN Categories c ON c.CategoryID = r.CategoryID
                  WHERE (@CategoryID = 0 OR r.CategoryID = @CategoryID)
                    AND (@Search = N'' OR CHARINDEX(@Search, r.Title) > 0
                         OR CHARINDEX(@Search, c.CategoryName) > 0)
                  ORDER BY r.Title",
                new SqlParameter("@CategoryID", SqlDbType.Int) { Value = categoryId },
                new SqlParameter("@Search", SqlDbType.NVarChar, 100) { Value = search });
            gvResources.DataSource = resources;
            gvResources.DataBind();
            pnlEmpty.Visible = resources.Rows.Count == 0;
            lblMessage.Text = resources.Rows.Count + " lesson(s) found.";
        }
    }
}
