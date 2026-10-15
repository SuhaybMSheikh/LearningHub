<%@ WebHandler Language="C#" Class="LearningHub.LessonMediaHandler" %>
using System;
using System.Data;
using System.Data.SqlClient;
using System.Web;
using System.IO;
namespace LearningHub
{
    public class LessonMediaHandler : IHttpHandler
    {
        public bool IsReusable { get { return false; } }
        public void ProcessRequest(HttpContext context)
        {
            context.Response.Cache.SetNoStore();
            if (!context.User.Identity.IsAuthenticated) { context.Response.StatusCode = 401; context.Response.SuppressFormsAuthenticationRedirect = true; return; }
            int id;
            if (!int.TryParse(context.Request.QueryString["id"], out id) || id <= 0) { context.Response.StatusCode = 404; return; }
            var table = DBHelper.ExecuteQuery(@"SELECT ContentType, FileData, FilePath FROM LessonMedia WHERE MediaID=@Id
                AND EXISTS(SELECT 1 FROM Users WHERE UserID=@User AND Role IN ('Admin','Student','Member'))",
                new SqlParameter("@Id", id), new SqlParameter("@User", SqlDbType.VarChar,10) { Value = context.User.Identity.Name });
            if (table.Rows.Count == 0) { context.Response.StatusCode = 404; return; }
            byte[] data = table.Rows[0]["FileData"] == DBNull.Value ? null : (byte[])table.Rows[0]["FileData"];
            string name = Convert.ToString(table.Rows[0]["FilePath"]);
            string path = string.IsNullOrEmpty(name) ? null : LessonMediaStorage.Resolve(name);
            if ((path != null && !File.Exists(path)) || (path == null && data == null)) { context.Response.StatusCode = 404; return; }
            long length = path == null ? data.LongLength : new FileInfo(path).Length;
            context.Response.BufferOutput = false;
            context.Response.ContentType = (string)table.Rows[0]["ContentType"];
            context.Response.Headers["X-Content-Type-Options"] = "nosniff";
            context.Response.Headers["Accept-Ranges"] = "bytes";
            long start = 0, end = length - 1;
            string range = context.Request.Headers["Range"];
            if (!string.IsNullOrEmpty(range))
            {
                string[] parts = range.StartsWith("bytes=") ? range.Substring(6).Split('-') : new string[0];
                long value;
                bool valid = parts.Length == 2;
                if (valid && parts[0].Length == 0)
                { valid = long.TryParse(parts[1], out value) && value > 0; if (valid) start = Math.Max(0, length - value); }
                else if (valid)
                {
                    valid = long.TryParse(parts[0], out start);
                    if (parts[1].Length > 0) { valid = long.TryParse(parts[1], out end) && valid; end = Math.Min(end, length - 1); }
                }
                if (!valid || start < 0 || start > end || start >= length)
                { context.Response.StatusCode = 416; context.Response.Headers["Content-Range"] = "bytes */" + length; return; }
                context.Response.StatusCode = 206;
                context.Response.Headers["Content-Range"] = "bytes " + start + "-" + end + "/" + length;
            }
            context.Response.Headers["Content-Length"] = (end - start + 1).ToString();
            if (context.Request.HttpMethod != "HEAD")
            {
                if (path != null) context.Response.TransmitFile(path, start, end - start + 1);
                else context.Response.OutputStream.Write(data, (int)start, (int)(end - start + 1));
            }
        }
    }
}
