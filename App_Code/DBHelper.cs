using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;

namespace LearningHub
{
    // Shared database access helper. Every member's pages should go through
    // this class (or extend it) rather than opening raw SqlConnections everywhere -
    // it keeps the connection string in one place and makes it easy to use
    // parameterised queries (required to avoid SQL injection).
    public static class DBHelper
    {
        private static readonly string ConnectionString =
            ConfigurationManager.ConnectionStrings["LearningHubDB"].ConnectionString;

        public static SqlConnection GetConnection()
        {
            return new SqlConnection(ConnectionString);
        }

        // Use for SELECT statements. Always pass values via parameters, e.g.:
        // DBHelper.ExecuteQuery("SELECT * FROM Users WHERE Email = @Email",
        //     new SqlParameter("@Email", email));
        public static DataTable ExecuteQuery(string sql, params SqlParameter[] parameters)
        {
            var table = new DataTable();
            using (var conn = GetConnection())
            using (var cmd = new SqlCommand(sql, conn))
            {
                if (parameters != null) cmd.Parameters.AddRange(parameters);
                using (var adapter = new SqlDataAdapter(cmd))
                {
                    adapter.Fill(table);
                }
            }
            return table;
        }

        // Use for INSERT / UPDATE / DELETE statements. Returns rows affected.
        public static int ExecuteNonQuery(string sql, params SqlParameter[] parameters)
        {
            using (var conn = GetConnection())
            using (var cmd = new SqlCommand(sql, conn))
            {
                if (parameters != null) cmd.Parameters.AddRange(parameters);
                conn.Open();
                return cmd.ExecuteNonQuery();
            }
        }

        // Use when you expect a single value back, e.g. COUNT(*) or a new identity ID.
        public static object ExecuteScalar(string sql, params SqlParameter[] parameters)
        {
            using (var conn = GetConnection())
            using (var cmd = new SqlCommand(sql, conn))
            {
                if (parameters != null) cmd.Parameters.AddRange(parameters);
                conn.Open();
                return cmd.ExecuteScalar();
            }
        }
    }
}
