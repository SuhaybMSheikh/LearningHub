using System;

namespace LearningHub.Models
{
    public class UserModel
    {
        public int UserID { get; set; }
        public string FullName { get; set; }
        public string Email { get; set; }
        public string PasswordHash { get; set; }
        public string Role { get; set; }          // "Member" or "Admin"
        public DateTime DateRegistered { get; set; }
    }
}
