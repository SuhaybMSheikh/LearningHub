using System;

namespace LearningHub.Models
{
    public class EnrollmentModel
    {
        public int EnrollmentID { get; set; }
        public string UserID { get; set; }
        public int ResourceID { get; set; }
        public DateTime DateEnrolled { get; set; }
        public string ProgressStatus { get; set; }
    }
}
