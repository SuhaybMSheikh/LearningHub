using System;

namespace LearningHub.Models
{
    public class ResourceModel
    {
        public int ResourceID { get; set; }
        public string Title { get; set; }
        public string Description { get; set; }
        public int CategoryID { get; set; }
        public string CreatedBy { get; set; }
        public DateTime DateCreated { get; set; }
    }
}
