-- One-time six-digit codes for "Forgot password". Works like EmailVerificationCodes:
-- only a salted PBKDF2 hash of the code is stored; codes expire, are single-use and lock after 5 wrong tries.
-- Safe to rerun on an existing WAPP_G4 database.
USE [WAPP_G4];
GO
IF OBJECT_ID(N'dbo.PasswordResetCodes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PasswordResetCodes (
        ResetCodeID bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_PasswordResetCodes PRIMARY KEY,
        UserID varchar(10) NOT NULL,
        CodeHash binary(32) NOT NULL,
        CodeSalt binary(16) NOT NULL,
        CreatedAtUtc datetime2(0) NOT NULL CONSTRAINT DF_PasswordResetCodes_Created DEFAULT (SYSUTCDATETIME()),
        ExpiresAtUtc datetime2(0) NOT NULL,
        UsedAtUtc datetime2(0) NULL,
        FailedAttempts tinyint NOT NULL CONSTRAINT DF_PasswordResetCodes_FailedAttempts DEFAULT (0),
        CONSTRAINT FK_PasswordResetCodes_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID) ON DELETE CASCADE,
        CONSTRAINT CK_PasswordResetCodes_Expiry CHECK (ExpiresAtUtc > CreatedAtUtc),
        CONSTRAINT CK_PasswordResetCodes_FailedAttempts CHECK (FailedAttempts BETWEEN 0 AND 5)
    );
    CREATE INDEX IX_PasswordResetCodes_UserCreated ON dbo.PasswordResetCodes(UserID, CreatedAtUtc DESC);
END;
GO
