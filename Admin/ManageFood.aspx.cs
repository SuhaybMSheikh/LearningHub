using System;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    public partial class ManageFood : System.Web.UI.Page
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
            BindFoods();
        }

        private void BindCategories()
        {
            DataTable categories = DBHelper.ExecuteQuery(
                "SELECT FoodCategoryID, CategoryName FROM FoodCategories ORDER BY CategoryName");
            gvCategories.DataSource = categories;
            gvCategories.DataBind();
            ddlCategory.DataSource = categories;
            ddlCategory.DataTextField = "CategoryName";
            ddlCategory.DataValueField = "FoodCategoryID";
            ddlCategory.DataBind();
            ddlCategory.Items.Insert(0, new ListItem("Choose a category", ""));
        }

        private void BindFoods()
        {
            gvFoods.DataSource = DBHelper.ExecuteQuery(
                @"SELECT f.FoodItemID, f.FoodName, c.CategoryName, f.ServingDescription,
                         f.Calories, f.ProteinGrams, f.CarbsGrams, f.FatGrams
                  FROM FoodItems f JOIN FoodCategories c ON c.FoodCategoryID = f.FoodCategoryID
                  ORDER BY c.CategoryName, f.FoodName");
            gvFoods.DataBind();
        }

        protected void btnSaveCategory_Click(object sender, EventArgs e)
        {
            Page.Validate("Category");
            if (!Page.IsValid) return;
            string name = txtCategoryName.Text.Trim();
            if (name.Length < 2 || name.Length > 100)
            {
                lblCategoryMessage.Text = "Use 2–100 characters for the category name.";
                return;
            }
            int id = ViewState["EditCategoryId"] == null ? 0 : (int)ViewState["EditCategoryId"];
            int duplicate = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM FoodCategories WHERE LOWER(CategoryName) = LOWER(@Name) AND FoodCategoryID <> @Id",
                new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (duplicate > 0)
            {
                lblCategoryMessage.Text = "That category already exists.";
                return;
            }
            if (id == 0)
                DBHelper.ExecuteNonQuery("INSERT INTO FoodCategories (CategoryName) VALUES (@Name)",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name });
            else
                DBHelper.ExecuteNonQuery("UPDATE FoodCategories SET CategoryName = @Name WHERE FoodCategoryID = @Id",
                    new SqlParameter("@Name", SqlDbType.NVarChar, 100) { Value = name },
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearCategory();
            ClearFood();
            BindAll();
            lblCategoryMessage.Text = "Category saved.";
        }

        protected void gvCategories_SelectedIndexChanged(object sender, EventArgs e)
        {
            int id = Convert.ToInt32(gvCategories.SelectedDataKey.Value);
            DataTable category = DBHelper.ExecuteQuery(
                "SELECT CategoryName FROM FoodCategories WHERE FoodCategoryID = @Id",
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
            int count = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM FoodItems WHERE FoodCategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (count > 0)
            {
                lblCategoryMessage.Text = "Move or delete this category's foods first.";
                return;
            }
            DBHelper.ExecuteNonQuery("DELETE FROM FoodCategories WHERE FoodCategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearCategory();
            ClearFood();
            BindAll();
            lblCategoryMessage.Text = "Category deleted.";
        }

        protected void btnClearCategory_Click(object sender, EventArgs e) { ClearCategory(); }
        private void ClearCategory()
        {
            ViewState["EditCategoryId"] = null;
            txtCategoryName.Text = "";
            btnSaveCategory.Text = "Add category";
        }

        protected void btnSaveFood_Click(object sender, EventArgs e)
        {
            Page.Validate("Food");
            if (!Page.IsValid) return;
            int categoryId;
            string name = txtFoodName.Text.Trim();
            string serving = txtServing.Text.Trim();
            decimal calories, protein, carbs, fat;
            if (!int.TryParse(ddlCategory.SelectedValue, out categoryId) ||
                name.Length < 2 || name.Length > 150 || serving.Length == 0 || serving.Length > 100 ||
                !TryNutrition(txtCalories.Text, 10000m, out calories) ||
                !TryNutrition(txtProtein.Text, 1000m, out protein) ||
                !TryNutrition(txtCarbs.Text, 1000m, out carbs) ||
                !TryNutrition(txtFat.Text, 1000m, out fat))
            {
                lblFoodMessage.Text = "Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.";
                return;
            }
            int exists = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM FoodCategories WHERE FoodCategoryID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = categoryId }));
            if (exists == 0)
            {
                lblFoodMessage.Text = "Choose an existing category.";
                return;
            }
            int id = ViewState["EditFoodId"] == null ? 0 : (int)ViewState["EditFoodId"];
            int duplicate = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM FoodItems WHERE LOWER(FoodName) = LOWER(@Name) AND FoodCategoryID = @CategoryId AND FoodItemID <> @Id",
                new SqlParameter("@Name", SqlDbType.NVarChar, 150) { Value = name },
                new SqlParameter("@CategoryId", SqlDbType.Int) { Value = categoryId },
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (duplicate > 0)
            {
                lblFoodMessage.Text = "That food already exists in this category.";
                return;
            }
            string sql = id == 0
                ? @"INSERT INTO FoodItems (FoodCategoryID, FoodName, ServingDescription, Calories, ProteinGrams, CarbsGrams, FatGrams)
                    VALUES (@CategoryId, @Name, @Serving, @Calories, @Protein, @Carbs, @Fat)"
                : @"UPDATE FoodItems SET FoodCategoryID = @CategoryId, FoodName = @Name,
                       ServingDescription = @Serving, Calories = @Calories, ProteinGrams = @Protein,
                       CarbsGrams = @Carbs, FatGrams = @Fat WHERE FoodItemID = @Id";
            DBHelper.ExecuteNonQuery(sql,
                new SqlParameter("@CategoryId", SqlDbType.Int) { Value = categoryId },
                new SqlParameter("@Name", SqlDbType.NVarChar, 150) { Value = name },
                new SqlParameter("@Serving", SqlDbType.NVarChar, 100) { Value = serving },
                new SqlParameter("@Calories", SqlDbType.Decimal) { Value = calories },
                new SqlParameter("@Protein", SqlDbType.Decimal) { Value = protein },
                new SqlParameter("@Carbs", SqlDbType.Decimal) { Value = carbs },
                new SqlParameter("@Fat", SqlDbType.Decimal) { Value = fat },
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearFood();
            BindFoods();
            lblFoodMessage.Text = "Food saved.";
        }

        private static bool TryNutrition(string input, decimal maximum, out decimal value)
        {
            return decimal.TryParse(input.Trim(), NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out value)
                && value >= 0 && value <= maximum && decimal.Round(value, 2) == value;
        }

        protected void gvFoods_SelectedIndexChanged(object sender, EventArgs e)
        {
            int id = Convert.ToInt32(gvFoods.SelectedDataKey.Value);
            DataTable food = DBHelper.ExecuteQuery("SELECT * FROM FoodItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            if (food.Rows.Count == 0) return;
            DataRow row = food.Rows[0];
            ViewState["EditFoodId"] = id;
            ddlCategory.SelectedValue = Convert.ToString(row["FoodCategoryID"]);
            txtFoodName.Text = Convert.ToString(row["FoodName"]);
            txtServing.Text = Convert.ToString(row["ServingDescription"]);
            txtCalories.Text = Convert.ToDecimal(row["Calories"]).ToString("0.##", CultureInfo.InvariantCulture);
            txtProtein.Text = Convert.ToDecimal(row["ProteinGrams"]).ToString("0.##", CultureInfo.InvariantCulture);
            txtCarbs.Text = Convert.ToDecimal(row["CarbsGrams"]).ToString("0.##", CultureInfo.InvariantCulture);
            txtFat.Text = Convert.ToDecimal(row["FatGrams"]).ToString("0.##", CultureInfo.InvariantCulture);
            btnSaveFood.Text = "Save food";
        }

        protected void gvFoods_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvFoods.DataKeys[e.RowIndex].Value);
            int used = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM MealPlanItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (used > 0)
            {
                lblFoodMessage.Text = "This food is used in a saved meal plan. Edit it instead of deleting it.";
                return;
            }
            DBHelper.ExecuteNonQuery("DELETE FROM FoodItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearFood();
            BindFoods();
            lblFoodMessage.Text = "Food deleted.";
        }

        protected void btnClearFood_Click(object sender, EventArgs e) { ClearFood(); }
        private void ClearFood()
        {
            ViewState["EditFoodId"] = null;
            ddlCategory.ClearSelection();
            txtFoodName.Text = "";
            txtServing.Text = "100 g";
            txtCalories.Text = txtProtein.Text = txtCarbs.Text = txtFat.Text = "";
            btnSaveFood.Text = "Add food";
        }
    }
}