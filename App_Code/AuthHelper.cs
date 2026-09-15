using System;
using System.Security.Cryptography;
using System.Text;
using System.Web.SessionState;

namespace LearningHub
{
    // Owner: Member B (Accounts & Member Profile section).
    // Shared authentication/session logic that every other section reads from
    // to decide what a visitor is allowed to see/do. Other members should NOT
    // build their own separate login systems - just call these helpers.
    public static class AuthHelper
    {
        public static bool IsLoggedIn(HttpSessionState session)
        {
            return session["UserID"] != null;
        }

        public static int GetCurrentUserId(HttpSessionState session)
        {
            return session["UserID"] != null ? Convert.ToInt32(session["UserID"]) : 0;
        }

        public static string GetCurrentUserRole(HttpSessionState session)
        {
            return session["Role"] as string ?? "Guest"; // "Guest" | "Member" | "Admin"
        }

        public static string GetCurrentUserName(HttpSessionState session)
        {
            return session["FullName"] as string ?? string.Empty;
        }

        // TODO: Member B - consider swapping this for a stronger algorithm (e.g. PBKDF2/BCrypt)
        // plus a per-user salt. SHA-256 with no salt is only a starting point.
        public static string HashPassword(string plainPassword)
        {
            using (var sha256 = SHA256.Create())
            {
                var bytes = sha256.ComputeHash(Encoding.UTF8.GetBytes(plainPassword));
                var sb = new StringBuilder();
                foreach (var b in bytes) sb.Append(b.ToString("x2"));
                return sb.ToString();
            }
        }

        // Call this after verifying the user's credentials against the Users table.
        public static void LogIn(HttpSessionState session, int userId, string fullName, string role)
        {
            session["UserID"] = userId;
            session["FullName"] = fullName;
            session["Role"] = role;
        }

        public static void LogOut(HttpSessionState session)
        {
            session.Clear();
            session.Abandon();
        }
    }
}
