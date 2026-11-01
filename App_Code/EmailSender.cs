using System;
using System.Configuration;
using System.IO;
using System.Net;
using System.Net.Mail;
using System.Text;
using System.Web;

namespace LearningHub
{
    public static class EmailSender
    {
        public static void SendVerification(string recipient, string fullName, string verificationCode,
            int lifetimeMinutes)
        {
            string body = string.Format(
                "<p>Hello {0},</p>" +
                "<p>Enter this six-digit code in LearningHub to verify your email address:</p>" +
                "<p style=\"font-size:28px;font-weight:bold;letter-spacing:6px\">{1}</p>" +
                "<p>The code expires in {2} minutes.</p>" +
                "<p>After verification, sign in to LearningHub with your email and password.</p>" +
                "<p>If you did not request this, you can ignore this message.</p>",
                HttpUtility.HtmlEncode(fullName), HttpUtility.HtmlEncode(verificationCode), lifetimeMinutes);
            Send(recipient, "Verify your LearningHub email", body, "X-LearningHub-Verification-Code", verificationCode);
        }

        public static void SendPasswordReset(string recipient, string fullName, string resetCode, int lifetimeMinutes)
        {
            string body = string.Format(
                "<p>Hello {0},</p>" +
                "<p>Someone asked to reset the password for your LearningHub account. Enter this six-digit code on the Reset password page:</p>" +
                "<p style=\"font-size:28px;font-weight:bold;letter-spacing:6px\">{1}</p>" +
                "<p>The code expires in {2} minutes and can be used once.</p>" +
                "<p>If you did not ask for this, ignore this message. Your password stays the same.</p>",
                HttpUtility.HtmlEncode(fullName), HttpUtility.HtmlEncode(resetCode), lifetimeMinutes);
            Send(recipient, "Reset your LearningHub password", body, "X-LearningHub-Reset-Code", resetCode);
        }

        // Shared sending code. In PickupDirectory mode (automated tests) the code is also written to
        // a header so test scripts can read it; real Gmail emails never contain that header.
        private static void Send(string recipient, string subject, string htmlBody, string testHeaderName, string code)
        {
            string deliveryMethod = GetDeliveryMethod();
            bool pickup = deliveryMethod.Equals("PickupDirectory", StringComparison.OrdinalIgnoreCase);
            string username = GetUsername();
            string appPassword = GetAppPassword();

            if (!pickup && (string.IsNullOrWhiteSpace(username) || string.IsNullOrWhiteSpace(appPassword)))
                throw new InvalidOperationException(
                    "Gmail SMTP is not configured. Set LEARNINGHUB_SMTP_USERNAME and LEARNINGHUB_SMTP_APP_PASSWORD.");

            string sender = string.IsNullOrWhiteSpace(username) ? "learninghub@example.invalid" : username.Trim();
            string displayName = ConfigurationManager.AppSettings["Email:SenderDisplayName"] ?? "LearningHub";

            using (var message = new MailMessage())
            {
                message.From = new MailAddress(sender, displayName, Encoding.UTF8);
                message.To.Add(new MailAddress(recipient));
                message.Subject = subject;
                message.SubjectEncoding = Encoding.UTF8;
                message.BodyEncoding = Encoding.UTF8;
                message.IsBodyHtml = true;
                message.Body = htmlBody;

                string host = ConfigurationManager.AppSettings["Email:SmtpHost"] ?? "smtp.gmail.com";
                int port;
                if (!int.TryParse(ConfigurationManager.AppSettings["Email:SmtpPort"], out port) || port <= 0)
                    port = 587;
                bool enableSsl;
                if (!bool.TryParse(ConfigurationManager.AppSettings["Email:SmtpEnableSsl"], out enableSsl))
                    enableSsl = true;

                using (var client = new SmtpClient(host, port))
                {
                    client.Timeout = 15000;
                    if (pickup)
                    {
                        string pickupDirectory = Environment.GetEnvironmentVariable("LEARNINGHUB_EMAIL_PICKUP_DIRECTORY");
                        if (string.IsNullOrWhiteSpace(pickupDirectory))
                            throw new InvalidOperationException(
                                "Set LEARNINGHUB_EMAIL_PICKUP_DIRECTORY when using PickupDirectory delivery.");
                        pickupDirectory = Path.GetFullPath(pickupDirectory);
                        Directory.CreateDirectory(pickupDirectory);
                        client.DeliveryMethod = SmtpDeliveryMethod.SpecifiedPickupDirectory;
                        client.PickupDirectoryLocation = pickupDirectory;
                        message.Headers.Add(testHeaderName, code);
                    }
                    else
                    {
                        client.DeliveryMethod = SmtpDeliveryMethod.Network;
                        client.EnableSsl = enableSsl;
                        client.UseDefaultCredentials = false;
                        client.Credentials = new NetworkCredential(username.Trim(), appPassword);
                    }
                    client.Send(message);
                }
            }
        }

        public static bool UsesNetworkDelivery()
        {
            return !GetDeliveryMethod().Equals("PickupDirectory", StringComparison.OrdinalIgnoreCase);
        }

        public static bool HasNetworkCredentials()
        {
            return !string.IsNullOrWhiteSpace(GetUsername()) && !string.IsNullOrWhiteSpace(GetAppPassword());
        }

        private static string GetDeliveryMethod()
        {
            string deliveryMethod = Environment.GetEnvironmentVariable("LEARNINGHUB_EMAIL_DELIVERY_METHOD");
            return string.IsNullOrWhiteSpace(deliveryMethod)
                ? ConfigurationManager.AppSettings["Email:DeliveryMethod"] ?? "Network"
                : deliveryMethod.Trim();
        }

        private static string GetUsername()
        {
            string username = Environment.GetEnvironmentVariable("LEARNINGHUB_SMTP_USERNAME");
            return string.IsNullOrWhiteSpace(username)
                ? ConfigurationManager.AppSettings["Email:SmtpUsername"]
                : username;
        }

        private static string GetAppPassword()
        {
            return Environment.GetEnvironmentVariable("LEARNINGHUB_SMTP_APP_PASSWORD");
        }
    }
}
