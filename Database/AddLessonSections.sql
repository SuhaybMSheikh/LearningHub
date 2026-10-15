-- Run after CreateDatabase.sql, including on existing databases. Safe to rerun.
IF OBJECT_ID('dbo.LessonSections', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LessonSections (
        SectionID INT IDENTITY PRIMARY KEY,
        ResourceID INT NOT NULL REFERENCES dbo.LearningResources(ResourceID) ON DELETE CASCADE,
        SortOrder INT NOT NULL CHECK (SortOrder > 0),
        Title NVARCHAR(150) NOT NULL,
        Body NVARCHAR(MAX) NOT NULL,
        CONSTRAINT UQ_LessonSections_Order UNIQUE(ResourceID, SortOrder)
    );
END;
IF OBJECT_ID('dbo.LessonMedia', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LessonMedia (
        MediaID INT IDENTITY PRIMARY KEY,
        SectionID INT NOT NULL REFERENCES dbo.LessonSections(SectionID) ON DELETE CASCADE,
        ContentType VARCHAR(30) NOT NULL,
        FileName NVARCHAR(255) NOT NULL,
        FileData VARBINARY(MAX) NOT NULL,
        CONSTRAINT CK_LessonMedia_Type CHECK(ContentType IN ('image/jpeg', 'image/png', 'video/mp4'))
    );
END;
