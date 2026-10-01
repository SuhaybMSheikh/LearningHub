-- One-time correction of the deleted test-account gap in the local database.
-- Back up first and stop web traffic. Requires the updated auth cookie name in Web.config.
-- Moves only the existing Basil account 005 -> 004, preserving all related data.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
SET NOCOUNT ON;
SET LOCK_TIMEOUT 15000;
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @CountBefore int;
    SELECT @CountBefore = COUNT(*) FROM dbo.Users WITH (TABLOCKX, HOLDLOCK);
    IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserID = '004')
        THROW 51000, '004 already exists. No changes made; this correction must not be rerun.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserID = '005' AND Email = N'tp080673@mail.apu.edu.my')
        THROW 51000, 'The expected account at 005 was not found. No changes made.', 1;

    SELECT fk.name AS ConstraintName, OBJECT_SCHEMA_NAME(fk.parent_object_id) AS SchemaName,
        OBJECT_NAME(fk.parent_object_id) AS TableName, c.name AS ColumnName
    INTO #UserReferences
    FROM sys.foreign_keys fk
    JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id
    JOIN sys.columns c ON c.object_id = fkc.parent_object_id AND c.column_id = fkc.parent_column_id
    WHERE fk.referenced_object_id = OBJECT_ID(N'dbo.Users');
    IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE referenced_object_id = OBJECT_ID(N'dbo.Users')
        AND (is_disabled = 1 OR is_not_trusted = 1))
        THROW 51000, 'User foreign keys must be enabled and trusted before correction.', 1;
    IF EXISTS (SELECT 1 FROM #UserReferences WHERE SchemaName <> N'dbo'
        OR NOT ((TableName = N'LearningResources' AND ColumnName = N'CreatedBy')
             OR (TableName IN (N'Enrollments', N'Submissions', N'DiscussionPosts', N'Comments') AND ColumnName = N'UserID')))
        THROW 51000, 'Unexpected user references require review.', 1;

    DECLARE @Constraint sysname, @Schema sysname, @Table sysname, @Column sysname, @Sql nvarchar(max);
    DECLARE UserReferences CURSOR LOCAL FAST_FORWARD FOR
        SELECT ConstraintName, SchemaName, TableName, ColumnName FROM #UserReferences;
    OPEN UserReferences;
    FETCH NEXT FROM UserReferences INTO @Constraint, @Schema, @Table, @Column;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Sql = N'ALTER TABLE ' + QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) +
            N' NOCHECK CONSTRAINT ' + QUOTENAME(@Constraint) + N'; UPDATE ' +
            QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) + N' SET ' + QUOTENAME(@Column) +
            N' = ''004'' WHERE ' + QUOTENAME(@Column) + N' = ''005'';';
        EXEC sys.sp_executesql @Sql;
        FETCH NEXT FROM UserReferences INTO @Constraint, @Schema, @Table, @Column;
    END;
    CLOSE UserReferences;
    UPDATE dbo.Users SET UserID = '004'
    WHERE UserID = '005' AND Email = N'tp080673@mail.apu.edu.my';
    IF @@ROWCOUNT <> 1 THROW 51000, 'Expected exactly one account to be corrected.', 1;
    OPEN UserReferences;
    FETCH NEXT FROM UserReferences INTO @Constraint, @Schema, @Table, @Column;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Sql = N'ALTER TABLE ' + QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) +
            N' WITH CHECK CHECK CONSTRAINT ' + QUOTENAME(@Constraint) + N';';
        EXEC sys.sp_executesql @Sql;
        FETCH NEXT FROM UserReferences INTO @Constraint, @Schema, @Table, @Column;
    END;
    CLOSE UserReferences;
    DEALLOCATE UserReferences;
    IF (SELECT COUNT(*) FROM dbo.Users) <> @CountBefore
        THROW 51000, 'Account count changed unexpectedly.', 1;
    DECLARE @NextId bigint = (SELECT MAX(CONVERT(bigint, UserID)) + 1 FROM dbo.Users);
    SET @Sql = N'ALTER SEQUENCE dbo.UserIdSequence RESTART WITH ' + CONVERT(nvarchar(20), @NextId) + N';';
    EXEC sys.sp_executesql @Sql;
    COMMIT;
    SELECT UserID, FullName, Role FROM dbo.Users ORDER BY CONVERT(INT, UserID);
    PRINT 'Account 005 is now 004. References preserved; next ID reset to the highest ID plus one.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    THROW;
END CATCH;
GO
