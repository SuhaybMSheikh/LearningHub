using System;
using System.Web;
using System.Web.Caching;

namespace LearningHub
{
    // Per-IP/email backoff for this single-server application.
    public static class LoginThrottle
    {
        private static readonly object Gate = new object();
        private class Attempts { public int Count; }
        private static string Key(string email)
        {
            return "login-attempts:" + HttpContext.Current.Request.UserHostAddress + ":" + email;
        }
        public static bool IsBlocked(string email)
        {
            lock (Gate)
            {
                var attempts = HttpRuntime.Cache[Key(email)] as Attempts;
                return attempts != null && attempts.Count >= 5;
            }
        }
        public static void RecordFailure(string email)
        {
            lock (Gate)
            {
                var attempts = HttpRuntime.Cache[Key(email)] as Attempts;
                if (attempts == null)
                {
                    attempts = new Attempts();
                    HttpRuntime.Cache.Insert(Key(email), attempts, null, DateTime.UtcNow.AddMinutes(5), Cache.NoSlidingExpiration);
                }
                attempts.Count++;
            }
        }
        public static void Clear(string email) { lock (Gate) { HttpRuntime.Cache.Remove(Key(email)); } }
    }
}
