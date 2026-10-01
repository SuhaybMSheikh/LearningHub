-- For existing local WAPP_G4 databases. Safe to rerun.
-- Repairs only the original admin's literal 'changeme' placeholder.
-- Local test login: admin@learninghub.local / AdminTest!2026
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

UPDATE dbo.Users
SET PasswordHash = N'PBKDF2-SHA256$600000$8snOXdedHl/lH7bJEsICow==$8TyzeRtJDr3ynFBRNVXlHMugrECb53qiNy7PSlaZJmk='
WHERE TRY_CONVERT(INT, UserID) = 1
  AND Email = N'admin@learninghub.local'
  AND Role = N'Admin'
  AND PasswordHash = N'changeme';

COMMIT;
GO
