using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Security.Cryptography;
using System.Web;

namespace LearningHub
{
    public enum EmailVerificationOutcome
    {
        Success,
        InvalidCode,
        Expired,
        TooManyAttempts,
        AlreadyVerified
    }

    public sealed class VerificationRateLimitException : Exception
    {
        public VerificationRateLimitException()
            : base("A verification code was sent recently. Wait a minute before requesting another one.") { }
        public VerificationRateLimitException(string message) : base(message) { }
    }

    public sealed class EmailVerificationDeliveryResult
    {
        public bool IsLocalDemo { get; private set; }
        public string LocalDemoCode { get; private set; }

        private EmailVerificationDeliveryResult(bool isLocalDemo, string localDemoCode)
        {
            IsLocalDemo = isLocalDemo;
            LocalDemoCode = localDemoCode;
        }

        public static EmailVerificationDeliveryResult EmailSent()
        {
            return new EmailVerificationDeliveryResult(false, null);
        }

        public static EmailVerificationDeliveryResult LocalDemo(string code)
        {
            return new EmailVerificationDeliveryResult(true, code);
        }

        public static EmailVerificationDeliveryResult NotApplicable()
        {
            return new EmailVerificationDeliveryResult(false, null);
        }
    }

    public static class EmailVerificationService
    {
        public const int MaxCodesPerDay = 5;
        public const string PendingEmailSessionKey = "PendingEmailVerificationEmail";
        public const string PendingLocalDemoCodeSessionKey = "PendingEmailVerificationLocalDemoCode";

        public static EmailVerificationDeliveryResult CreateAndSend(HttpRequest request, string userId,
            string email, string fullName)
        {
            int lifetimeMinutes = PositiveSetting("EmailVerification:CodeLifetimeMinutes", 10);
            int cooldownSeconds = PositiveSetting("EmailVerification:ResendCooldownSeconds", 60);
            string localDemoCode;
            bool useLocalDemo = TryGetLocalDemoCode(request, out localDemoCode);
            string code = useLocalDemo ? localDemoCode : GenerateCode();
            byte[] salt = new byte[16];
            using (var random = RandomNumberGenerator.Create()) random.GetBytes(salt);
            byte[] codeHash = HashCode(code, salt);
            DateTime expiresAtUtc = DateTime.UtcNow.AddMinutes(lifetimeMinutes);
            long verificationCodeId;

            using (var connection = DBHelper.GetConnection())
            {
                connection.Open();
                using (var transaction = connection.BeginTransaction(IsolationLevel.Serializable))
                {
                    try
                    {
                        using (var command = new SqlCommand(
                            @"SELECT COUNT(*) FROM dbo.EmailVerificationCodes WITH (UPDLOCK,HOLDLOCK)
                              WHERE UserID=@UserID AND UsedAtUtc IS NULL
                                AND LOWER(EmailAddress)=@Email
                                AND ExpiresAtUtc>SYSUTCDATETIME()
                                AND CreatedAtUtc>DATEADD(SECOND,-@Cooldown,SYSUTCDATETIME())", connection, transaction))
                        {
                            command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                            command.Parameters.Add("@Email", SqlDbType.NVarChar, 150).Value = email.ToLowerInvariant();
                            command.Parameters.Add("@Cooldown", SqlDbType.Int).Value = cooldownSeconds;
                            if (Convert.ToInt32(command.ExecuteScalar()) > 0)
                                throw new VerificationRateLimitException();
                        }

                        // At most MaxCodesPerDay emails per account per 24 hours, so "Send a new code"
                        // cannot be used to flood someone's inbox.
                        using (var command = new SqlCommand(
                            @"SELECT COUNT(*) FROM dbo.EmailVerificationCodes
                              WHERE UserID=@UserID AND CreatedAtUtc>DATEADD(HOUR,-24,SYSUTCDATETIME())", connection, transaction))
                        {
                            command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                            if (Convert.ToInt32(command.ExecuteScalar()) >= MaxCodesPerDay)
                                throw new VerificationRateLimitException(
                                    "Too many codes were requested for this account today. Please try again tomorrow.");
                        }

                        using (var command = new SqlCommand(
                            @"UPDATE dbo.EmailVerificationCodes SET UsedAtUtc=SYSUTCDATETIME()
                              WHERE UserID=@UserID AND UsedAtUtc IS NULL;
                              DELETE FROM dbo.EmailVerificationCodes
                              WHERE ExpiresAtUtc<DATEADD(DAY,-7,SYSUTCDATETIME());", connection, transaction))
                        {
                            command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                            command.ExecuteNonQuery();
                        }

                        using (var command = new SqlCommand(
                            @"INSERT INTO dbo.EmailVerificationCodes
                              (UserID,EmailAddress,CodeHash,CodeSalt,ExpiresAtUtc)
                              OUTPUT INSERTED.VerificationCodeID
                              VALUES(@UserID,@Email,@Hash,@Salt,@Expires)", connection, transaction))
                        {
                            command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                            command.Parameters.Add("@Email", SqlDbType.NVarChar, 150).Value = email;
                            command.Parameters.Add("@Hash", SqlDbType.Binary, 32).Value = codeHash;
                            command.Parameters.Add("@Salt", SqlDbType.Binary, 16).Value = salt;
                            command.Parameters.Add("@Expires", SqlDbType.DateTime2).Value = expiresAtUtc;
                            verificationCodeId = Convert.ToInt64(command.ExecuteScalar());
                        }
                        transaction.Commit();
                    }
                    catch
                    {
                        transaction.Rollback();
                        throw;
                    }
                }
            }

            if (useLocalDemo)
                return EmailVerificationDeliveryResult.LocalDemo(code);

            try
            {
                EmailSender.SendVerification(email, fullName, code, lifetimeMinutes);
            }
            catch
            {
                try
                {
                    DBHelper.ExecuteNonQuery(
                        @"UPDATE dbo.EmailVerificationCodes SET UsedAtUtc=SYSUTCDATETIME()
                          WHERE VerificationCodeID=@Id AND UsedAtUtc IS NULL",
                        new SqlParameter("@Id", SqlDbType.BigInt) { Value = verificationCodeId });
                }
                catch (Exception cleanupException)
                {
                    System.Diagnostics.Trace.TraceError(
                        "Could not invalidate an undelivered email verification code: {0}", cleanupException);
                }
                throw;
            }
            return EmailVerificationDeliveryResult.EmailSent();
        }

        public static EmailVerificationDeliveryResult TrySendForEmail(HttpRequest request, string email)
        {
            DataTable user = DBHelper.ExecuteQuery(
                @"SELECT TOP 1 UserID,Email,FullName
                  FROM dbo.Users
                  WHERE LOWER(Email)=@Email AND IsEmailVerified=0",
                new SqlParameter("@Email", SqlDbType.NVarChar, 150) { Value = email.ToLowerInvariant() });
            if (user.Rows.Count != 1) return EmailVerificationDeliveryResult.NotApplicable();

            DataRow row = user.Rows[0];
            return CreateAndSend(request, Convert.ToString(row["UserID"]), Convert.ToString(row["Email"]),
                Convert.ToString(row["FullName"]));
        }

        public static EmailVerificationOutcome VerifyCode(string email, string code)
        {
            if (string.IsNullOrWhiteSpace(email) || !IsSixDigitCode(code))
                return EmailVerificationOutcome.InvalidCode;

            string normalizedEmail = email.Trim().ToLowerInvariant();
            int maxFailedAttempts = Math.Min(PositiveSetting("EmailVerification:MaxFailedAttempts", 5), 5);

            using (var connection = DBHelper.GetConnection())
            {
                connection.Open();
                using (var transaction = connection.BeginTransaction(IsolationLevel.Serializable))
                {
                    try
                    {
                        long codeId = 0;
                        string userId = null;
                        byte[] storedHash = null;
                        byte[] salt = null;
                        DateTime expiresAtUtc = DateTime.MinValue;
                        int failedAttempts = 0;
                        bool isEmailVerified = false;
                        bool codeFound;

                        using (var command = new SqlCommand(
                            @"SELECT TOP 1 c.VerificationCodeID,c.UserID,c.CodeHash,c.CodeSalt,
                                     c.ExpiresAtUtc,c.FailedAttempts,u.IsEmailVerified
                              FROM dbo.EmailVerificationCodes c WITH (UPDLOCK,HOLDLOCK)
                              JOIN dbo.Users u WITH (UPDLOCK,HOLDLOCK) ON u.UserID=c.UserID
                              WHERE LOWER(u.Email)=@Email AND LOWER(c.EmailAddress)=@Email
                                AND c.UsedAtUtc IS NULL
                              ORDER BY c.CreatedAtUtc DESC,c.VerificationCodeID DESC", connection, transaction))
                        {
                            command.Parameters.Add("@Email", SqlDbType.NVarChar, 150).Value = normalizedEmail;
                            using (var reader = command.ExecuteReader())
                            {
                                codeFound = reader.Read();
                                if (codeFound)
                                {
                                    codeId = reader.GetInt64(0);
                                    userId = reader.GetString(1);
                                    storedHash = (byte[])reader[2];
                                    salt = (byte[])reader[3];
                                    expiresAtUtc = reader.GetDateTime(4);
                                    failedAttempts = Convert.ToInt32(reader[5]);
                                    isEmailVerified = reader.GetBoolean(6);
                                }
                            }
                        }

                        if (!codeFound)
                        {
                            transaction.Commit();
                            return EmailVerificationOutcome.InvalidCode;
                        }

                        if (isEmailVerified)
                        {
                            MarkUsed(connection, transaction, codeId);
                            transaction.Commit();
                            return EmailVerificationOutcome.AlreadyVerified;
                        }
                        if (expiresAtUtc <= DateTime.UtcNow)
                        {
                            MarkUsed(connection, transaction, codeId);
                            transaction.Commit();
                            return EmailVerificationOutcome.Expired;
                        }
                        if (failedAttempts >= maxFailedAttempts)
                        {
                            MarkUsed(connection, transaction, codeId);
                            transaction.Commit();
                            return EmailVerificationOutcome.TooManyAttempts;
                        }

                        if (!ConstantTimeEquals(storedHash, HashCode(code, salt)))
                        {
                            int newFailedAttempts = failedAttempts + 1;
                            using (var command = new SqlCommand(
                                @"UPDATE dbo.EmailVerificationCodes
                                  SET FailedAttempts=@Attempts,
                                      UsedAtUtc=CASE WHEN @Attempts>=@MaxAttempts THEN SYSUTCDATETIME() ELSE NULL END
                                  WHERE VerificationCodeID=@Id AND UsedAtUtc IS NULL", connection, transaction))
                            {
                                command.Parameters.Add("@Attempts", SqlDbType.TinyInt).Value = newFailedAttempts;
                                command.Parameters.Add("@MaxAttempts", SqlDbType.TinyInt).Value = maxFailedAttempts;
                                command.Parameters.Add("@Id", SqlDbType.BigInt).Value = codeId;
                                command.ExecuteNonQuery();
                            }
                            transaction.Commit();
                            return newFailedAttempts >= maxFailedAttempts
                                ? EmailVerificationOutcome.TooManyAttempts
                                : EmailVerificationOutcome.InvalidCode;
                        }

                        MarkUsed(connection, transaction, codeId);
                        using (var command = new SqlCommand(
                            @"UPDATE dbo.Users
                              SET IsEmailVerified=1,
                                  EmailVerifiedAtUtc=COALESCE(EmailVerifiedAtUtc,SYSUTCDATETIME())
                              WHERE UserID=@UserID AND LOWER(Email)=@Email AND IsEmailVerified=0", connection, transaction))
                        {
                            command.Parameters.Add("@UserID", SqlDbType.VarChar, 10).Value = userId;
                            command.Parameters.Add("@Email", SqlDbType.NVarChar, 150).Value = normalizedEmail;
                            if (command.ExecuteNonQuery() != 1)
                            {
                                transaction.Rollback();
                                return EmailVerificationOutcome.InvalidCode;
                            }
                        }

                        transaction.Commit();
                        return EmailVerificationOutcome.Success;
                    }
                    catch
                    {
                        transaction.Rollback();
                        throw;
                    }
                }
            }
        }

        public static bool IsSixDigitCode(string code)
        {
            if (code == null || code.Length != 6) return false;
            for (int i = 0; i < code.Length; i++)
                if (code[i] < '0' || code[i] > '9') return false;
            return true;
        }

        private static bool TryGetLocalDemoCode(HttpRequest request, out string code)
        {
            code = null;
            bool allowLocalDemo;
            if (!bool.TryParse(ConfigurationManager.AppSettings["EmailVerification:AllowLocalDemoFallback"],
                    out allowLocalDemo) || !allowLocalDemo)
                return false;
            if (request == null || !request.IsLocal || HttpContext.Current == null ||
                !HttpContext.Current.IsDebuggingEnabled)
                return false;
            if (!EmailSender.UsesNetworkDelivery() || EmailSender.HasNetworkCredentials())
                return false;

            string configuredCode = ConfigurationManager.AppSettings["EmailVerification:LocalDemoCode"];
            if (!IsSixDigitCode(configuredCode))
                throw new InvalidOperationException(
                    "EmailVerification:LocalDemoCode must contain exactly six digits.");
            code = configuredCode;
            return true;
        }

        private static void MarkUsed(SqlConnection connection, SqlTransaction transaction, long codeId)
        {
            using (var command = new SqlCommand(
                @"UPDATE dbo.EmailVerificationCodes SET UsedAtUtc=SYSUTCDATETIME()
                  WHERE VerificationCodeID=@Id AND UsedAtUtc IS NULL", connection, transaction))
            {
                command.Parameters.Add("@Id", SqlDbType.BigInt).Value = codeId;
                command.ExecuteNonQuery();
            }
        }

        internal static int PositiveSetting(string key, int fallback)
        {
            int value;
            return int.TryParse(ConfigurationManager.AppSettings[key], out value) && value > 0 ? value : fallback;
        }

        // internal (not private) so PasswordResetService can reuse the same code and hashing rules.
        internal static string GenerateCode()
        {
            byte[] bytes = new byte[4];
            const uint range = 1000000;
            uint limit = uint.MaxValue - (uint.MaxValue % range);
            uint value;
            using (var random = RandomNumberGenerator.Create())
            {
                do
                {
                    random.GetBytes(bytes);
                    value = BitConverter.ToUInt32(bytes, 0);
                }
                while (value >= limit);
            }
            return (value % range).ToString("D6", CultureInfo.InvariantCulture);
        }

        internal static byte[] HashCode(string code, byte[] salt)
        {
            using (var deriveBytes = new Rfc2898DeriveBytes(code, salt, 100000))
                return deriveBytes.GetBytes(32);
        }

        internal static bool ConstantTimeEquals(byte[] left, byte[] right)
        {
            if (left == null || right == null || left.Length != right.Length) return false;
            int difference = 0;
            for (int i = 0; i < left.Length; i++) difference |= left[i] ^ right[i];
            return difference == 0;
        }
    }
}
