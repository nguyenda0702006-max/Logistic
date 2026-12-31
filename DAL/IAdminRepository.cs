using Model;

namespace DAL;

public interface IAdminRepository
{
    List<Dictionary<string, object>> Accounts();
    int Insert(NewAccount m);
    int Update(int id, EditAccount m);
    int Delete(int id);
    int Role(int id, int maVaiTro);
    List<Dictionary<string, object>> Employees();
    List<Dictionary<string, object>> Drivers();
    List<Dictionary<string, object>> Statistics(DateTime? tuNgay, DateTime? denNgay);
}
