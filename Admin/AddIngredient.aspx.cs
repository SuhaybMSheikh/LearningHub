using System;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web.UI.WebControls;
namespace LearningHub.Admin
{
    public partial class AddIngredient : System.Web.UI.Page
    {
        private int IngredientId { get {int id;return int.TryParse(Request.QueryString["id"],out id)&&id>0?id:0;} }
        protected void Page_Load(object sender,EventArgs e)
        {
            if(!AuthHelper.IsLoggedIn(Session)||AuthHelper.GetCurrentUserRole(Session)!="Admin"){Response.Redirect("~/Account/Login.aspx");return;}
            if(IsPostBack)return;
            ddlCategory.DataSource=DBHelper.ExecuteQuery("SELECT FoodCategoryID,CategoryName FROM FoodCategories ORDER BY CategoryName");
            ddlCategory.DataTextField="CategoryName";ddlCategory.DataValueField="FoodCategoryID";ddlCategory.DataBind();ddlCategory.Items.Insert(0,new ListItem("Choose a category",""));
            btnSaveFood.Text=IngredientId==0?"Add ingredient":"Save ingredient";
            litHeading.Text=IngredientId==0?"Add ingredient":"Edit ingredient";
            if(IngredientId>0)LoadIngredient();
        }
        protected override void OnPreRender(EventArgs e)
        {
            if (!string.IsNullOrEmpty(lblFoodMessage.Text))
                ClientScript.RegisterStartupScript(GetType(), "ingredientError", "document.getElementById('"+lblFoodMessage.ClientID+"').focus();", true);
            base.OnPreRender(e);
        }
        private void LoadIngredient()
        {
            int id=IngredientId;
            DataTable food = DBHelper.ExecuteQuery("SELECT * FROM FoodItems WHERE FoodItemID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            if (food.Rows.Count == 0) { lblFoodMessage.Text="Ingredient not found.";btnSaveFood.Enabled=false;return; }
            DataRow row = food.Rows[0];

            ddlCategory.SelectedValue = Convert.ToString(row["FoodCategoryID"]);
            txtFoodName.Text = Convert.ToString(row["FoodName"]);
            txtServing.Text = Convert.ToString(row["ServingDescription"]);
            txtCalories.Text = Convert.ToDecimal(row["Calories"]).ToString("0.##", CultureInfo.InvariantCulture);
            txtProtein.Text = Convert.ToDecimal(row["ProteinGrams"]).ToString("0.##", CultureInfo.InvariantCulture);
            txtCarbs.Text = Convert.ToDecimal(row["CarbsGrams"]).ToString("0.##", CultureInfo.InvariantCulture);
            txtFat.Text = Convert.ToDecimal(row["FatGrams"]).ToString("0.##", CultureInfo.InvariantCulture);
            ddlBuilderSection.SelectedValue = Convert.ToString(row["BuilderSection"]);
            ddlServedIn.SelectedValue = row["ServedIn"] == DBNull.Value ? "" : Convert.ToString(row["ServedIn"]);
            btnSaveFood.Text = "Save ingredient";
        }
        protected void btnSaveFood_Click(object sender, EventArgs e)
        {
            Page.Validate("Food");
            if (!Page.IsValid) return;
            int categoryId;
            string newCategory = txtNewCategory.Text.Trim();
            string name = txtFoodName.Text.Trim();
            string serving = txtServing.Text.Trim();
            decimal calories, protein, carbs, fat;
            if ((!int.TryParse(ddlCategory.SelectedValue, out categoryId) && newCategory.Length == 0) ||
                name.Length < 2 || name.Length > 150 || serving.Length == 0 || serving.Length > 100 ||
                !TryNutrition(txtCalories.Text, 10000m, out calories) ||
                !TryNutrition(txtProtein.Text, 1000m, out protein) ||
                !TryNutrition(txtCarbs.Text, 1000m, out carbs) ||
                !TryNutrition(txtFat.Text, 1000m, out fat))
            {
                lblFoodMessage.Text = "Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.";
                return;
            }
            if (newCategory.Length > 0 && (newCategory.Length < 2 || newCategory.Length > 100)) { lblFoodMessage.Text="Use 2-100 characters for the category name."; return; }
            int builderSection;
            if (!int.TryParse(ddlBuilderSection.SelectedValue, out builderSection) || builderSection < 1 || builderSection > 3) { lblFoodMessage.Text="Choose a meal builder section."; return; }
            string servedIn = ddlServedIn.SelectedValue;
            if (builderSection == 1 && servedIn != "Plate" && servedIn != "Bowl" && servedIn != "Sandwich") { lblFoodMessage.Text="Choose whether this base is served on a plate, in a bowl or as a sandwich."; return; }
            if (builderSection != 1) servedIn = null;
            int id = IngredientId;
            try
            {
                using (var connection=DBHelper.GetConnection())
                {
                    connection.Open();
                    using(var transaction=connection.BeginTransaction())
                    {
                        if(newCategory.Length>0)
                        using(var command=new SqlCommand("SELECT TOP 1 FoodCategoryID FROM FoodCategories WITH(UPDLOCK,HOLDLOCK) WHERE LOWER(CategoryName)=LOWER(@Name)",connection,transaction))
                        {
                            command.Parameters.AddWithValue("@Name",newCategory);object existing=command.ExecuteScalar();
                            if(existing!=null)categoryId=(int)existing;
                            else {command.CommandText="INSERT INTO FoodCategories(CategoryName) OUTPUT INSERTED.FoodCategoryID VALUES(@Name)";categoryId=(int)command.ExecuteScalar();}
                        }
                        using(var command=new SqlCommand("SELECT COUNT(*) FROM FoodItems WITH(UPDLOCK,HOLDLOCK) WHERE LOWER(FoodName)=LOWER(@Name) AND FoodCategoryID=@Category AND FoodItemID<>@Id",connection,transaction))
                        {
                            command.Parameters.AddWithValue("@Name",name);command.Parameters.AddWithValue("@Category",categoryId);command.Parameters.AddWithValue("@Id",id);
                            if(Convert.ToInt32(command.ExecuteScalar())>0){lblFoodMessage.Text="That ingredient already exists in this category.";return;}
                        }
                        string sql = id == 0
                            ? @"INSERT INTO FoodItems (FoodCategoryID, FoodName, ServingDescription, Calories, ProteinGrams, CarbsGrams, FatGrams, BuilderSection, ServedIn)
                                VALUES (@CategoryId, @Name, @Serving, @Calories, @Protein, @Carbs, @Fat, @Section, @ServedIn)"
                            : @"UPDATE FoodItems SET FoodCategoryID = @CategoryId, FoodName = @Name,
                                   ServingDescription = @Serving, Calories = @Calories, ProteinGrams = @Protein,
                                   CarbsGrams = @Carbs, FatGrams = @Fat, BuilderSection = @Section,
                                   ServedIn = @ServedIn WHERE FoodItemID = @Id";
                        using(var command=new SqlCommand(sql,connection,transaction))
                        {
                        command.Parameters.AddRange(new SqlParameter[] {
                            new SqlParameter("@CategoryId", SqlDbType.Int) { Value = categoryId },
                            new SqlParameter("@Name", SqlDbType.NVarChar, 150) { Value = name },
                            new SqlParameter("@Serving", SqlDbType.NVarChar, 100) { Value = serving },
                            new SqlParameter("@Calories", SqlDbType.Decimal) { Value = calories },
                            new SqlParameter("@Protein", SqlDbType.Decimal) { Value = protein },
                            new SqlParameter("@Carbs", SqlDbType.Decimal) { Value = carbs },
                            new SqlParameter("@Fat", SqlDbType.Decimal) { Value = fat },
                            new SqlParameter("@Section", SqlDbType.TinyInt) { Value = builderSection },
                            new SqlParameter("@ServedIn", SqlDbType.NVarChar, 10) { Value = (object)servedIn ?? DBNull.Value },
                            new SqlParameter("@Id", SqlDbType.Int) { Value = id } });
                        if(command.ExecuteNonQuery()!=1){lblFoodMessage.Text="Ingredient no longer exists.";return;}
                        }
                        transaction.Commit();
                    }
                }
                Response.Redirect("~/Admin/ManageFood.aspx?saved=1",false);Context.ApplicationInstance.CompleteRequest();
            }
            catch(SqlException ex){System.Diagnostics.Trace.TraceError("Ingredient save: {0}",ex);lblFoodMessage.Text="Could not save the ingredient. Check the category and database connection.";}

        }

        private static bool TryNutrition(string input, decimal maximum, out decimal value)
        {
            return decimal.TryParse(input.Trim(), NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out value)
                && value >= 0 && value <= maximum && decimal.Round(value, 2) == value;
        }

        protected void btnClearFood_Click(object sender,EventArgs e){Response.Redirect("~/Admin/AddIngredient.aspx"+(IngredientId>0?"?id="+IngredientId:""));}
    }
}
