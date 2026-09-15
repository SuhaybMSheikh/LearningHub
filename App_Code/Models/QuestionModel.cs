namespace LearningHub.Models
{
    public class QuestionModel
    {
        public int QuestionID { get; set; }
        public int AssessmentID { get; set; }
        public string QuestionText { get; set; }
        public string CorrectAnswer { get; set; }
    }
}
