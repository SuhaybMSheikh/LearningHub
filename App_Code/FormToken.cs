using System;
using System.Collections.Generic;
using System.Web.SessionState;

namespace LearningHub
{
    // One-time tokens that stop a form being saved twice (double-click, or Back then Resubmit).
    // Issue() is called when the form is first shown and the token is kept in the page's ViewState.
    // Use() is called just before saving: it works once, then the token is spent.
    // ASP.NET runs requests from the same session one at a time, so two clicks cannot both spend it.
    public static class FormToken
    {
        private const string SessionKey = "FormTokens";

        public static string Issue(HttpSessionState session)
        {
            string token = Guid.NewGuid().ToString("N");
            Tokens(session).Add(token);
            return token;
        }

        public static bool Use(HttpSessionState session, string token)
        {
            return !string.IsNullOrEmpty(token) && Tokens(session).Remove(token);
        }

        private static HashSet<string> Tokens(HttpSessionState session)
        {
            var tokens = session[SessionKey] as HashSet<string>;
            if (tokens == null)
            {
                tokens = new HashSet<string>();
                session[SessionKey] = tokens;
            }
            return tokens;
        }
    }
}
