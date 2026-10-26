using System;

namespace LearningHub.Models
{
    public class UserModel
    {
        public string UserID { get; set; }
        public string FullName { get; set; }
        public string Email { get; set; }
        public string PasswordHash { get; set; }
        public string Role { get; set; }          // "Student" or "Admin"; legacy "Member" is treated as Student
        public DateTime DateRegistered { get; set; }
        public bool IsEmailVerified { get; set; }
        public DateTime? EmailVerifiedAtUtc { get; set; }
    }
}
