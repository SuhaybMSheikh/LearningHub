using System;

namespace LearningHub.Models
{
    public class DiscussionPostModel
    {
        public int PostID { get; set; }
        public string UserID { get; set; }
        public int ResourceID { get; set; }
        public string Content { get; set; }
        public DateTime DatePosted { get; set; }
    }
}
