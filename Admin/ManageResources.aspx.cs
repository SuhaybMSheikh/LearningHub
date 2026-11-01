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
            if (!IsPostBack)
            {
                try { BindAll(); }
                catch (SqlException ex) { PageErrors.ShowLoadError(lblResourceMessage, ex); return; }
                if (Request.QueryString["quizSaved"] == "1") lblResourceMessage.Text = "Quiz saved.";
                if (Request.QueryString["quizDeleted"] == "1") lblResourceMessage.Text = "Quiz deleted. Existing student results were retained.";
                if (Request.QueryString["saved"] == "1") lblResourceMessage.Text = "Lesson saved.";
            }
        }

        private void BindAll()
        {
            ddlFilterCategory.DataSource = DBHelper.ExecuteQuery("SELECT CategoryID, CategoryName FROM Categories ORDER BY CategoryName");
            ddlFilterCategory.DataTextField = "CategoryName";
            ddlFilterCategory.DataValueField = "CategoryID";
            ddlFilterCategory.DataBind();
            ddlFilterCategory.Items.Insert(0, new ListItem("All categories", "0"));
            BindResources();
        }

        private void BindResources()
        {
            int category;
            int.TryParse(ddlFilterCategory.SelectedValue, out category);
            DataTable lessons = DBHelper.ExecuteQuery(
                @"SELECT r.ResourceID, r.Title, c.CategoryName, r.DateCreated,
                         (SELECT a.AssessmentID FROM Assessments a WHERE a.ResourceID=r.ResourceID AND a.IsDeleted=0) AS QuizID
                  FROM LearningResources r JOIN Categories c ON c.CategoryID = r.CategoryID
                  WHERE (@Category=0 OR r.CategoryID=@Category)
                    AND (@Search=N'' OR CHARINDEX(@Search,r.Title)>0)
                  ORDER BY r.DateCreated DESC, r.ResourceID DESC",
                new SqlParameter("@Category", SqlDbType.Int) { Value = category },
                new SqlParameter("@Search", SqlDbType.NVarChar,150) { Value = txtSearch.Text.Trim() });
            gvResources.DataSource = lessons;
            gvResources.DataBind();
            lblLessonCount.Text = lessons.Rows.Count + (lessons.Rows.Count == 1 ? " lesson" : " lessons");
        }

        protected void btnFilter_Click(object sender, EventArgs e)
        {
            lblResourceMessage.Text = "";
            try { BindResources(); }
            catch (SqlException ex) { PageErrors.ShowLoadError(lblResourceMessage, ex); }
        }

        protected void gvResources_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvResources.DataKeys[e.RowIndex].Value);
            try
            {
                DataTable files = DBHelper.ExecuteQuery("SELECT m.FilePath FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE s.ResourceID=@Id AND m.FilePath IS NOT NULL", new SqlParameter("@Id", id));
                // One transaction: the lesson's quizzes (including deleted ones), their questions and
                // the students' saved results for them are deleted together with the lesson.
                // If any step fails (e.g. the lesson has discussion posts), everything is rolled back.
                int deleted = Convert.ToInt32(DBHelper.ExecuteScalar(
                    @"SET XACT_ABORT ON;
                      DECLARE @Deleted INT;
                      BEGIN TRANSACTION;
                      DELETE s FROM Submissions s JOIN Assessments a ON a.AssessmentID = s.AssessmentID WHERE a.ResourceID = @Id;
                      DELETE q FROM Questions q JOIN Assessments a ON a.AssessmentID = q.AssessmentID WHERE a.ResourceID = @Id;
                      DELETE FROM Assessments WHERE ResourceID = @Id;
                      DELETE FROM LearningResources WHERE ResourceID = @Id;
                      SET @Deleted = @@ROWCOUNT;
                      COMMIT;
                      SELECT @Deleted;",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
                foreach (DataRow file in files.Rows) LessonMediaStorage.Delete(Convert.ToString(file["FilePath"]));
                BindResources();
                lblResourceMessage.Text = deleted == 1 ? "Lesson and its quiz deleted." : "This lesson was already deleted.";
            }
            catch (SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Lesson deletion failed: {0}", ex);
                lblResourceMessage.Text = ex.Number == 547
                    ? "This lesson has student progress or discussion posts, so it cannot be deleted."
                    : "Could not delete the lesson.";
            }
        }

    }
}
