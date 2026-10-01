-- Existing WAPP_G4 databases only. Back up the database and stop web traffic first.
-- Run through sqlcmd: -b -v ApplyChanges=0 -i Database/MigrateUserIds.sql
-- ApplyChanges=0 validates then rolls back; ApplyChanges=1 commits.
-- Preserves account numbers and all referenced keys, removes UserCode.
USE [WAPP_G4];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET LOCK_TIMEOUT 15000;
DECLARE @ApplyChanges bit = $(ApplyChanges);
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @UserCount int, @NextId bigint;
    SELECT @UserCount = COUNT(*), @NextId = COALESCE(MAX(CONVERT(bigint, UserID)), 0) + 1
    FROM dbo.Users WITH (TABLOCKX, HOLDLOCK);

    IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Users')
        AND name = N'UserID' AND TYPE_NAME(user_type_id) = N'varchar')
    BEGIN
        IF COL_LENGTH(N'dbo.Users', N'UserCode') IS NOT NULL
            ALTER TABLE dbo.Users DROP COLUMN UserCode;
        IF @ApplyChanges = 1 COMMIT;
        ELSE ROLLBACK;
        PRINT 'UserID is already text; no key migration was necessary.';
        RETURN;
    END;
    IF @NextId > 2147483647
        THROW 51000, 'UserID exceeds the supported positive integer range.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserID <= 0)
        THROW 51000, 'Unexpected non-positive UserID; migration stopped.', 1;
    IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Users')
        AND name NOT IN (N'UserID', N'UserCode', N'FullName', N'Email', N'PasswordHash', N'Role', N'DateRegistered'))
        THROW 51000, 'Unexpected Users columns; review the migration before proceeding.', 1;
    IF EXISTS (SELECT 1 FROM sys.triggers WHERE parent_id = OBJECT_ID(N'dbo.Users'))
        OR EXISTS (SELECT 1 FROM sys.database_permissions WHERE major_id = OBJECT_ID(N'dbo.Users'))
        OR EXISTS (SELECT 1 FROM sys.sql_expression_dependencies
            WHERE referenced_id = OBJECT_ID(N'dbo.Users') AND referencing_id <> OBJECT_ID(N'dbo.Users'))
        THROW 51000, 'Additional Users dependencies require review before migration.', 1;
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Users')
        AND index_id > 0 AND is_primary_key = 0 AND is_unique_constraint = 0)
        THROW 51000, 'Additional Users indexes require review before migration.', 1;
    IF OBJECT_ID(N'dbo.Users_PaddedMigration') IS NOT NULL OR OBJECT_ID(N'dbo.UserIdSequence') IS NOT NULL
        THROW 51000, 'Migration object names already exist; no changes applied.', 1;

    -- Capture foreign-key names before replacing the identity-based table.
    SELECT fk.name AS ConstraintName, OBJECT_SCHEMA_NAME(fk.parent_object_id) AS SchemaName,
        OBJECT_NAME(fk.parent_object_id) AS TableName, c.name AS ColumnName
    INTO #UserReferences
    FROM sys.foreign_keys fk
    JOIN sys.foreign_key_columns fkc ON fk.object_id = fkc.constraint_object_id
    JOIN sys.columns c ON c.object_id = fkc.parent_object_id AND c.column_id = fkc.parent_column_id
    WHERE fk.referenced_object_id = OBJECT_ID(N'dbo.Users');
    IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE referenced_object_id = OBJECT_ID(N'dbo.Users')
        AND (delete_referential_action <> 0 OR update_referential_action <> 0 OR is_disabled = 1 OR is_not_trusted = 1))
        THROW 51000, 'Unexpected foreign-key options; migration stopped.', 1;
    IF EXISTS (SELECT 1 FROM #UserReferences WHERE SchemaName <> N'dbo'
        OR NOT ((TableName = N'LearningResources' AND ColumnName = N'CreatedBy')
             OR (TableName IN (N'Enrollments', N'Submissions', N'DiscussionPosts', N'Comments') AND ColumnName = N'UserID')))
        THROW 51000, 'Unexpected user references; migration stopped.', 1;

    DECLARE @Sql nvarchar(max) = N'CREATE SEQUENCE dbo.UserIdSequence AS INT START WITH ' +
        CONVERT(nvarchar(20), @NextId) + N' INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 NO CYCLE NO CACHE;';
    EXEC sys.sp_executesql @Sql;
    CREATE TABLE dbo.Users_PaddedMigration (
        UserID VARCHAR(10) NOT NULL
            CONSTRAINT DF_Users_UserID DEFAULT (FORMAT(NEXT VALUE FOR dbo.UserIdSequence, '000', 'en-US'))
            CONSTRAINT PK_Users_Padded PRIMARY KEY,
        FullName NVARCHAR(100) NOT NULL,
        Email NVARCHAR(150) NOT NULL CONSTRAINT UQ_Users_Padded_Email UNIQUE,
        PasswordHash NVARCHAR(256) NOT NULL,
        Role NVARCHAR(20) NOT NULL CONSTRAINT DF_Users_Padded_Role DEFAULT 'Student',
        DateRegistered DATETIME NOT NULL CONSTRAINT DF_Users_Padded_DateRegistered DEFAULT GETDATE(),
        CONSTRAINT CK_Users_UserID_Format CHECK (
            TRY_CONVERT(INT, UserID) IS NOT NULL AND TRY_CONVERT(INT, UserID) > 0
            AND UserID = FORMAT(TRY_CONVERT(INT, UserID), '000', 'en-US'))
    );
    INSERT INTO dbo.Users_PaddedMigration (UserID, FullName, Email, PasswordHash, Role, DateRegistered)
    SELECT FORMAT(UserID, '000', 'en-US'), FullName, Email, PasswordHash, Role, DateRegistered FROM dbo.Users;
    IF (SELECT COUNT(*) FROM dbo.Users_PaddedMigration) <> @UserCount
        THROW 51000, 'Account row count mismatch; migration stopped.', 1;
    IF EXISTS (
        SELECT FORMAT(UserID, '000', 'en-US'), FullName, Email, PasswordHash, Role, DateRegistered FROM dbo.Users
        EXCEPT
        SELECT UserID, FullName, Email, PasswordHash, Role, DateRegistered FROM dbo.Users_PaddedMigration)
        THROW 51000, 'Account data mismatch; migration stopped.', 1;

    -- Verify generation without leaving accounts or consuming the next live IDs.
    SAVE TRANSACTION IdGenerationCheck;
    DECLARE @Generated TABLE (UserID varchar(10));
    INSERT INTO dbo.Users_PaddedMigration (FullName, Email, PasswordHash, Role)
    OUTPUT inserted.UserID INTO @Generated
    VALUES (N'Migration check', N'migration-check-1-' + CONVERT(nvarchar(36), NEWID()) + N'@example.invalid', N'not-a-login', N'Student'),
           (N'Migration check', N'migration-check-2-' + CONVERT(nvarchar(36), NEWID()) + N'@example.invalid', N'not-a-login', N'Student');
    IF (SELECT MIN(CONVERT(bigint, UserID)) FROM @Generated) <> @NextId
        OR (SELECT MAX(CONVERT(bigint, UserID)) FROM @Generated) <> @NextId + 1
        THROW 51000, 'Automatic ID increment check failed.', 1;
    ROLLBACK TRANSACTION IdGenerationCheck;
    -- The new sequence is still private to this locked migration transaction.
    SET @Sql = N'ALTER SEQUENCE dbo.UserIdSequence RESTART WITH ' + CONVERT(nvarchar(20), @NextId) + N';';
    EXEC sys.sp_executesql @Sql;

    DECLARE @Constraint sysname, @Schema sysname, @Table sysname, @Column sysname;
    DECLARE ReferencesToChange CURSOR LOCAL FAST_FORWARD FOR
        SELECT ConstraintName, SchemaName, TableName, ColumnName FROM #UserReferences;
    OPEN ReferencesToChange;
    FETCH NEXT FROM ReferencesToChange INTO @Constraint, @Schema, @Table, @Column;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Sql = N'ALTER TABLE ' + QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) +
            N' DROP CONSTRAINT ' + QUOTENAME(@Constraint) + N'; ALTER TABLE ' +
            QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) + N' ALTER COLUMN ' +
            QUOTENAME(@Column) + N' VARCHAR(10) NOT NULL; UPDATE ' +
            QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) + N' SET ' + QUOTENAME(@Column) +
            N' = FORMAT(CONVERT(INT, ' + QUOTENAME(@Column) + N'), ''000'', ''en-US'');';
        EXEC sys.sp_executesql @Sql;
        FETCH NEXT FROM ReferencesToChange INTO @Constraint, @Schema, @Table, @Column;
    END;
    CLOSE ReferencesToChange;
    DEALLOCATE ReferencesToChange;
    DROP TABLE dbo.Users;
    EXEC sys.sp_rename N'dbo.Users_PaddedMigration', N'Users';
    DECLARE ReferencesToRestore CURSOR LOCAL FAST_FORWARD FOR
        SELECT ConstraintName, SchemaName, TableName, ColumnName FROM #UserReferences;
    OPEN ReferencesToRestore;
    FETCH NEXT FROM ReferencesToRestore INTO @Constraint, @Schema, @Table, @Column;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Sql = N'ALTER TABLE ' + QUOTENAME(@Schema) + N'.' + QUOTENAME(@Table) +
            N' WITH CHECK ADD CONSTRAINT ' + QUOTENAME(@Constraint) + N' FOREIGN KEY (' +
            QUOTENAME(@Column) + N') REFERENCES dbo.Users(UserID);';
        EXEC sys.sp_executesql @Sql;
        FETCH NEXT FROM ReferencesToRestore INTO @Constraint, @Schema, @Table, @Column;
    END;
    CLOSE ReferencesToRestore;
    DEALLOCATE ReferencesToRestore;
    IF (SELECT COUNT(*) FROM dbo.Users) <> @UserCount
        THROW 51000, 'Final account count mismatch; migration stopped.', 1;
    PRINT 'Account data, incrementing IDs, and foreign keys verified.';
    IF @ApplyChanges = 1
    BEGIN
        COMMIT;
        PRINT 'Migration committed. UserID now stores padded text; UserCode is removed.';
    END
    ELSE
    BEGIN
        ROLLBACK;
        PRINT 'Dry run passed; every schema and data change was rolled back.';
    END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    THROW;
END CATCH;
GO
