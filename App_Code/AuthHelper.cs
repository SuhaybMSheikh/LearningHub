using System;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Net.Mail;
using System.Web;
using System.Web.Security;
using System.Web.SessionState;

namespace LearningHub
{
    public static class AuthHelper
    {
        private const int PasswordIterations = 600000;
        public static bool IsLoggedIn(HttpSessionState session)
        {
            return HttpContext.Current.User.Identity.IsAuthenticated && session["UserID"] != null;
        }
        public static string GetCurrentUserId(HttpSessionState session)
        {
            return session["UserID"] as string ?? string.Empty;
        }
        public static bool TryNormalizeUserId(string value, out string userId)
        {
            int number;
            userId = null;
            if (!int.TryParse(value, System.Globalization.NumberStyles.None,
                System.Globalization.CultureInfo.InvariantCulture, out number) || number <= 0) return false;
            // Also accepts previously issued numeric auth cookies during migration.
            userId = number.ToString("D3", System.Globalization.CultureInfo.InvariantCulture);
            return true;
        }
        public static string GetCurrentUserRole(HttpSessionState session)
        {
            string role = session["Role"] as string;
            return role == "Member" ? "Student" : role ?? "Guest";
        }
        public static string GetCurrentUserName(HttpSessionState session)
        {
            return session["FullName"] as string ?? string.Empty;
        }
        public static bool IsSupportedRole(string role)
        {
            return role == "Student" || role == "Member" || role == "Admin";
        }
        public static string DashboardUrl(HttpSessionState session)
        {
            return GetCurrentUserRole(session) == "Admin" ? "~/Admin/Dashboard.aspx" : "~/Students/Dashboard.aspx";
        }
        public static bool IsValidEmail(string email)
        {
            if (string.IsNullOrWhiteSpace(email) || email.Length > 150 || email != email.Trim() ||
                !Regex.IsMatch(email, @"^[^\s@]+@[^\s@]+\.[^\s@]+$"))
                return false;
            for (int i = 0; i < email.Length; i++)
                if (char.IsControl(email[i])) return false;
            try
            {
                var parsed = new MailAddress(email);
                return parsed.Address.Equals(email, StringComparison.OrdinalIgnoreCase);
            }
            catch (FormatException)
            {
                return false;
            }
        }
        public static bool IsValidFullName(string fullName)
        {
            if (string.IsNullOrWhiteSpace(fullName) || fullName.Length < 2 || fullName.Length > 100 ||
                fullName != fullName.Trim())
                return false;
            bool containsLetter = false;
            for (int i = 0; i < fullName.Length; i++)
            {
                if (char.IsControl(fullName[i])) return false;
                if (char.IsLetter(fullName[i])) containsLetter = true;
            }
            return containsLetter;
        }
        public static bool IsStrongPassword(string password)
        {
            if (password == null || password.Length < 10 || password.Length > 128) return false;
            for (int i = 0; i < password.Length; i++)
                if (char.IsControl(password[i])) return false;
            return Regex.IsMatch(password, "[A-Z]") && Regex.IsMatch(password, "[a-z]") &&
                Regex.IsMatch(password, "[0-9]") && Regex.IsMatch(password, @"[^a-zA-Z0-9\s]");
        }
        public static string HashPassword(string plainPassword)
        {
            byte[] salt = new byte[16];
            using (var random = RandomNumberGenerator.Create()) random.GetBytes(salt);
            using (var derive = new Rfc2898DeriveBytes(plainPassword, salt, PasswordIterations, HashAlgorithmName.SHA256))
            {
                return "PBKDF2-SHA256$" + PasswordIterations + "$" + Convert.ToBase64String(salt) + "$" +
                    Convert.ToBase64String(derive.GetBytes(32));
            }
        }
        public static bool VerifyPassword(string password, string storedHash)
        {
            if (string.IsNullOrEmpty(storedHash) || password == null || password.Length > 128) return false;
            // Upgrade existing SHA-256 passwords after a successful login.
            if (Regex.IsMatch(storedHash, "^[a-fA-F0-9]{64}$"))
            {
                using (var sha = SHA256.Create())
                {
                    string legacy = BitConverter.ToString(sha.ComputeHash(Encoding.UTF8.GetBytes(password))).Replace("-", "").ToLowerInvariant();
                    return FixedTimeEquals(Encoding.ASCII.GetBytes(legacy), Encoding.ASCII.GetBytes(storedHash.ToLowerInvariant()));
                }
            }
            string[] parts = storedHash.Split('$');
            int iterations;
            if (parts.Length != 4 || parts[0] != "PBKDF2-SHA256" || !int.TryParse(parts[1], out iterations) ||
                iterations < 100000 || iterations > 1000000) return false;
            try
            {
                byte[] salt = Convert.FromBase64String(parts[2]);
                byte[] expected = Convert.FromBase64String(parts[3]);
                if (salt.Length != 16 || expected.Length != 32) return false;
                using (var derive = new Rfc2898DeriveBytes(password, salt, iterations, HashAlgorithmName.SHA256))
                    return FixedTimeEquals(derive.GetBytes(32), expected);
            }
            catch (FormatException) { return false; }
        }
        private static bool FixedTimeEquals(byte[] left, byte[] right)
        {
            if (left.Length != right.Length) return false;
            int difference = 0;
            for (int i = 0; i < left.Length; i++) difference |= left[i] ^ right[i];
            return difference == 0;
        }
        public static void LogIn(HttpSessionState session, string userId, string fullName, string role)
        {
            session.Clear();
            session["UserID"] = userId;
            session["FullName"] = fullName;
            session["Role"] = role == "Member" ? "Student" : role;
            // Start a brand-new session after login, so a session ID that existed before login
            // (for example one planted by an attacker) cannot be reused afterwards.
            // The values above still work for the rest of this request (e.g. choosing the dashboard);
            // on the next request Global.asax fills the new session from the signed login cookie.
            session.Abandon();
            HttpContext.Current.Response.Cookies.Add(
                new HttpCookie("ASP.NET_SessionId", "") { Expires = DateTime.UtcNow.AddDays(-1), HttpOnly = true });
            FormsAuthentication.SetAuthCookie(userId, false);
        }
        public static void LogOut(HttpSessionState session)
        {
            FormsAuthentication.SignOut();
            session.Clear();
            session.Abandon();
        }
    }
}
