using System.Data;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;

namespace DAL;

public interface IDatabaseHelper
{
    List<Dictionary<string, object>> Query(string proc, params object[] args);
    int Execute(string proc, params object[] args);
}

public class DatabaseHelper : IDatabaseHelper
{
    private readonly string _cs;
    public DatabaseHelper(IConfiguration c) => _cs = c.GetConnectionString("DefaultConnection");

    private SqlCommand Command(SqlConnection cn, string proc, object[] args)
    {
        var cmd = new SqlCommand(proc, cn) { CommandType = CommandType.StoredProcedure };
        foreach (var a in args)
            foreach (var p in a.GetType().GetProperties())
                cmd.Parameters.AddWithValue("@" + p.Name, p.GetValue(a) ?? DBNull.Value);
        cn.Open();
        return cmd;
    }

    public List<Dictionary<string, object>> Query(string proc, params object[] args)
    {
        using var cn = new SqlConnection(_cs);
        using var r = Command(cn, proc, args).ExecuteReader();
        var rows = new List<Dictionary<string, object>>();
        while (r.Read())
        {
            var row = new Dictionary<string, object>();
            for (int i = 0; i < r.FieldCount; i++) row[r.GetName(i)] = r.IsDBNull(i) ? null : r.GetValue(i);
            rows.Add(row);
        }
        while (r.NextResult()) { }
        return rows;
    }

    public int Execute(string proc, params object[] args)
    {
        using var cn = new SqlConnection(_cs);
        return Command(cn, proc, args).ExecuteNonQuery();
    }
}

