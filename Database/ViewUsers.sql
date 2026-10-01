-- UserID itself stores the padded ID. Sort numerically, including IDs above 999.
-- Password hashes are not needed in the user directory.
USE [WAPP_G4];
GO
SELECT UserID, FullName, Email, Role, DateRegistered
FROM dbo.Users
ORDER BY CONVERT(INT, UserID);
GO
