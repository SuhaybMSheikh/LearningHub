using System;

namespace LearningHub.Models
{
    public class SubmissionModel
    {
        public int SubmissionID { get; set; }
        public string UserID { get; set; }
        public int AssessmentID { get; set; }
        public int Score { get; set; }
        public DateTime DateSubmitted { get; set; }
    }
}
