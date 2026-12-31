using Model;

namespace DAL;

public class AdminRepository : IAdminRepository
{
    private readonly IDatabaseHelper _db;
    public AdminRepository(IDatabaseHelper x) => _db = x;
    public List<Dictionary<string, object>> Accounts() => _db.Query("sp_Account_GetAll");
    public int Insert(NewAccount m) => _db.Execute("sp_Account_Insert", new { m.TenDangNhap, MatKhauHash = m.MatKhau, m.Email, m.SoDienThoai, m.MaVaiTro });
    public int Update(int id, EditAccount m) => _db.Execute("sp_Account_Update", new { MaTaiKhoan = id }, m);
    public int Delete(int id) => _db.Execute("sp_Account_Delete", new { MaTaiKhoan = id });
    public int Role(int id, int maVaiTro) => _db.Execute("sp_Account_ChangeRole", new { MaTaiKhoan = id, MaVaiTro = maVaiTro });
    public List<Dictionary<string, object>> Employees() => _db.Query("sp_Employee_GetAll");
    public List<Dictionary<string, object>> Drivers() => _db.Query("sp_Driver_GetAll");
    public List<Dictionary<string, object>> Statistics(DateTime? tuNgay, DateTime? denNgay) => _db.Query("sp_Report_GetStatistics", new { TuNgay = tuNgay, DenNgay = denNgay });
}
