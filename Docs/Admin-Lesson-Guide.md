# Admin lessons and media

Manage Lessons / Topics provides title search, category filtering, and edit/delete actions. Its Add lesson button sits between the category filter and Filter. The dashboard links to this management page.

## Setup

Run Database/AddLessonSections.sql, then Database/AddLessonMediaFiles.sql and Database/AddLessonBlocks.sql against WAPP_G4 after the base schema. Both are safe to rerun; these migrations have been applied locally. The latter adds a nullable FilePath and makes FileData nullable so existing database uploads remain readable.

## Add or edit a lesson

Enter a title and optionally an introduction. When the introduction is empty, a browse preview is generated from section text (or the lesson title for media-only lessons). Save errors appear beside the Save lesson button and receive keyboard focus. Choose an existing category, or expand Create a new category and enter its name. The category saves with the lesson; a matching name reuses the existing category.

Add 1–30 ordered sections. Each requires a title and text or media. **Images and videos are optional: a text-only section is valid.** Use the toolbox beside each section to insert up to 60 ordered text, JPEG/PNG image or MP4 video blocks. Move up / Move down rearranges blocks within a section; separate section controls reorder whole sections. Remove block deletes a block on the next successful save. Existing sections are migrated in their original text-then-media order. Images are limited to 20 MB each; videos and combined new uploads are limited to 1,000 MB (MiB) per save. Use H.264 video with AAC audio for broad browser support. The browser checks upload sizes before submitting. The server also validates types and sizes. Invalid submissions preserve text, but browsers require file selections to be made again.

## Project folder storage

New uploads are saved with generated file names in **App_Data/LessonMedia** inside the project. SQL Server stores their relative file names and lesson relationships. App_Data prevents direct public file access; authenticated media requests use LessonMedia.ashx. The handler supports byte ranges and uses TransmitFile for disk media, avoiding a full video allocation in application memory. Existing uploads stored in SQL Server continue to work.

The IIS application identity needs write permission on App_Data/LessonMedia. ASP.NET buffers incoming multipart uploads to temporary disk after 256 KB. Allow sufficient space for the temporary upload and saved file; uploading 1,000 MB may require over twice that amount of free disk space. The upload page has a 1,024 MB HTTP ceiling and a two-hour execution timeout. Browser/network/proxy timeouts can still interrupt very large uploads. A configured limit does not guarantee throughput; an actual 1 GB end-to-end transfer has not been verified.

Files from a failed save are cleaned up. Successfully replaced, removed or deleted lesson media files are cleaned up after their database changes succeed. Uploaded files are excluded from Git to avoid committing large assets. Copy or back up **both the database and App_Data/LessonMedia** when moving the project to another computer. Git clone alone does not transfer media. Direct SQL deletion bypasses application file cleanup and can leave orphan files; retain backups and remove such files only after confirming no database references remain.

Other devices can use media through the running web server's reachable address. localhost refers to each device itself. For deployment with multiple application servers, use shared storage or object storage rather than independent local folders.

## Verification

Tests/Test-LessonSections.ps1 checks authorization, multi-section creation, folder file creation, media delivery and ranges, reordering, retention/removal, text-only saves, invalid-save preservation, inline categories and the lesson list. It creates temporary lessons/categories and deletes them afterward; identity gaps can remain. Full ASP.NET compilation and JavaScript syntax are also checked. Physical second-device access and real video codec playback require manual verification.
