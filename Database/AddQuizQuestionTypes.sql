-- Safe to rerun. Existing questions remain true/false.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
IF COL_LENGTH('dbo.Questions','QuestionType') IS NULL
    ALTER TABLE dbo.Questions ADD QuestionType VARCHAR(20) NOT NULL CONSTRAINT DF_Questions_Type DEFAULT 'TrueFalse';
IF COL_LENGTH('dbo.Questions','OptionsJson') IS NULL
    ALTER TABLE dbo.Questions ADD OptionsJson NVARCHAR(4000) NULL;
IF COL_LENGTH('dbo.Questions','SortOrder') IS NULL
    ALTER TABLE dbo.Questions ADD SortOrder INT NOT NULL CONSTRAINT DF_Questions_Order DEFAULT 0;
IF COL_LENGTH('dbo.Assessments','IsDeleted') IS NULL
    ALTER TABLE dbo.Assessments ADD IsDeleted BIT NOT NULL CONSTRAINT DF_Assessments_Deleted DEFAULT 0;
IF COL_LENGTH('dbo.Assessments','Version') IS NULL
    ALTER TABLE dbo.Assessments ADD Version INT NOT NULL CONSTRAINT DF_Assessments_Version DEFAULT 1;
GO
IF EXISTS(SELECT ResourceID FROM dbo.Assessments WHERE IsDeleted=0 GROUP BY ResourceID HAVING COUNT(*)>1)
    THROW 50001,'Multiple quizzes exist for a lesson. Resolve duplicates before adding the unique index.',1;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='UX_Assessments_ActiveLesson' AND object_id=OBJECT_ID('dbo.Assessments'))
    CREATE UNIQUE INDEX UX_Assessments_ActiveLesson ON dbo.Assessments(ResourceID) WHERE IsDeleted=0;
