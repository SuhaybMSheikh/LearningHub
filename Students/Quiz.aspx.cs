using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Students
{
    // Question types share the existing assessment and saved-score workflow.
    public partial class Quiz : System.Web.UI.Page
    {
        // True when the quiz could not be read from the database on this request.
        private bool loadFailed;

        protected void Page_Init(object sender, EventArgs e)
        {
            int quizId;
            if (int.TryParse(Request.QueryString["QuizID"], out quizId) && quizId > 0)
            {
                try
                {
                    rptQuestions.DataSource = DBHelper.ExecuteQuery(
                        "SELECT QuestionID, QuestionText, QuestionType, OptionsJson FROM Questions WHERE AssessmentID = @Id AND EXISTS(SELECT 1 FROM Assessments WHERE AssessmentID=@Id AND IsDeleted=0) ORDER BY SortOrder,QuestionID",
                        new SqlParameter("@Id", SqlDbType.Int) { Value = quizId });
                    rptQuestions.DataBind();
                }
                catch (SqlException ex)
                {
                    loadFailed = true;
                    System.Diagnostics.Trace.TraceError("Quiz questions could not be loaded: {0}", ex);
                }
            }
        }

        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (!loadFailed)
            {
                try { LoadQuiz(); }
                catch (SqlException ex) { loadFailed = true; System.Diagnostics.Trace.TraceError("Quiz could not be loaded: {0}", ex); }
            }
            if (loadFailed)
            {
                pnlQuiz.Visible = false;
                pnlQuizList.Visible = false;
                lblMessage.Text = PageErrors.LoadMessage;
            }
        }

        private void LoadQuiz()
        {
            int quizId;
            if (!int.TryParse(Request.QueryString["QuizID"], out quizId) || quizId <= 0)
            {
                ShowQuizList();
                return;
            }
            DataTable quiz = DBHelper.ExecuteQuery(
                @"SELECT a.Title, a.Version, r.Title AS LessonTitle FROM Assessments a
                  JOIN LearningResources r ON r.ResourceID = a.ResourceID
                  WHERE a.AssessmentID = @Id AND a.IsDeleted=0",
                new SqlParameter("@Id", SqlDbType.Int) { Value = quizId });
            if (quiz.Rows.Count == 0)
            {
                lblMessage.Text = "Quiz not found.";
                ShowQuizList();
                return;
            }
            if (rptQuestions.Items.Count == 0)
            {
                lblMessage.Text = "This quiz has no questions yet.";
                return;
            }
            if (!IsPostBack)
            {
                ViewState["QuizVersion"] = quiz.Rows[0]["Version"];
                ViewState["SubmitToken"] = FormToken.Issue(Session);
            }
            pnlQuiz.Visible = true;
            litQuizTitle.Text = Convert.ToString(quiz.Rows[0]["Title"]);
            litLessonTitle.Text = Convert.ToString(quiz.Rows[0]["LessonTitle"]);
        }

        protected void rptQuestions_ItemDataBound(object sender, RepeaterItemEventArgs e)
        {
            if(e.Item.ItemType!=ListItemType.Item && e.Item.ItemType!=ListItemType.AlternatingItem)return;
            var row=(DataRowView)e.Item.DataItem;
            var choices=(RadioButtonList)e.Item.FindControl("rblAnswer");
            string type=Convert.ToString(row["QuestionType"]);
            if(type=="ShortAnswer")
            {
                choices.Visible=false; e.Item.FindControl("txtAnswer").Visible=true; e.Item.FindControl("lblShortAnswer").Visible=true;
            }
            else if(type=="MultipleChoice")
            {
                string[] options=new System.Web.Script.Serialization.JavaScriptSerializer().Deserialize<string[]>(Convert.ToString(row["OptionsJson"]));
                for(int i=0;i<options.Length;i++) choices.Items.Add(new ListItem(Server.HtmlEncode(options[i]),(i+1).ToString()));
            }
            else { choices.Items.Add(new ListItem("True","True")); choices.Items.Add(new ListItem("False","False")); }
        }

        private void ShowQuizList()
        {
            pnlQuizList.Visible = true;
            gvQuizzes.DataSource = DBHelper.ExecuteQuery(
                @"SELECT a.AssessmentID, a.Title, r.Title AS LessonTitle
                  FROM Assessments a JOIN LearningResources r ON r.ResourceID = a.ResourceID
                  WHERE a.IsDeleted=0 AND EXISTS (SELECT 1 FROM Questions q WHERE q.AssessmentID = a.AssessmentID)
                  ORDER BY r.Title");
            gvQuizzes.DataBind();
        }

        protected void btnSubmit_Click(object sender, EventArgs e)
        {
            if (loadFailed) return;
            int quizId;
            if (!int.TryParse(Request.QueryString["QuizID"], out quizId) || quizId <= 0) return;
            try { SubmitAnswers(quizId); }
            catch (SqlException ex)
            {
                // The answers were not saved: give the form a fresh token so the student can simply try again.
                ViewState["SubmitToken"] = FormToken.Issue(Session);
                PageErrors.ShowSaveError(lblMessage, ex);
            }
        }

        private void SubmitAnswers(int quizId)
        {
            DataTable questions = DBHelper.ExecuteQuery(
                "SELECT QuestionID, CorrectAnswer, QuestionType FROM Questions WHERE AssessmentID = @Id ORDER BY SortOrder,QuestionID",
                new SqlParameter("@Id", SqlDbType.Int) { Value = quizId });
            if (questions.Rows.Count == 0 || questions.Rows.Count != rptQuestions.Items.Count)
            {
                lblMessage.Text = "This quiz changed. Reload it and try again.";
                return;
            }
            object version = DBHelper.ExecuteScalar("SELECT Version FROM Assessments WHERE AssessmentID=@Id AND IsDeleted=0",new SqlParameter("@Id",quizId));
            if(version==null || ViewState["QuizVersion"]==null || Convert.ToInt32(version)!=Convert.ToInt32(ViewState["QuizVersion"])) { lblMessage.Text="This quiz changed or was deleted. Reload it before submitting.";return; }
            int correct = 0;
            for (int i = 0; i < questions.Rows.Count; i++)
            {
                RadioButtonList answer = (RadioButtonList)rptQuestions.Items[i].FindControl("rblAnswer");
                bool shortAnswer = Convert.ToString(questions.Rows[i]["QuestionType"]) == "ShortAnswer";
                TextBox textAnswer = (TextBox)rptQuestions.Items[i].FindControl("txtAnswer");
                string selected = shortAnswer ? textAnswer.Text.Trim() : answer.SelectedValue;
                if (string.IsNullOrEmpty(selected) || selected.Length>500)
                {
                    lblMessage.Text = "Answer every question before submitting.";
                    return;
                }
                if (string.Equals(selected, Convert.ToString(questions.Rows[i]["CorrectAnswer"]),
                    StringComparison.OrdinalIgnoreCase)) correct++;
            }
            int score = (int)Math.Round(correct * 100.0 / questions.Rows.Count, MidpointRounding.AwayFromZero);
            // Spend this form's one-time token; a second submit of the same form is refused.
            if (!FormToken.Use(Session, ViewState["SubmitToken"] as string))
            {
                lblMessage.Text = "These answers were already submitted. Open the quiz again to make another attempt.";
                return;
            }
            object saved = DBHelper.ExecuteScalar(
                @"INSERT INTO Submissions (UserID, AssessmentID, Score)
                  OUTPUT INSERTED.SubmissionID SELECT @UserId, @QuizId, @Score FROM Assessments WHERE AssessmentID=@QuizId AND IsDeleted=0 AND Version=@Version",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) },
                new SqlParameter("@QuizId", SqlDbType.Int) { Value = quizId },
                new SqlParameter("@Score", SqlDbType.Int) { Value = score },
                new SqlParameter("@Version", SqlDbType.Int) { Value = ViewState["QuizVersion"] });
            if(saved==null){lblMessage.Text="This quiz changed. Reload and try again.";return;}
            int submissionId=Convert.ToInt32(saved);
            Response.Redirect("~/Students/QuizResult.aspx?SubmissionID=" + submissionId);
        }
    }
}