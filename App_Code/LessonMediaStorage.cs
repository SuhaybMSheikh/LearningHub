using System;
using System.IO;
using System.Web;

namespace LearningHub
{
    public static class LessonMediaStorage
    {
        public static string Resolve(string name)
        {
            // Only server-generated names may address files in the private media folder.
            Guid id;
            string extension = Path.GetExtension(name ?? "").ToLowerInvariant();
            if (string.IsNullOrEmpty(name) || Path.GetFileName(name) != name ||
                !Guid.TryParseExact(Path.GetFileNameWithoutExtension(name), "N", out id) ||
                (extension != ".png" && extension != ".jpg" && extension != ".mp4"))
                throw new ArgumentException("Invalid media file name.");
            return Path.Combine(HttpContext.Current.Server.MapPath("~/App_Data/LessonMedia"), name);
        }
        public static void Delete(string name)
        {
            if (string.IsNullOrEmpty(name)) return;
            try { File.Delete(Resolve(name)); }
            catch (Exception ex) { System.Diagnostics.Trace.TraceError("Media cleanup failed: {0}", ex); }
        }
    }
}
