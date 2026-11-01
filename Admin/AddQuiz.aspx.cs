using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Linq;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    public partial class AddQuiz : System.Web.UI.Page
    {
        private int QuizId { get { int id; return int.TryParse(Request.QueryString["id"], out id) && id > 0 ? id : 0; } }
        private class Question { public string Type; public string Text; public string Answer; public string[] Options; }
        private List<Question> questions = new List<Question>();
        private readonly JavaScriptSerializer json = new JavaScriptSerializer();
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session) || AuthHelper.GetCurrentUserRole(Session) != "Admin") { Response.Redirect("~/Account/Login.aspx"); return; }
            litHeading.Text = QuizId == 0 ? "Add Quiz" : "Manage Quiz";
            btnDelete.Visible = QuizId > 0;
            if (IsPostBack) return;
            ddlLesson.DataSource = DBHelper.ExecuteQuery("SELECT ResourceID,Title FROM LearningResources ORDER BY Title");
            ddlLesson.DataTextField = "Title"; ddlLesson.DataValueField = "ResourceID"; ddlLesson.DataBind();
            ddlLesson.Items.Insert(0, new ListItem("Choose a lesson", ""));
            if (QuizId > 0)
            {
                DataTable quiz = DBHelper.ExecuteQuery("SELECT Title,ResourceID,Version FROM Assessments WHERE AssessmentID=@Id AND IsDeleted=0", new SqlParameter("@Id", QuizId));
                if (quiz.Rows.Count == 0) { lblMessage.Text = "Quiz not found or deleted."; btnSave.Enabled = btnDelete.Enabled = false; return; }
                txtTitle.Text = (string)quiz.Rows[0]["Title"]; ddlLesson.SelectedValue = Convert.ToString(quiz.Rows[0]["ResourceID"]);
                ddlLesson.Enabled = false; ViewState["Version"] = (int)quiz.Rows[0]["Version"];
                foreach (DataRow row in DBHelper.ExecuteQuery("SELECT * FROM Questions WHERE AssessmentID=@Id ORDER BY SortOrder,QuestionID", new SqlParameter("@Id", QuizId)).Rows)
                    questions.Add(new Question { Type = (string)row["QuestionType"], Text = (string)row["QuestionText"], Answer = (string)row["CorrectAnswer"],
                        Options = row["OptionsJson"] == DBNull.Value ? new string[0] : json.Deserialize<string[]>((string)row["OptionsJson"]) });
            }
            else
            {
                int lesson;
                if (int.TryParse(Request.QueryString["LessonID"], out lesson) && ddlLesson.Items.FindByValue(lesson.ToString()) != null)
                {
                    object existing = DBHelper.ExecuteScalar("SELECT AssessmentID FROM Assessments WHERE ResourceID=@Lesson AND IsDeleted=0", new SqlParameter("@Lesson", lesson));
                    if (existing != null) { Response.Redirect("~/Admin/AddQuiz.aspx?id=" + existing); return; }
                    ddlLesson.SelectedValue = lesson.ToString();
                }
            }
        }
        protected override void OnPreRender(EventArgs e)
        {
            litQuestions.Text = json.Serialize(questions).Replace("<", "\\u003c");
            if (!string.IsNullOrEmpty(lblMessage.Text)) ClientScript.RegisterStartupScript(GetType(), "quizError", "document.getElementById('"+lblMessage.ClientID+"').focus();", true);
            base.OnPreRender(e);
        }
        protected void btnSave_Click(object sender, EventArgs e)
        {
            try
            {
                string[] keys = (Request.Form["questionOrder"] ?? "").Split(new[] { ',' }, StringSplitOptions.RemoveEmptyEntries);
                if (keys.Length < 1 || keys.Length > 100 || keys.Distinct().Count() != keys.Length) throw new ArgumentException("Add 1-100 questions.");
                foreach (string key in keys)
                {
                    int n; if (!int.TryParse(key,out n) || n < 0) throw new ArgumentException("Invalid question order.");
                    questions.Add(new Question { Type = Request.Form["type_"+key], Text = (Request.Form["text_"+key] ?? "").Trim(),
                        Answer = (Request.Form["answer_"+key] ?? "").Trim(), Options = (Request.Form["options_"+key] ?? "").Split(new[] {'\n'},StringSplitOptions.None).Select(x=>x.Trim()).ToArray() });
                }
                int lesson;
                if (txtTitle.Text.Trim().Length < 3 || txtTitle.Text.Trim().Length > 150 || !int.TryParse(ddlLesson.SelectedValue,out lesson)) throw new ArgumentException("Enter a title of 3-150 characters and choose a lesson.");
                for (int i=0;i<questions.Count;i++)
                {
                    Question q=questions[i]; string prefix="Question "+(i+1)+": ";
                    if (q.Text.Length<3 || q.Text.Length>2000) throw new ArgumentException(prefix+"enter 3-2,000 characters of question text.");
                    if (q.Type=="TrueFalse") { if(q.Answer!="True" && q.Answer!="False") throw new ArgumentException(prefix+"choose True or False."); }
                    else if(q.Type=="MultipleChoice")
                    {
                        int option;
                        if(q.Options.Length<2 || q.Options.Length>6 || q.Options.Any(x=>x.Length==0 || x.Length>300) || q.Options.Distinct(StringComparer.OrdinalIgnoreCase).Count()!=q.Options.Length)
                            throw new ArgumentException(prefix+"enter 2-6 different options, one per line, up to 300 characters each.");
                        if(!int.TryParse(q.Answer,out option) || option<1 || option>q.Options.Length) throw new ArgumentException(prefix+"choose the correct option number.");
                        // Options are saved as JSON in Questions.OptionsJson (NVARCHAR(4000)). Characters such as & and '
                        // take 6 characters each in JSON, so check the saved size here instead of letting the database fail.
                        if(json.Serialize(q.Options).Length>4000) throw new ArgumentException(prefix+"the options are too long to save. Shorten them (symbols such as & and ' count as several characters).");
                    }
                    else if(q.Type=="ShortAnswer") { if(q.Answer.Length<1 || q.Answer.Length>500) throw new ArgumentException(prefix+"enter a correct answer of 1-500 characters."); }
                    else throw new ArgumentException(prefix+"choose a supported question type.");
                }
                using(var connection=DBHelper.GetConnection())
                {
                    connection.Open();
                    using(var transaction=connection.BeginTransaction())
                    {
                        int id=QuizId;
                        using(var command=new SqlCommand(id==0
                            ? "INSERT INTO Assessments(ResourceID,Title) OUTPUT INSERTED.AssessmentID VALUES(@Lesson,@Title)"
                            : "UPDATE Assessments SET Title=@Title,Version=Version+1 OUTPUT INSERTED.AssessmentID WHERE AssessmentID=@Id AND ResourceID=@Lesson AND IsDeleted=0 AND Version=@Version",connection,transaction))
                        {
                            command.Parameters.AddWithValue("@Id",id);command.Parameters.AddWithValue("@Lesson",lesson);command.Parameters.AddWithValue("@Title",txtTitle.Text.Trim());
                            command.Parameters.AddWithValue("@Version",ViewState["Version"] ?? 0);
                            object result=command.ExecuteScalar(); if(result==null) throw new ArgumentException("This quiz changed or was deleted. Reopen it before editing.");id=(int)result;
                        }
                        using(var command=new SqlCommand("DELETE FROM Questions WHERE AssessmentID=@Id",connection,transaction)) { command.Parameters.AddWithValue("@Id",id);command.ExecuteNonQuery(); }
                        for(int i=0;i<questions.Count;i++)
                            using(var command=new SqlCommand("INSERT INTO Questions(AssessmentID,QuestionText,CorrectAnswer,QuestionType,OptionsJson,SortOrder) VALUES(@Id,@Text,@Answer,@Type,@Options,@Order)",connection,transaction))
                            {
                                Question q=questions[i];command.Parameters.AddWithValue("@Id",id);command.Parameters.AddWithValue("@Text",q.Text);command.Parameters.AddWithValue("@Answer",q.Answer);
                                command.Parameters.AddWithValue("@Type",q.Type);command.Parameters.AddWithValue("@Options",q.Type=="MultipleChoice" ? (object)json.Serialize(q.Options):DBNull.Value);command.Parameters.AddWithValue("@Order",i+1);command.ExecuteNonQuery();
                            }
                        transaction.Commit();
                    }
                }
                Response.Redirect("~/Admin/ManageResources.aspx?quizSaved=1",false);Context.ApplicationInstance.CompleteRequest();
            }
            catch(ArgumentException ex){lblMessage.Text=HttpUtility.HtmlEncode(ex.Message);}
            catch(SqlException ex){System.Diagnostics.Trace.TraceError("Quiz save: {0}",ex);lblMessage.Text=ex.Number==2601 || ex.Number==2627 ? "This lesson already has a quiz. Open Manage Quiz from the lesson list." : "Could not save the quiz. Check the database and run Database/AddQuizQuestionTypes.sql.";}
        }
        protected void btnDelete_Click(object sender,EventArgs e)
        {
            if(QuizId<=0)return;
            int changed=DBHelper.ExecuteNonQuery("UPDATE Assessments SET IsDeleted=1,Version=Version+1 WHERE AssessmentID=@Id AND IsDeleted=0 AND Version=@Version",new SqlParameter("@Id",QuizId),new SqlParameter("@Version",ViewState["Version"] ?? 0));
            if(changed==0){lblMessage.Text="Quiz changed or was deleted. Reopen it before trying again.";return;}
            Response.Redirect("~/Admin/ManageResources.aspx?quizDeleted=1",false);Context.ApplicationInstance.CompleteRequest();
        }
    }
}
