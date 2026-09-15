using System;
using System.Data.SqlClient;

namespace LearningHub.Public
{
    // Owner: Member A
    public partial class Browse : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                LoadResources(null);
            }
        }

        protected void btnSearch_Click(object sender, EventArgs e)
        {
            LoadResources(txtSearch.Text.Trim());
        }

        private void LoadResources(string searchTerm)
        {
            string sql = @"SELECT r.ResourceID, r.Title, c.CategoryName
                            FROM LearningResources r
                            JOIN Categories c ON r.CategoryID = c.CategoryID";

            if (string.IsNullOrEmpty(searchTerm))
            {
                gvResources.DataSource = DBHelper.ExecuteQuery(sql);
            }
            else
            {
                sql += " WHERE r.Title LIKE @Search";
                gvResources.DataSource = DBHelper.ExecuteQuery(sql,
                    new SqlParameter("@Search", "%" + searchTerm + "%"));
            }

            gvResources.DataBind();
        }
    }
}
