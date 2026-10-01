using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Admin
{
    // Simple true/false quiz and question management using the existing tables.
    public partial class ManageQuizzes : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            if (AuthHelper.GetCurrentUserRole(Session) != "Admin") Response.Redirect("~/Students/Dashboard.aspx");
            if (!IsPostBack) BindAll();
        }

        private void BindAll()
        {
            ddlLesson.DataSource = DBHelper.ExecuteQuery("SELECT ResourceID, Title FROM LearningResources ORDER BY Title");
            ddlLesson.DataTextField = "Title";
            ddlLesson.DataValueField = "ResourceID";
            ddlLesson.DataBind();
            ddlLesson.Items.Insert(0, new ListItem("Choose a lesson", ""));
            BindQuizzes();
            BindQuestions();
        }

        private void BindQuizzes()
        {
            DataTable quizzes = DBHelper.ExecuteQuery(
                @"SELECT a.AssessmentID, a.Title, r.Title AS LessonTitle, COUNT(q.QuestionID) AS QuestionCount
                  FROM Assessments a JOIN LearningResources r ON r.ResourceID = a.ResourceID
                  LEFT JOIN Questions q ON q.AssessmentID = a.AssessmentID
                  GROUP BY a.AssessmentID, a.Title, r.Title ORDER BY r.Title");
            gvQuizzes.DataSource = quizzes;
            gvQuizzes.DataBind();
            ddlQuestionQuiz.DataSource = quizzes;
            ddlQuestionQuiz.DataTextField = "Title";
            ddlQuestionQuiz.DataValueField = "AssessmentID";
            ddlQuestionQuiz.DataBind();
            ddlQuestionQuiz.Items.Insert(0, new ListItem("Choose a quiz", ""));
        }

        private void BindQuestions()
        {
            gvQuestions.DataSource = DBHelper.ExecuteQuery(
                @"SELECT q.QuestionID, a.Title AS QuizTitle, q.QuestionText, q.CorrectAnswer
                  FROM Questions q JOIN Assessments a ON a.AssessmentID = q.AssessmentID
                  ORDER BY a.Title, q.QuestionID");
            gvQuestions.DataBind();
        }

        protected void btnSaveQuiz_Click(object sender, EventArgs e)
        {
            Page.Validate("Quiz");
            if (!Page.IsValid) return;
            int lessonId;
            string title = txtQuizTitle.Text.Trim();
            if (!int.TryParse(ddlLesson.SelectedValue, out lessonId) || title.Length < 3 || title.Length > 150)
            {
                lblQuizMessage.Text = "Choose a lesson and use a title of 3–150 characters.";
                return;
            }
            int id = ViewState["EditQuizId"] == null ? 0 : (int)ViewState["EditQuizId"];
            int existing = Convert.ToInt32(DBHelper.ExecuteScalar(
                "SELECT COUNT(*) FROM Assessments WHERE ResourceID = @LessonId AND AssessmentID <> @Id",
                new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId },
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (existing > 0)
            {
                lblQuizMessage.Text = "This lesson already has a quiz.";
                return;
            }
            if (id == 0)
                DBHelper.ExecuteNonQuery("INSERT INTO Assessments (ResourceID, Title) VALUES (@LessonId, @Title)",
                    new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId },
                    new SqlParameter("@Title", SqlDbType.NVarChar, 150) { Value = title });
            else
                DBHelper.ExecuteNonQuery("UPDATE Assessments SET ResourceID = @LessonId, Title = @Title WHERE AssessmentID = @Id",
                    new SqlParameter("@LessonId", SqlDbType.Int) { Value = lessonId },
                    new SqlParameter("@Title", SqlDbType.NVarChar, 150) { Value = title },
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearQuiz();
            ClearQuestion();
            BindQuizzes();
            BindQuestions();
            lblQuizMessage.Text = "Quiz saved.";
        }

        protected void gvQuizzes_SelectedIndexChanged(object sender, EventArgs e)
        {
            int id = Convert.ToInt32(gvQuizzes.SelectedDataKey.Value);
            DataTable quiz = DBHelper.ExecuteQuery("SELECT ResourceID, Title FROM Assessments WHERE AssessmentID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            if (quiz.Rows.Count == 0) return;
            ViewState["EditQuizId"] = id;
            ddlLesson.SelectedValue = Convert.ToString(quiz.Rows[0]["ResourceID"]);
            txtQuizTitle.Text = Convert.ToString(quiz.Rows[0]["Title"]);
            btnSaveQuiz.Text = "Save quiz";
        }

        protected void gvQuizzes_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvQuizzes.DataKeys[e.RowIndex].Value);
            int related = Convert.ToInt32(DBHelper.ExecuteScalar(
                @"SELECT (SELECT COUNT(*) FROM Questions WHERE AssessmentID = @Id) +
                         (SELECT COUNT(*) FROM Submissions WHERE AssessmentID = @Id)",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id }));
            if (related > 0)
            {
                lblQuizMessage.Text = "Delete this quiz's questions first. Saved results cannot be deleted here.";
                return;
            }
            DBHelper.ExecuteNonQuery("DELETE FROM Assessments WHERE AssessmentID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearQuiz();
            ClearQuestion();
            BindQuizzes();
            lblQuizMessage.Text = "Quiz deleted.";
        }

        protected void btnClearQuiz_Click(object sender, EventArgs e) { ClearQuiz(); }
        private void ClearQuiz()
        {
            ViewState["EditQuizId"] = null;
            ddlLesson.ClearSelection();
            txtQuizTitle.Text = "";
            btnSaveQuiz.Text = "Add quiz";
        }

        protected void btnSaveQuestion_Click(object sender, EventArgs e)
        {
            Page.Validate("Question");
            if (!Page.IsValid) return;
            int quizId;
            string statement = txtQuestion.Text.Trim();
            string answer = ddlCorrectAnswer.SelectedValue;
            if (!int.TryParse(ddlQuestionQuiz.SelectedValue, out quizId) || statement.Length < 10 ||
                statement.Length > 500 || (answer != "True" && answer != "False"))
            {
                lblQuestionMessage.Text = "Choose a quiz, enter a statement of 10–500 characters, and choose True or False.";
                return;
            }
            int id = ViewState["EditQuestionId"] == null ? 0 : (int)ViewState["EditQuestionId"];
            if (id == 0)
                DBHelper.ExecuteNonQuery(
                    "INSERT INTO Questions (AssessmentID, QuestionText, CorrectAnswer) VALUES (@QuizId, @Text, @Answer)",
                    new SqlParameter("@QuizId", SqlDbType.Int) { Value = quizId },
                    new SqlParameter("@Text", SqlDbType.NVarChar, -1) { Value = statement },
                    new SqlParameter("@Answer", SqlDbType.NVarChar, 500) { Value = answer });
            else
                DBHelper.ExecuteNonQuery(
                    "UPDATE Questions SET AssessmentID = @QuizId, QuestionText = @Text, CorrectAnswer = @Answer WHERE QuestionID = @Id",
                    new SqlParameter("@QuizId", SqlDbType.Int) { Value = quizId },
                    new SqlParameter("@Text", SqlDbType.NVarChar, -1) { Value = statement },
                    new SqlParameter("@Answer", SqlDbType.NVarChar, 500) { Value = answer },
                    new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearQuestion();
            BindQuizzes();
            BindQuestions();
            lblQuestionMessage.Text = "Question saved.";
        }

        protected void gvQuestions_SelectedIndexChanged(object sender, EventArgs e)
        {
            int id = Convert.ToInt32(gvQuestions.SelectedDataKey.Value);
            DataTable question = DBHelper.ExecuteQuery(
                "SELECT AssessmentID, QuestionText, CorrectAnswer FROM Questions WHERE QuestionID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            if (question.Rows.Count == 0) return;
            ViewState["EditQuestionId"] = id;
            ddlQuestionQuiz.SelectedValue = Convert.ToString(question.Rows[0]["AssessmentID"]);
            txtQuestion.Text = Convert.ToString(question.Rows[0]["QuestionText"]);
            ddlCorrectAnswer.SelectedValue = Convert.ToString(question.Rows[0]["CorrectAnswer"]);
            btnSaveQuestion.Text = "Save question";
        }

        protected void gvQuestions_RowDeleting(object sender, GridViewDeleteEventArgs e)
        {
            e.Cancel = true;
            int id = Convert.ToInt32(gvQuestions.DataKeys[e.RowIndex].Value);
            DBHelper.ExecuteNonQuery("DELETE FROM Questions WHERE QuestionID = @Id",
                new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ClearQuestion();
            BindQuizzes();
            BindQuestions();
            lblQuestionMessage.Text = "Question deleted.";
        }

        protected void btnClearQuestion_Click(object sender, EventArgs e) { ClearQuestion(); }
        private void ClearQuestion()
        {
            ViewState["EditQuestionId"] = null;
            ddlQuestionQuiz.ClearSelection();
            txtQuestion.Text = "";
            ddlCorrectAnswer.ClearSelection();
            btnSaveQuestion.Text = "Add question";
        }
    }
}