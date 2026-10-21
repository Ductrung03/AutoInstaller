# Hướng dẫn làm việc với AutoInstaller

Nên commit thư mục graphify-out/ vào git không?

Nên. Khi commit graphify-out/, tất cả thành viên trong team sẽ có bản đồ sẵn ngay sau khi git pull - không ai phải xây lại từ đầu. Chỉ cần thêm vào .gitignore: graphify-out/cost.json (chứa thông tin chi phí, không cần share).

## Ngôn ngữ

- Trao đổi, giải thích thay đổi và báo cáo kiểm tra bằng tiếng Việt.
- Giữ nguyên tên hàm, biến, đường dẫn, khóa cấu hình và lệnh theo mã nguồn. Tuân theo ngôn ngữ và phong cách chú thích của tệp đang sửa.

## Tổng quan dự án

AutoInstaller tự động hóa cài đặt Windows từ USB Ventoy và các bước sau lần đăng nhập đầu tiên. Dự án dùng AutoIt cho giao diện và bộ điều phối, PowerShell cho cấu hình Windows, driver và báo cáo, Python cho công cụ quản lý tài nguyên.

- `AutoInstaller.au3`: điểm vào giao diện; nạp các trang từ `gui/views/`.
- `gui/modules/`: mô-đun cấu hình, INI, XML, dịch thuật, giao diện và chủ đề.
- `gui/assets/`: bản dịch JSON, chủ đề JSON, dữ liệu CSV và biểu tượng.
- `run.au3`: bộ điều phối sau cài đặt; thứ tự chạy là ứng dụng → cấu hình Windows → driver → báo cáo.
- `config.ini`: bật/tắt các bước trong chế độ `--full`; `autoinstaller.marker` dùng để tìm thư mục gốc trên ổ đĩa.
- `apps/`: cấu hình, tải ứng dụng, bộ chạy và các trình cài đặt `apps/<App>/install.au3`.
- `confwin/`, `drivers/`, `report/`: cấu hình Windows, cài driver và tạo `C:\AutoInstaller\report.md`.
- `unattend/`: XML phục vụ cài đặt Windows tự động.
- `tools/AutoInstaller/`: kiểm tra AutoIt, biên dịch và quản lý dữ liệu/bản dịch/chủ đề.
- `tools/Ventoy/`: cấu hình, chủ đề Ventoy và công cụ sao chép sang USB.

## Môi trường và lệnh thường dùng

Chạy từ thư mục gốc trên Windows. Cần AutoIt3 và Windows PowerShell 5.1; công cụ `.py` cần Python. Đường dẫn AutoIt mặc định là `${env:ProgramFiles(x86)}\AutoIt3`.

```powershell
# Mở giao diện; chỉ chạy khi cần kiểm tra tương tác
& "${env:ProgramFiles(x86)}\AutoIt3\AutoIt3_x64.exe" .\AutoInstaller.au3

# Kiểm tra các điểm vào AutoIt; mã thoát khác 0 khi có lỗi hoặc cảnh báo
powershell -NoProfile -ExecutionPolicy Bypass -File tools/AutoInstaller/au3check.ps1

# Biên dịch run.exe và các apps/<App>/install.exe
powershell -NoProfile -ExecutionPolicy Bypass -File tools/AutoInstaller/build.ps1

# Kiểm tra tài nguyên liên quan khi thay đổi
python tools/AutoInstaller/i18n_manager.py audit
python tools/AutoInstaller/theme_manager.py audit
python tools/AutoInstaller/data_manager.py audit
```

Biên dịch GUI bằng tác vụ VS Code `AutoInstaller: Build`; tác vụ này khác với `build.ps1`, vốn biên dịch bộ chạy trên máy đích. Các tác vụ khác nằm trong `.vscode/tasks.json`. Hai script PowerShell trên nhận `-AutoItDir` nếu AutoIt cài ở vị trí khác.

## Quy ước chỉnh sửa

- Giữ thay đổi trong phạm vi yêu cầu; đọc mô-đun và cấu hình liên quan trước khi sửa.
- AutoIt hiện dùng thụt lề bốn khoảng trắng, các khối chú thích phân vùng và `#include-once` cho mô-đun dùng chung. Giữ phong cách của tệp hiện có.
- Dùng cơ chế `i18n` và `theme` sẵn có cho nội dung và màu giao diện. Khi thêm khóa dịch, cập nhật các bản dịch liên quan trong `gui/assets/langs/`, gồm `en-us.json` và `vi-vn.json`.
- Giữ tương thích giữa GUI ghi cấu hình và các script đọc cấu hình. Khi đổi đường dẫn hoặc cấu trúc gói USB, rà soát cả xuất dữ liệu, bộ chạy và XML unattend liên quan.
- Không ghi tài khoản, mật khẩu, khóa sản phẩm hay dữ liệu cá nhân thật vào mã nguồn hoặc ví dụ.
- Không thêm tệp thực thi, bộ cài tải xuống, cache hay log sinh ra vào Git. `.gitignore` hiện cũng bỏ qua `AGENTS.md`; không tự đổi quy tắc này.

## Kiểm chứng và giới hạn thực thi

- Sửa AutoIt: chạy `au3check.ps1`. Sửa bản dịch, chủ đề hoặc CSV: chạy lệnh audit tương ứng.
- Với thay đổi GUI, kiểm tra trang bị ảnh hưởng và thao tác lưu/nạp cấu hình nếu môi trường cho phép. Nếu thiếu công cụ hoặc chưa kiểm tra tương tác, nêu rõ trong báo cáo.
- Kiểm tra cú pháp không chứng minh được luồng cài Windows hoàn chỉnh. Theo README, luồng USB đã được thử trong VMware; thử nghiệm trên phần cứng thật còn chờ thực hiện.
- Không chạy `run.exe --full`, trình cài ứng dụng, script cấu hình Windows hoặc cài driver trên máy phát triển chỉ để kiểm tra mã. Các lệnh này thay đổi hệ thống; cần môi trường thử nghiệm và yêu cầu phù hợp.
- Với sao chép USB, ưu tiên bước `Dry run` để xem trước. Không tự thực hiện phân vùng, định dạng hoặc cài Windows khi chưa được người dùng yêu cầu rõ ràng.
- Khi bàn giao, nêu thay đổi chính, kiểm tra đã chạy và giới hạn còn lại; không tuyên bố thành công với bước chưa thực hiện.
