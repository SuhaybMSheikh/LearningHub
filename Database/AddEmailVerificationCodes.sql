-- Adds registration-only email verification using one-time six-digit codes.
-- Safe to rerun on an existing WAPP_G4 database.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
    THROW 51000, 'dbo.Users must exist before running AddEmailVerificationCodes.sql.', 1;

IF COL_LENGTH(N'dbo.Users', N'IsEmailVerified') IS NULL
    EXEC(N'ALTER TABLE dbo.Users ADD IsEmailVerified bit NULL;');

IF COL_LENGTH(N'dbo.Users', N'EmailVerifiedAtUtc') IS NULL
    EXEC(N'ALTER TABLE dbo.Users ADD EmailVerifiedAtUtc datetime2(0) NULL;');

-- Accounts that existed before this feature remain verified. New registrations
-- explicitly insert 0 and must enter the code sent to their email address.
EXEC(N'UPDATE dbo.Users
    SET IsEmailVerified = COALESCE(IsEmailVerified, 1),
        EmailVerifiedAtUtc = CASE
            WHEN COALESCE(IsEmailVerified, 1) = 1
                THEN COALESCE(EmailVerifiedAtUtc, SYSUTCDATETIME())
            ELSE EmailVerifiedAtUtc
        END;');

IF EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.Users')
      AND name = N'IsEmailVerified'
      AND is_nullable = 1
)
    EXEC(N'ALTER TABLE dbo.Users ALTER COLUMN IsEmailVerified bit NOT NULL;');

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints dc
    JOIN sys.columns c
      ON c.object_id = dc.parent_object_id
     AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Users')
      AND c.name = N'IsEmailVerified'
)
    EXEC(N'ALTER TABLE dbo.Users ADD CONSTRAINT DF_Users_IsEmailVerified DEFAULT (0) FOR IsEmailVerified;');

IF OBJECT_ID(N'dbo.EmailVerificationCodes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.EmailVerificationCodes (
        VerificationCodeID bigint IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_EmailVerificationCodes PRIMARY KEY,
        UserID varchar(10) NOT NULL,
        EmailAddress nvarchar(150) NOT NULL,
        CodeHash binary(32) NOT NULL,
        CodeSalt binary(16) NOT NULL,
        CreatedAtUtc datetime2(0) NOT NULL
            CONSTRAINT DF_EmailVerificationCodes_Created DEFAULT (SYSUTCDATETIME()),
        ExpiresAtUtc datetime2(0) NOT NULL,
        UsedAtUtc datetime2(0) NULL,
        FailedAttempts tinyint NOT NULL
            CONSTRAINT DF_EmailVerificationCodes_FailedAttempts DEFAULT (0),
        CONSTRAINT FK_EmailVerificationCodes_Users FOREIGN KEY (UserID)
            REFERENCES dbo.Users(UserID) ON DELETE CASCADE,
        CONSTRAINT CK_EmailVerificationCodes_Expiry
            CHECK (ExpiresAtUtc > CreatedAtUtc),
        CONSTRAINT CK_EmailVerificationCodes_FailedAttempts
            CHECK (FailedAttempts BETWEEN 0 AND 5)
    );

    CREATE INDEX IX_EmailVerificationCodes_UserCreated
        ON dbo.EmailVerificationCodes(UserID, CreatedAtUtc DESC)
        INCLUDE (EmailAddress, ExpiresAtUtc, UsedAtUtc, FailedAttempts);
END;

-- The previous link tokens cannot be used by the new code-based flow.
IF OBJECT_ID(N'dbo.EmailVerificationTokens', N'U') IS NOT NULL
    DROP TABLE dbo.EmailVerificationTokens;

COMMIT;
GO
