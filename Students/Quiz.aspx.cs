using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.UI.WebControls;

namespace LearningHub.Students
{
    // True/false quizzes use the existing Assessments, Questions, and Submissions tables.
    public partial class Quiz : System.Web.UI.Page
    {
        protected void Page_Init(object sender, EventArgs e)
        {
            int quizId;
            if (int.TryParse(Request.QueryString["QuizID"], out quizId) && quizId > 0)
            {
                rptQuestions.DataSource = DBHelper.ExecuteQuery(
                    "SELECT QuestionID, QuestionText FROM Questions WHERE AssessmentID = @Id ORDER BY QuestionID",
                    new SqlParameter("@Id", SqlDbType.Int) { Value = quizId });
                rptQuestions.DataBind();
            }
        }

        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session)) Response.Redirect("~/Account/Login.aspx");
            int quizId;
            if (!int.TryParse(Request.QueryString["QuizID"], out quizId) || quizId <= 0)
            {
                ShowQuizList();
                return;
            }
            DataTable quiz = DBHelper.ExecuteQuery(
                @"SELECT a.Title, r.Title AS LessonTitle FROM Assessments a
                  JOIN LearningResources r ON r.ResourceID = a.ResourceID
                  WHERE a.AssessmentID = @Id",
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
            pnlQuiz.Visible = true;
            litQuizTitle.Text = Convert.ToString(quiz.Rows[0]["Title"]);
            litLessonTitle.Text = Convert.ToString(quiz.Rows[0]["LessonTitle"]);
        }

        private void ShowQuizList()
        {
            pnlQuizList.Visible = true;
            gvQuizzes.DataSource = DBHelper.ExecuteQuery(
                @"SELECT a.AssessmentID, a.Title, r.Title AS LessonTitle
                  FROM Assessments a JOIN LearningResources r ON r.ResourceID = a.ResourceID
                  WHERE EXISTS (SELECT 1 FROM Questions q WHERE q.AssessmentID = a.AssessmentID)
                  ORDER BY r.Title");
            gvQuizzes.DataBind();
        }

        protected void btnSubmit_Click(object sender, EventArgs e)
        {
            int quizId;
            if (!int.TryParse(Request.QueryString["QuizID"], out quizId) || quizId <= 0) return;
            DataTable questions = DBHelper.ExecuteQuery(
                "SELECT QuestionID, CorrectAnswer FROM Questions WHERE AssessmentID = @Id ORDER BY QuestionID",
                new SqlParameter("@Id", SqlDbType.Int) { Value = quizId });
            if (questions.Rows.Count == 0 || questions.Rows.Count != rptQuestions.Items.Count)
            {
                lblMessage.Text = "This quiz changed. Reload it and try again.";
                return;
            }
            int correct = 0;
            for (int i = 0; i < questions.Rows.Count; i++)
            {
                RadioButtonList answer = (RadioButtonList)rptQuestions.Items[i].FindControl("rblAnswer");
                if (answer == null || string.IsNullOrEmpty(answer.SelectedValue))
                {
                    lblMessage.Text = "Answer every question before submitting.";
                    return;
                }
                if (string.Equals(answer.SelectedValue, Convert.ToString(questions.Rows[i]["CorrectAnswer"]),
                    StringComparison.OrdinalIgnoreCase)) correct++;
            }
            int score = (int)Math.Round(correct * 100.0 / questions.Rows.Count, MidpointRounding.AwayFromZero);
            int submissionId = Convert.ToInt32(DBHelper.ExecuteScalar(
                @"INSERT INTO Submissions (UserID, AssessmentID, Score)
                  OUTPUT INSERTED.SubmissionID VALUES (@UserId, @QuizId, @Score)",
                new SqlParameter("@UserId", SqlDbType.VarChar, 10) { Value = AuthHelper.GetCurrentUserId(Session) },
                new SqlParameter("@QuizId", SqlDbType.Int) { Value = quizId },
                new SqlParameter("@Score", SqlDbType.Int) { Value = score }));
            Response.Redirect("~/Students/QuizResult.aspx?SubmissionID=" + submissionId);
        }
    }
}