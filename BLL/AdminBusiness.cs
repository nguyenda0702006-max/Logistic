using DAL;
using Model;

namespace BLL;

public class AdminBusiness : IAdminBusiness
{
    private readonly IAdminRepository _repo;
    public AdminBusiness(IAdminRepository x) => _repo = x;
    public List<Dictionary<string, object>> Accounts() => _repo.Accounts();
    public int Insert(NewAccount m) => _repo.Insert(m with { MatKhau = BCrypt.Net.BCrypt.HashPassword(m.MatKhau) });
    public int Update(int id, EditAccount m) => _repo.Update(id, m);
    public int Delete(int id) => _repo.Delete(id);
    public int Role(int id, int maVaiTro) => _repo.Role(id, maVaiTro);
    public List<Dictionary<string, object>> Employees() => _repo.Employees();
    public List<Dictionary<string, object>> Drivers() => _repo.Drivers();
    public List<Dictionary<string, object>> Statistics(DateTime? tuNgay, DateTime? denNgay) => _repo.Statistics(tuNgay, denNgay);
}
