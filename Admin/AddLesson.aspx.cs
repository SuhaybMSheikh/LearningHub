using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Web;
using System.Web.Script.Serialization;

namespace LearningHub.Admin
{
    public partial class AddLesson : System.Web.UI.Page
    {
        private int LessonId { get { int id; return int.TryParse(Request.QueryString["id"], out id) && id > 0 ? id : 0; } }
        private class Media { public string Type; public string Name; public byte[] Data; public string Path; public HttpPostedFile Upload; }
        private class Block { public string Type; public string Text; public int MediaID; public Media File; }
        private class Section
        {
            public int SectionID; public string Title; public string Body;
            public int ImageID; public int VideoID;
            public List<Block> Blocks = new List<Block>();
            public List<Media> Files = new List<Media>();
        }
        private List<Section> sections = new List<Section>();
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!AuthHelper.IsLoggedIn(Session) || AuthHelper.GetCurrentUserRole(Session) != "Admin")
            { Response.Redirect("~/Account/Login.aspx"); return; }
            Page.Form.Enctype = "multipart/form-data";
            litHeading.Text = LessonId == 0 ? "Add lesson" : "Edit lesson sections";
            if (!IsPostBack)
            {
                ddlCategory.DataSource = DBHelper.ExecuteQuery("SELECT CategoryID, CategoryName FROM Categories ORDER BY CategoryName");
                ddlCategory.DataTextField = "CategoryName"; ddlCategory.DataValueField = "CategoryID"; ddlCategory.DataBind();
                ddlCategory.Items.Insert(0, new System.Web.UI.WebControls.ListItem("Choose a category", ""));
                if (LessonId > 0)
                {
                    DataTable lesson = DBHelper.ExecuteQuery("SELECT Title, Description, CategoryID FROM LearningResources WHERE ResourceID=@Id", new SqlParameter("@Id", LessonId));
                    if (lesson.Rows.Count == 0) { btnSave.Enabled = false; lblMessage.Text = "Lesson not found."; return; }
                    txtTitle.Text = Convert.ToString(lesson.Rows[0]["Title"]);
                    txtSummary.Text = Convert.ToString(lesson.Rows[0]["Description"]);
                    ddlCategory.SelectedValue = Convert.ToString(lesson.Rows[0]["CategoryID"]);
                    foreach (DataRow row in DBHelper.ExecuteQuery(@"IF OBJECT_ID('dbo.LessonSections','U') IS NOT NULL
                        SELECT s.*, (SELECT TOP 1 MediaID FROM LessonMedia WHERE SectionID=s.SectionID AND ContentType LIKE 'image/%') ImageID,
                        (SELECT TOP 1 MediaID FROM LessonMedia WHERE SectionID=s.SectionID AND ContentType='video/mp4') VideoID
                        FROM LessonSections s WHERE ResourceID=@Id ORDER BY SortOrder", new SqlParameter("@Id", LessonId)).Rows)
                        sections.Add(new Section { SectionID = (int)row["SectionID"], Title = (string)row["Title"], Body = (string)row["Body"],
                            ImageID = row["ImageID"] == DBNull.Value ? 0 : (int)row["ImageID"], VideoID = row["VideoID"] == DBNull.Value ? 0 : (int)row["VideoID"] });
                    foreach (Section section in sections)
                        foreach (DataRow block in DBHelper.ExecuteQuery("SELECT BlockType,Body,MediaID FROM LessonBlocks WHERE SectionID=@Id ORDER BY SortOrder", new SqlParameter("@Id", section.SectionID)).Rows)
                            section.Blocks.Add(new Block { Type = (string)block["BlockType"], Text = Convert.ToString(block["Body"]), MediaID = block["MediaID"] == DBNull.Value ? 0 : (int)block["MediaID"] });
                }
            }
        }
        protected override void OnPreRender(EventArgs e)
        {
            // Escaping '<' prevents text from closing the JSON script element.
            litSections.Text = new JavaScriptSerializer().Serialize(sections.Select(s => new { s.SectionID, s.Title, s.Body, s.ImageID, s.VideoID, Blocks = s.Blocks.Select(b => new { b.Type, b.Text, b.MediaID }) })).Replace("<", "\\u003c");
            if (!string.IsNullOrEmpty(lblMessage.Text))
                ClientScript.RegisterStartupScript(GetType(), "lessonSaveError", "document.getElementById('" + lblMessage.ClientID + "').focus();", true);
            base.OnPreRender(e);
        }
        protected void btnSave_Click(object sender, EventArgs e)
        {
            var createdFiles = new List<string>();
            bool committed = false;
            try
            {
                // RemoveEmptyEntries: an empty list now means "no sections" instead of one blank section.
                string[] keys = (Request.Form["sectionOrder"] ?? "").Split(new[] { ',' }, StringSplitOptions.RemoveEmptyEntries);
                if (keys.Length == 0) throw new ArgumentException("Add at least one section.");
                if (keys.Length > 30 || keys.Distinct().Count() != keys.Length) throw new ArgumentException("Use 1-30 sections.");
                int total = 0;
                // Capture all text first so an upload error never discards later sections.
                foreach (string key in keys)
                {
                    int number, oldId;
                    if (!int.TryParse(key, out number) || number < 0) throw new ArgumentException("Invalid section order.");
                    int.TryParse(Request.Form["sectionId_" + key], out oldId);
                    var section = new Section { SectionID = oldId, Title = (Request.Form["sectionTitle_" + key] ?? "").Trim(), Body = (Request.Form["sectionBody_" + key] ?? "").Trim() };
                    sections.Add(section);
                }
                for (int index = 0; index < keys.Length; index++)
                {
                    string key = keys[index];
                    Section section = sections[index];
                    int oldId = section.SectionID;
                    string blockOrder = Request.Form["blockOrder_" + key];
                    if (blockOrder != null)
                    {
                        string[] blockKeys = blockOrder.Split(new[] { ',' }, StringSplitOptions.RemoveEmptyEntries);
                        if (blockKeys.Length > 60 || blockKeys.Distinct().Count() != blockKeys.Length) throw new ArgumentException("Use up to 60 content blocks per section.");
                        foreach (string blockKey in blockKeys)
                        {
                            int blockNumber;
                            if (!int.TryParse(blockKey, out blockNumber) || blockNumber < 0) throw new ArgumentException("Invalid block order.");
                            string suffix = key + "_" + blockKey;
                            var block = new Block { Type = Request.Form["blockType_" + suffix], Text = (Request.Form["blockText_" + suffix] ?? "").Trim() };
                            section.Blocks.Add(block);
                            if (block.Type == "text")
                            {
                                if (block.Text.Length == 0 || block.Text.Length > 20000) throw new ArgumentException("Text blocks need 1-20,000 characters.");
                                continue;
                            }
                            if (block.Type != "image" && block.Type != "video") throw new ArgumentException("Invalid content block type.");
                            HttpPostedFile upload = Request.Files["blockFile_" + suffix];
                            if (upload != null && upload.ContentLength > 0)
                            {
                                AddUpload(section, upload, block.Type == "image", ref total);
                                block.File = section.Files.Last();
                            }
                            else
                            {
                                int mediaId; int.TryParse(Request.Form["blockMedia_" + suffix], out mediaId);
                                DataTable owned = DBHelper.ExecuteQuery(@"SELECT m.* FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID
                                    WHERE m.MediaID=@Media AND s.ResourceID=@Lesson AND s.SectionID=@Section", new SqlParameter("@Media", mediaId), new SqlParameter("@Lesson", LessonId), new SqlParameter("@Section", oldId));
                                if (owned.Rows.Count == 0) throw new ArgumentException("Choose a file for each image/video block, or remove the unused block.");
                                DataRow media = owned.Rows[0];
                                if (((string)media["ContentType"]).StartsWith("image/") != (block.Type == "image")) throw new ArgumentException("Media type does not match its block.");
                                block.MediaID = mediaId;
                                block.File = new Media { Type = (string)media["ContentType"], Name = (string)media["FileName"], Path = Convert.ToString(media["FilePath"]), Data = media["FileData"] == DBNull.Value ? null : (byte[])media["FileData"] };
                                section.Files.Add(block.File);
                            }
                        }
                        section.Body = string.Join("\n", section.Blocks.Where(b => b.Type == "text").Select(b => b.Text));
                        continue;
                    }
                    // Only retain media belonging to this lesson, never trust posted section IDs.
                    if (oldId > 0 && LessonId > 0)
                        foreach (DataRow media in DBHelper.ExecuteQuery(@"SELECT m.* FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID
                            WHERE s.SectionID=@Section AND s.ResourceID=@Lesson", new SqlParameter("@Section", oldId), new SqlParameter("@Lesson", LessonId)).Rows)
                        {
                            bool image = ((string)media["ContentType"]).StartsWith("image/");
                            if (image) section.ImageID = (int)media["MediaID"]; else section.VideoID = (int)media["MediaID"];
                            string kind = image ? "Image" : "Video";
                            HttpPostedFile replacement = Request.Files["section" + kind + "_" + key];
                            if (Request.Form["remove" + kind + "_" + key] != "yes" && (replacement == null || replacement.ContentLength == 0))
                                section.Files.Add(new Media { Type = (string)media["ContentType"], Name = (string)media["FileName"], Data = media["FileData"] == DBNull.Value ? null : (byte[])media["FileData"], Path = Convert.ToString(media["FilePath"]) });
                        }
                    AddUpload(section, Request.Files["sectionImage_" + key], true, ref total);
                    AddUpload(section, Request.Files["sectionVideo_" + key], false, ref total);
                }
                int category;
                string newCategory = txtNewCategory.Text.Trim();
                string summary = txtSummary.Text.Trim();
                if (txtTitle.Text.Trim().Length < 3 || txtTitle.Text.Trim().Length > 150)
                    throw new ArgumentException("Lesson title must contain 3-150 characters.");
                if (summary.Length > 4000)
                    throw new ArgumentException("Introduction must not exceed 4,000 characters.");
                if (!int.TryParse(ddlCategory.SelectedValue, out category) && newCategory.Length == 0)
                    throw new ArgumentException("Choose a category or enter a new category name.");
                if (summary.Length == 0)
                {
                    summary = string.Join("\n", sections.Select(s => s.Body).Where(body => !string.IsNullOrWhiteSpace(body)));
                    if (summary.Length > 4000) summary = summary.Substring(0, 4000);
                    if (summary.Length == 0) summary = txtTitle.Text.Trim();
                }
                if (newCategory.Length > 0 && (newCategory.Length < 2 || newCategory.Length > 100))
                    throw new ArgumentException("Use 2–100 characters for the new category name.");
                foreach (Section section in sections)
                    if (section.Title.Length < 2 || section.Title.Length > 150 || section.Body.Length > 1200000 || (section.Body.Length == 0 && section.Files.Count == 0))
                        throw new ArgumentException("Each section needs a title (2-150 characters) and text or media. Text is limited to 20,000 characters.");
                using (SqlConnection connection = DBHelper.GetConnection())
                {
                    connection.Open();
                    using (SqlTransaction transaction = connection.BeginTransaction())
                    {
                        // Save category and lesson together; reuse an existing name to avoid duplicates.
                        if (newCategory.Length > 0)
                        {
                            using (var command = new SqlCommand(@"SELECT TOP 1 CategoryID FROM Categories WITH (UPDLOCK,HOLDLOCK)
                                WHERE LOWER(CategoryName)=LOWER(@Name) ORDER BY CategoryID", connection, transaction))
                            {
                                command.Parameters.Add("@Name", SqlDbType.NVarChar,100).Value = newCategory;
                                object existing = command.ExecuteScalar();
                                if (existing != null) category = (int)existing;
                                else
                                {
                                    command.CommandText = "INSERT INTO Categories(CategoryName) OUTPUT INSERTED.CategoryID VALUES(@Name)";
                                    category = (int)command.ExecuteScalar();
                                }
                            }
                        }
                        var previousFiles = DBHelper.ExecuteQuery("SELECT m.FilePath FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE s.ResourceID=@Id AND m.FilePath IS NOT NULL", new SqlParameter("@Id", LessonId));
                        int id;
                        using (var command = new SqlCommand(LessonId == 0
                            ? "INSERT INTO LearningResources (Title,Description,CategoryID,CreatedBy) OUTPUT INSERTED.ResourceID VALUES (@Title,@Summary,@Category,@User)"
                            : "UPDATE LearningResources SET Title=@Title,Description=@Summary,CategoryID=@Category OUTPUT INSERTED.ResourceID WHERE ResourceID=@Id", connection, transaction))
                        {
                            command.Parameters.AddWithValue("@Title", txtTitle.Text.Trim()); command.Parameters.AddWithValue("@Summary", summary);
                            command.Parameters.AddWithValue("@Category", category); command.Parameters.AddWithValue("@User", AuthHelper.GetCurrentUserId(Session)); command.Parameters.AddWithValue("@Id", LessonId);
                            object saved = command.ExecuteScalar(); if (saved == null) throw new ArgumentException("Lesson no longer exists."); id = (int)saved;
                        }
                        using (var command = new SqlCommand("DELETE FROM LessonSections WHERE ResourceID=@Id", connection, transaction))
                        { command.Parameters.AddWithValue("@Id", id); command.ExecuteNonQuery(); }
                        for (int index = 0; index < sections.Count; index++)
                        {
                            Section section = sections[index]; int sectionId;
                            using (var command = new SqlCommand("INSERT INTO LessonSections(ResourceID,SortOrder,Title,Body) OUTPUT INSERTED.SectionID VALUES(@Id,@Order,@Title,@Body)", connection, transaction))
                            {
                                command.Parameters.AddWithValue("@Id", id); command.Parameters.AddWithValue("@Order", index + 1);
                                command.Parameters.AddWithValue("@Title", section.Title); command.Parameters.AddWithValue("@Body", section.Body); sectionId = (int)command.ExecuteScalar();
                            }
                            foreach (Media media in section.Files)
                            {
                                if (media.Upload != null)
                                {
                                    media.Path = Guid.NewGuid().ToString("N") + (media.Type == "image/png" ? ".png" : media.Type == "image/jpeg" ? ".jpg" : ".mp4");
                                    string physicalPath = LessonMediaStorage.Resolve(media.Path);
                                    Directory.CreateDirectory(System.IO.Path.GetDirectoryName(physicalPath));
                                    createdFiles.Add(media.Path);
                                    media.Upload.SaveAs(physicalPath);
                                }
                                using (var command = new SqlCommand("INSERT INTO LessonMedia(SectionID,ContentType,FileName,FileData,FilePath) OUTPUT INSERTED.MediaID VALUES(@Id,@Type,@Name,@Data,@Path)", connection, transaction))
                                {
                                    command.Parameters.AddWithValue("@Id", sectionId); command.Parameters.AddWithValue("@Type", media.Type);
                                    command.Parameters.AddWithValue("@Name", media.Name); command.Parameters.Add("@Data", SqlDbType.VarBinary, -1).Value = (object)media.Data ?? DBNull.Value;
                                    command.Parameters.Add("@Path", SqlDbType.NVarChar,100).Value = string.IsNullOrEmpty(media.Path) ? (object)DBNull.Value : media.Path; int newMediaId = (int)command.ExecuteScalar();
                                    foreach (Block block in section.Blocks.Where(b => b.File == media)) block.MediaID = newMediaId;
                                }
                            }
                            if (section.Blocks.Count == 0)
                            {
                                if (section.Body.Length > 0) section.Blocks.Add(new Block { Type = "text", Text = section.Body });
                                // Legacy requests still get ordered blocks after their media is saved.
                                foreach (Media media in section.Files)
                                    using (var lookup = new SqlCommand("SELECT TOP 1 MediaID FROM LessonMedia WHERE SectionID=@Id AND FileName=@Name ORDER BY MediaID", connection, transaction))
                                    {
                                        lookup.Parameters.AddWithValue("@Id", sectionId); lookup.Parameters.AddWithValue("@Name", media.Name);
                                        section.Blocks.Add(new Block { Type = media.Type.StartsWith("image/") ? "image" : "video", MediaID = (int)lookup.ExecuteScalar() });
                                    }
                            }
                            for (int order = 0; order < section.Blocks.Count; order++)
                                using (var command = new SqlCommand("INSERT INTO LessonBlocks(SectionID,SortOrder,BlockType,Body,MediaID) VALUES(@Section,@Order,@Type,@Body,@Media)", connection, transaction))
                                {
                                    Block block = section.Blocks[order];
                                    command.Parameters.AddWithValue("@Section", sectionId); command.Parameters.AddWithValue("@Order", order+1);
                                    command.Parameters.AddWithValue("@Type", block.Type); command.Parameters.Add("@Body",SqlDbType.NVarChar,-1).Value = (object)block.Text ?? DBNull.Value;
                                    command.Parameters.Add("@Media",SqlDbType.Int).Value = block.Type == "text" ? (object)DBNull.Value : block.MediaID;
                                    command.ExecuteNonQuery();
                                }
                        }
                        transaction.Commit();
                        committed = true;
                        var retained = new HashSet<string>(sections.SelectMany(s => s.Files).Select(m => m.Path));
                        foreach (DataRow old in previousFiles.Rows)
                            if (!retained.Contains(Convert.ToString(old["FilePath"]))) LessonMediaStorage.Delete(Convert.ToString(old["FilePath"]));
                    }
                }
                Response.Redirect("~/Admin/ManageResources.aspx?saved=1", false); Context.ApplicationInstance.CompleteRequest();
            }
            catch (ArgumentException ex) { lblMessage.Text = HttpUtility.HtmlEncode(ex.Message) + " Re-select new uploads before saving again."; }
            catch (SqlException ex) { System.Diagnostics.Trace.TraceError("Lesson save: {0}", ex); lblMessage.Text = "Could not save. Check the database connection and run Database/AddLessonSections.sql , Database/AddLessonMediaFiles.sql and Database/AddLessonBlocks.sql. Re-select new uploads before retrying."; }
            catch (IOException ex) { System.Diagnostics.Trace.TraceError("Media save: {0}", ex); lblMessage.Text = "Could not write media files. Check free disk space and folder permissions, then re-select uploads."; }
            catch (UnauthorizedAccessException ex) { System.Diagnostics.Trace.TraceError("Media permission: {0}", ex); lblMessage.Text = "The web server needs write permission to App_Data/LessonMedia. Re-select uploads after permissions are fixed."; }
            finally { if (!committed) foreach (string file in createdFiles) LessonMediaStorage.Delete(file); }
        }
        private void AddUpload(Section section, HttpPostedFile file, bool image, ref int total)
        {
            if (file == null || file.ContentLength == 0) return;
            total += file.ContentLength;
            if (file.ContentLength > (image ? 20 : 1000) * 1024 * 1024 || total > 1000 * 1024 * 1024) throw new ArgumentException("Upload size limit exceeded.");
            byte[] data;
            data = new byte[Math.Min(file.ContentLength, 16)];
            file.InputStream.Position = 0;
            int read = 0;
            while (read < data.Length) { int count = file.InputStream.Read(data, read, data.Length - read); if (count == 0) break; read += count; }
            file.InputStream.Position = 0;
            string extension = Path.GetExtension(file.FileName).ToLowerInvariant(); string type = null;
            if (image && (extension == ".jpg" || extension == ".jpeg") && data.Length > 3 && data[0] == 255 && data[1] == 216 && data[2] == 255) type = "image/jpeg";
            if (image && extension == ".png" && data.Length > 8 && data.Take(8).SequenceEqual(new byte[] {137,80,78,71,13,10,26,10})) type = "image/png";
            if (!image && extension == ".mp4" && data.Length > 12 && System.Text.Encoding.ASCII.GetString(data,4,4) == "ftyp") type = "video/mp4";
            if (type == null) throw new ArgumentException("Use a valid JPEG/PNG image or MP4 video.");
            if (image)
            {
                try { using (var decoded = System.Drawing.Image.FromStream(file.InputStream, false, true))
                    { if ((long)decoded.Width * decoded.Height > 40000000) throw new ArgumentException("Image dimensions are too large."); } }
                catch (ArgumentException) { throw new ArgumentException("Image could not be decoded or is too large."); }
            }
            file.InputStream.Position = 0;
            string name = Path.GetFileName(file.FileName);
            section.Files.Add(new Media { Type = type, Name = name.Length > 255 ? name.Substring(0,255) : name, Upload = file });
        }
    }
}
