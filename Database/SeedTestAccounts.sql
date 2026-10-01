-- LOCAL DEVELOPMENT ONLY. Run after CreateDatabase.sql, not instead of it.
-- Admin:   admin.test@learninghub.local   / AdminTest!2026
-- Student: student.test@learninghub.local / StudentTest!2026
-- These known test credentials must not be deployed to a public site.
-- Existing accounts are never overwritten. Re-running is safe.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF NOT EXISTS (SELECT 1 FROM dbo.Users WITH (UPDLOCK, HOLDLOCK) WHERE LOWER(Email) = N'admin.test@learninghub.local')
    INSERT INTO dbo.Users (FullName, Email, PasswordHash, Role)
    VALUES (N'Test Administrator', N'admin.test@learninghub.local',
        N'PBKDF2-SHA256$600000$o90mBS03Ht0wIfKuHC34ew==$0GXj+b1J+yc+B74mzE+na6HHIE6jEbVpQaq+HlFcICo=', N'Admin');

IF NOT EXISTS (SELECT 1 FROM dbo.Users WITH (UPDLOCK, HOLDLOCK) WHERE LOWER(Email) = N'student.test@learninghub.local')
    INSERT INTO dbo.Users (FullName, Email, PasswordHash, Role)
    VALUES (N'Test Student', N'student.test@learninghub.local',
        N'PBKDF2-SHA256$600000$vCRZsVKgYpoPDUbR8R4aXw==$iBj/0ibFrXfI7FP2p6wXCRzNpw9ULS78yMq2prBDWp8=', N'Student');

COMMIT;
SELECT UserID, FullName, Email, Role FROM dbo.Users
WHERE Email IN (N'admin.test@learninghub.local', N'student.test@learninghub.local');
GO
