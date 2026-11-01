using System;
using System.Data;
using System.Data.SqlClient;
using System.Security.Cryptography;

namespace LearningHub
{
    public enum PasswordResetOutcome
    {
        Success,
        InvalidCode,
        Expired,
        TooManyAttempts
    }

    // "Forgot password": emails a one-time six-digit code, then lets the owner of the email set a new password.
    // Same rules as email verification: only a salted hash of the code is stored, it expires after
    // EmailVerification:CodeLifetimeMinutes, works once, and locks after 5 wrong tries.
    public static class PasswordResetService
    {
        private const int MaxFailedAttempts = 5;

        // Sends a code if the email belongs to an account. It deliberately does nothing visible when the
        // email is unknown or a code was sent very recently, so the page cannot be used to discover
        // which emails are registered.
        public static void RequestReset(string email)
        {
            DataTable users = DBHelper.ExecuteQuery(
                "SELECT UserID, Email, FullName FROM dbo.Users WHERE LOWER(Email) = @Email",
                new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email.ToLowerInvariant() });
            if (users.Rows.Count != 1) return;

            string userId = Convert.ToString(users.Rows[0]["UserID"]);
            int lifetimeMinutes = EmailVerificationService.PositiveSetting("EmailVerification:CodeLifetimeMinutes", 10);
            int cooldownSeconds = EmailVerificationService.PositiveSetting("EmailVerification:ResendCooldownSeconds", 60);
            string code = EmailVerificationService.GenerateCode();
            byte[] salt = new byte[16];
            using (var random = RandomNumberGenerator.Create()) random.GetBytes(salt);
            long codeId;

            using (var connection = DBHelper.GetConnection())
            {
                connection.Open();
                using (var transaction = connection.BeginTransaction(IsolationLevel.Serializable))
                {
                    // Limits: one code per cooldown period and at most MaxCodesPerDay codes per day.
                    using (var command = new SqlCommand(
                        @"SELECT SUM(CASE WHEN CreatedAtUtc > DATEADD(SECOND, -@Cooldown, SYSUTCDATETIME()) THEN 1 ELSE 0 END),
                                 COUNT(*)
                          FROM dbo.PasswordResetCodes WITH (UPDLOCK, HOLDLOCK)
                          WHERE UserID = @UserID AND CreatedAtUtc > DATEADD(HOUR, -24, SYSUTCDATETIME())", connection, transaction))
                    {
                        command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                        command.Parameters.Add("@Cooldown", SqlDbType.Int).Value = cooldownSeconds;
                        using (var reader = command.ExecuteReader())
                        {
                            reader.Read();
                            int recent = reader.IsDBNull(0) ? 0 : reader.GetInt32(0);
                            int today = reader.GetInt32(1);
                            if (recent > 0 || today >= EmailVerificationService.MaxCodesPerDay)
                            {
                                reader.Close();
                                transaction.Commit();
                                return;
                            }
                        }
                    }
                    // Older unused codes stop working; only the newest code is valid.
                    using (var command = new SqlCommand(
                        @"UPDATE dbo.PasswordResetCodes SET UsedAtUtc = SYSUTCDATETIME() WHERE UserID = @UserID AND UsedAtUtc IS NULL;
                          INSERT INTO dbo.PasswordResetCodes (UserID, CodeHash, CodeSalt, ExpiresAtUtc)
                          OUTPUT INSERTED.ResetCodeID VALUES (@UserID, @Hash, @Salt, @Expires);", connection, transaction))
                    {
                        command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                        command.Parameters.Add("@Hash", SqlDbType.Binary, 32).Value = EmailVerificationService.HashCode(code, salt);
                        command.Parameters.Add("@Salt", SqlDbType.Binary, 16).Value = salt;
                        command.Parameters.Add("@Expires", SqlDbType.DateTime2).Value = DateTime.UtcNow.AddMinutes(lifetimeMinutes);
                        codeId = Convert.ToInt64(command.ExecuteScalar());
                    }
                    transaction.Commit();
                }
            }

            try
            {
                EmailSender.SendPasswordReset(Convert.ToString(users.Rows[0]["Email"]),
                    Convert.ToString(users.Rows[0]["FullName"]), code, lifetimeMinutes);
            }
            catch
            {
                // The email did not go out, so the code must not stay usable.
                DBHelper.ExecuteNonQuery("UPDATE dbo.PasswordResetCodes SET UsedAtUtc = SYSUTCDATETIME() WHERE ResetCodeID = @Id",
                    new SqlParameter("@Id", SqlDbType.BigInt) { Value = codeId });
                throw;
            }
        }

        // Checks the code and, if it is right, saves the new password (already validated by the page).
        public static PasswordResetOutcome ResetPassword(string email, string code, string newPassword)
        {
            if (string.IsNullOrWhiteSpace(email) || !EmailVerificationService.IsSixDigitCode(code))
                return PasswordResetOutcome.InvalidCode;

            using (var connection = DBHelper.GetConnection())
            {
                connection.Open();
                using (var transaction = connection.BeginTransaction(IsolationLevel.Serializable))
                {
                    long codeId; string userId; byte[] storedHash, salt; DateTime expiresAtUtc; int failedAttempts;
                    using (var command = new SqlCommand(
                        @"SELECT TOP 1 c.ResetCodeID, c.UserID, c.CodeHash, c.CodeSalt, c.ExpiresAtUtc, c.FailedAttempts
                          FROM dbo.PasswordResetCodes c WITH (UPDLOCK, HOLDLOCK)
                          JOIN dbo.Users u ON u.UserID = c.UserID
                          WHERE LOWER(u.Email) = @Email AND c.UsedAtUtc IS NULL
                          ORDER BY c.CreatedAtUtc DESC, c.ResetCodeID DESC", connection, transaction))
                    {
                        command.Parameters.Add("@Email", SqlDbType.NVarChar, 150).Value = email.Trim().ToLowerInvariant();
                        using (var reader = command.ExecuteReader())
                        {
                            if (!reader.Read()) { reader.Close(); transaction.Commit(); return PasswordResetOutcome.InvalidCode; }
                            codeId = reader.GetInt64(0); userId = reader.GetString(1);
                            storedHash = (byte[])reader[2]; salt = (byte[])reader[3];
                            expiresAtUtc = reader.GetDateTime(4); failedAttempts = Convert.ToInt32(reader[5]);
                        }
                    }

                    if (expiresAtUtc <= DateTime.UtcNow)
                    {
                        MarkUsed(connection, transaction, codeId);
                        transaction.Commit();
                        return PasswordResetOutcome.Expired;
                    }
                    if (!EmailVerificationService.ConstantTimeEquals(storedHash, EmailVerificationService.HashCode(code, salt)))
                    {
                        // Wrong code: count it, and lock the code after MaxFailedAttempts tries.
                        int attempts = failedAttempts + 1;
                        using (var command = new SqlCommand(
                            @"UPDATE dbo.PasswordResetCodes SET FailedAttempts = @Attempts,
                                     UsedAtUtc = CASE WHEN @Attempts >= @Max THEN SYSUTCDATETIME() ELSE NULL END
                              WHERE ResetCodeID = @Id", connection, transaction))
                        {
                            command.Parameters.Add("@Attempts", SqlDbType.TinyInt).Value = attempts;
                            command.Parameters.Add("@Max", SqlDbType.TinyInt).Value = MaxFailedAttempts;
                            command.Parameters.Add("@Id", SqlDbType.BigInt).Value = codeId;
                            command.ExecuteNonQuery();
                        }
                        transaction.Commit();
                        return attempts >= MaxFailedAttempts ? PasswordResetOutcome.TooManyAttempts : PasswordResetOutcome.InvalidCode;
                    }

                    // Right code: spend it, save the new password, and mark the email verified
                    // (receiving the code proves the person owns this email address).
                    MarkUsed(connection, transaction, codeId);
                    using (var command = new SqlCommand(
                        @"UPDATE dbo.Users SET PasswordHash = @Hash, IsEmailVerified = 1,
                                 EmailVerifiedAtUtc = COALESCE(EmailVerifiedAtUtc, SYSUTCDATETIME())
                          WHERE UserID = @UserID", connection, transaction))
                    {
                        command.Parameters.Add("@Hash", SqlDbType.NVarChar, 256).Value = AuthHelper.HashPassword(newPassword);
                        command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                        command.ExecuteNonQuery();
                    }
                    transaction.Commit();
                    return PasswordResetOutcome.Success;
                }
            }
        }

        private static void MarkUsed(SqlConnection connection, SqlTransaction transaction, long codeId)
        {
            using (var command = new SqlCommand(
                "UPDATE dbo.PasswordResetCodes SET UsedAtUtc = SYSUTCDATETIME() WHERE ResetCodeID = @Id AND UsedAtUtc IS NULL",
                connection, transaction))
            {
                command.Parameters.Add("@Id", SqlDbType.BigInt).Value = codeId;
                command.ExecuteNonQuery();
            }
        }
    }
}
