-- Run after AddLessonMediaFiles.sql. Preserves existing section content and media.
IF OBJECT_ID('dbo.LessonBlocks','U') IS NULL
BEGIN
    CREATE TABLE dbo.LessonBlocks (
        BlockID INT IDENTITY PRIMARY KEY,
        SectionID INT NOT NULL REFERENCES dbo.LessonSections(SectionID) ON DELETE CASCADE,
        SortOrder INT NOT NULL,
        BlockType VARCHAR(10) NOT NULL CHECK (BlockType IN ('text','image','video')),
        Body NVARCHAR(MAX) NULL,
        MediaID INT NULL,
        CONSTRAINT UQ_LessonBlocks_Order UNIQUE(SectionID,SortOrder)
    );
END;
-- Backfill only sections with no blocks; reruns keep authored block order intact.
INSERT INTO dbo.LessonBlocks(SectionID,SortOrder,BlockType,Body,MediaID)
SELECT SectionID,1,'text',Body,NULL FROM dbo.LessonSections s
WHERE NOT EXISTS(SELECT 1 FROM dbo.LessonBlocks b WHERE b.SectionID=s.SectionID)
  AND LEN(Body)>0;
INSERT INTO dbo.LessonBlocks(SectionID,SortOrder,BlockType,Body,MediaID)
SELECT m.SectionID, ROW_NUMBER() OVER(PARTITION BY m.SectionID ORDER BY m.MediaID)
       + CASE WHEN LEN(s.Body)>0 THEN 1 ELSE 0 END,
       CASE WHEN m.ContentType LIKE 'image/%' THEN 'image' ELSE 'video' END,NULL,m.MediaID
FROM dbo.LessonMedia m JOIN dbo.LessonSections s ON s.SectionID=m.SectionID
WHERE NOT EXISTS(SELECT 1 FROM dbo.LessonBlocks b WHERE b.SectionID=m.SectionID AND b.MediaID IS NOT NULL)
  AND NOT EXISTS(SELECT 1 FROM dbo.LessonBlocks b WHERE b.SectionID=m.SectionID AND b.SortOrder>1);
