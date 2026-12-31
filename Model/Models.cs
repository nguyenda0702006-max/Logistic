using System.ComponentModel.DataAnnotations;

namespace Model;

public record NewAccount([Required] string TenDangNhap, [Required] string MatKhau, [Required] string Email, string SoDienThoai, [Range(1, 4)] int MaVaiTro);
public record EditAccount([Required] string Email, string SoDienThoai, bool TrangThai);
