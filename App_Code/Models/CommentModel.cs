using System;

namespace LearningHub.Models
{
    public class CommentModel
    {
        public int CommentID { get; set; }
        public int PostID { get; set; }
        public string UserID { get; set; }
        public string Content { get; set; }
        public DateTime DatePosted { get; set; }
    }
}
