using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;
namespace LearningHub.Admin
{
    public partial class ManageFood : System.Web.UI.Page
    {
        protected void Page_Load(object sender,EventArgs e)
        {
            if(!AuthHelper.IsLoggedIn(Session)||AuthHelper.GetCurrentUserRole(Session)!="Admin"){Response.Redirect("~/Account/Login.aspx");return;}
            if(IsPostBack)return;
            try
            {
                ddlCategory.DataSource=DBHelper.ExecuteQuery("SELECT FoodCategoryID,CategoryName FROM FoodCategories ORDER BY CategoryName");ddlCategory.DataTextField="CategoryName";ddlCategory.DataValueField="FoodCategoryID";ddlCategory.DataBind();ddlCategory.Items.Insert(0,new ListItem("All categories","0"));
                BindFoods();if(Request.QueryString["saved"]=="1")lblFoodMessage.Text="Ingredient saved.";
            }
            catch(SqlException ex){PageErrors.ShowLoadError(lblFoodMessage,ex);}
        }
        protected void btnFilter_Click(object sender,EventArgs e){lblFoodMessage.Text="";try{BindFoods();}catch(SqlException ex){PageErrors.ShowLoadError(lblFoodMessage,ex);}}
        private void BindFoods()
        {
            int category;int.TryParse(ddlCategory.SelectedValue,out category);
            DataTable foods=DBHelper.ExecuteQuery(@"SELECT f.*,c.CategoryName FROM FoodItems f JOIN FoodCategories c ON c.FoodCategoryID=f.FoodCategoryID
                WHERE (@Category=0 OR f.FoodCategoryID=@Category) AND (@Search=N'' OR CHARINDEX(@Search,f.FoodName)>0) ORDER BY c.CategoryName,f.FoodName",
                new SqlParameter("@Category",category),new SqlParameter("@Search",SqlDbType.NVarChar,150){Value=txtSearch.Text.Trim()});
            gvFoods.DataSource=foods;gvFoods.DataBind();lblCount.Text=foods.Rows.Count+" ingredient(s)";
        }
        protected void gvFoods_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvFoods.DataKeys[e.RowIndex].Value);
            int used;
            try
            {
                used = Convert.ToInt32(DBHelper.ExecuteScalar(
                    "SELECT COUNT(*) FROM MealPlanItems WHERE FoodItemID = @Id",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            }
            catch (SqlException ex) { PageErrors.ShowSaveError(lblFoodMessage, ex); return; }
            if (used > 0)
            {
                lblFoodMessage.Text = "This food is used in a saved meal plan. Edit it instead of deleting it.";
                return;
            }
            // ExecuteNonQuery returns how many rows were deleted (0 if another tab already deleted it).
            try { int deleted = DBHelper.ExecuteNonQuery("DELETE FROM FoodItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            BindFoods();
            lblFoodMessage.Text = deleted == 1 ? "Ingredient deleted." : "This ingredient was already deleted."; }
            catch(SqlException ex){System.Diagnostics.Trace.TraceError("Ingredient delete: {0}",ex);lblFoodMessage.Text="Could not delete this ingredient. It may now be used in a saved plan.";}
        }

    }
}