-- Run after AddLessonSections.sql. Keeps existing database media readable.
IF COL_LENGTH('dbo.LessonMedia', 'FilePath') IS NULL
    ALTER TABLE dbo.LessonMedia ADD FilePath NVARCHAR(100) NULL;
ALTER TABLE dbo.LessonMedia ALTER COLUMN FileData VARBINARY(MAX) NULL;
