# Hướng dẫn sử dụng AutoInstaller

Tài liệu này mô tả toàn bộ quy trình từ lúc chuẩn bị USB Ventoy đến lúc Windows, ứng dụng, cấu hình và driver được xử lý sau lần đăng nhập đầu tiên.

## 1. Mô hình hoạt động

AutoInstaller có hai giai đoạn:

1. **Trên máy chuẩn bị:** cấu hình bằng giao diện, tải bộ cài ứng dụng và chép mọi thứ vào USB Ventoy.
2. **Trên máy đích:** boot từ USB, cài Windows, sau đó `run.exe --full` chạy các bước ứng dụng → cấu hình Windows → driver → báo cáo.

![Trang Home](guide/01-home.png)

Không cần cài AutoInstaller vào Windows đích. Chỉ cần giữ USB cắm trong lần đăng nhập đầu tiên để Windows tìm được thư mục `AutoInstaller`.

## 2. Chuẩn bị trước khi mở chương trình

- Máy chuẩn bị chạy Windows, có AutoIt3 x64 và Windows PowerShell 5.1.
- USB đã cài Ventoy bằng `Ventoy2Disk.exe`.
- ISO Windows 10 hoặc Windows 11 hợp lệ.
- Đủ dung lượng USB cho ISO và các bộ cài ứng dụng.
- Nếu muốn tải ứng dụng từ Internet, máy chuẩn bị cần có Internet.
- Sao lưu dữ liệu của ổ đích. Chế độ phân vùng tự động có thể xóa toàn bộ ổ.

Mở giao diện bằng cách chạy `AutoInstaller.exe`, hoặc từ mã nguồn:

```powershell
& "${env:ProgramFiles(x86)}\AutoIt3\AutoIt3_x64.exe" .\AutoInstaller.au3
```

## 3. Các nút chung

- **Save all:** lưu Unattend, Apps, Configure và Drivers; đây là nút cần dùng trước khi chép USB.
- **Build:** biên dịch các chương trình AutoIt. Thường không cần bấm riêng vì `Copy to USB` tự build.
- **Extract:** chuyển sang trang chép dữ liệu sang USB.
- **Reset:** đưa trang hiện tại về mặc định.
- **Save:** lưu riêng trang hiện tại.
- **Cancel:** bỏ thay đổi chưa lưu và đọc lại cấu hình đã lưu.

## 4. Trang Unattend — cấu hình Windows và ổ cài

![Trang Unattend](guide/02-unattend.png)

### Windows

Chọn edition đúng với ISO, product key nếu có, kiến trúc và tên máy. Edition trong answer file phải khớp edition của ISO.

### Khu vực

Chọn ngôn ngữ hệ thống, ngôn ngữ người dùng, giao diện, bàn phím và múi giờ. Bật tùy chọn dùng cùng ngôn ngữ nếu không cần tách riêng ngôn ngữ hệ thống/người dùng.

### Phân vùng

- **Thủ công (Manual):** khi boot, Windows Setup hỏi bạn chọn ổ; các phần còn lại vẫn tự động.
- **Hỗn hợp (Hybrid):** dùng bảng phân vùng đã cấu hình nhưng vẫn giữ một phần lựa chọn của Setup.
- **Tự động (Auto):** tự xóa và tạo lại phân vùng trên `DiskID` đã chọn.

Với máy trong ví dụ, Disk Management hiển thị USB Ventoy là **Disk 2**, Windows hiện tại ở **Disk 0**, còn ổ dữ liệu **D:** là **Disk 1**:

![Ví dụ nhận diện Disk 0, Disk 1 và USB Disk 2](guide/disk-management-example.png)

Nếu muốn cài tự động vào Disk 1:

1. Sao lưu toàn bộ dữ liệu D:.
2. Chọn phân vùng **Tự động**.
3. Nhập **Disk ID = 1**.
4. Kiểm tra lại bảng phân vùng và bấm **Save**.
5. Chỉ chọn `AutoInstaller.xml` khi chắc chắn Disk 1 là ổ cần xóa.

`Disk 1` trong ảnh là **Dynamic**. Windows Setup có thể yêu cầu chuyển về Basic hoặc xóa các volume trước khi cài; thao tác đó làm mất dữ liệu. Nếu chưa chắc, chọn `Manual.xml`/`Manual10.xml` để tự xác nhận trong Windows Setup.

### Tài khoản

Trang này tạo tài khoản cục bộ và chọn tài khoản tự đăng nhập lần đầu. Mật khẩu mặc định hiện đã để trống; để trống ô mật khẩu nghĩa là tài khoản không có mật khẩu. Tự đăng nhập chỉ dùng cho lần đầu, sau đó bộ dọn dẹp tắt AutoLogon.

### Bỏ qua kiểm tra và OOBE

Các checkbox TPM, Secure Boot, RAM, CPU, Storage và Disk điều khiển các kiểm tra phần cứng của Windows 11. Phần OOBE ẩn các màn hình EULA, tài khoản online, mạng không dây và tùy chọn riêng tư. Chỉ bật những mục bạn hiểu rõ.

### Bloatware và Scripts

Chọn ứng dụng Windows cần gỡ và xem script sẽ chạy ở giai đoạn Setup/FirstLogon. Không đưa mật khẩu, product key thật hoặc dữ liệu cá nhân vào answer file chia sẻ.

## 5. Trang Apps — chọn và chuẩn bị ứng dụng

![Trang Apps](guide/03-apps.png)

Danh sách hiện có gồm 7-Zip, Brave, Discord, Docker, Fonts, Git, Google Chrome, Java, Kaspersky, LibreOffice, Microsoft Office, Office 2016, MPC-HC, MSYS2, Notepad++, OBS, PotPlayer, Python, qBittorrent, Nilesoft Shell, Tailscale, TeamViewer, UltraViewer, UniKey, Visual C++ Redistributable, Visual Studio, VLC, VS Code, WinRAR, WireGuard, yt-dlp và Zalo.

Quy trình cho mỗi ứng dụng:

1. Tích checkbox ứng dụng cần cài.
2. Chọn dòng ứng dụng để xem trạng thái **Ready**.
3. Chọn **Yes/No** cho shortcut desktop nếu ứng dụng hỗ trợ.
4. Bấm **Download** để tải bộ cài. Ứng dụng không có URL tải phải được đặt thủ công đúng thư mục `apps/<AppId>`.
5. Kiểm tra cột Ready trước khi chép USB.

Chế độ offline chỉ hoạt động khi các bộ cài và dependency đã nằm trên USB. Microsoft Office, Office 2016, Fonts và WinRAR có yêu cầu file cục bộ riêng; xem `apps/README.md`.

## 6. Trang Configure — cấu hình Windows sau khi cài

![Trang Configure](guide/04-configure.png)

1. Bật **Configure Windows** nếu muốn chạy bước này.
2. Chọn một dòng trong bảng.
3. Xem mô tả và giá trị hợp lệ ở phần bên dưới.
4. Chọn giá trị hoặc nhập giá trị rồi bấm **Apply**.
5. Bấm **Save** trên thanh công cụ.

Các nhóm cài đặt gồm File Explorer, taskbar, Start menu, quyền riêng tư, desktop icon, wallpaper, vùng/locale và các tùy chọn Windows khác. Script sẽ ghi kết quả xác thực vào `C:\AutoInstaller\confwin.log`.

## 7. Trang Drivers

Bật hoặc tắt bước cài driver. Nếu USB có gói SDIO trong `drivers\sdio`, runner dùng SDIO; nếu không, runner dùng Windows Update. Windows Update cần Internet. Driver có thể làm máy khởi động lại và sẽ tiếp tục nhờ cơ chế resume.

## 8. Trang Ventoy

Trang này chỉ quản lý menu boot và mở nhanh các thư mục cấu hình:

- `ventoy.json`: tên menu, theme, timeout và template answer file.
- `theme`: giao diện LuckyBoot.
- `unattend`: các file `AutoInstaller.xml`, `Manual.xml`, `AutoInstaller10.xml`, `Manual10.xml`.

![Menu Ventoy](guide/07-ventoy-menu.png)

Menu mặc định có Windows 11 và Windows 10. Sau 10 giây, Ventoy tự chọn template tự động; muốn chọn ổ bằng tay, chọn template Manual trong menu.

## 9. Trang Extract — chép toàn bộ sang USB

![Trang Extract](guide/06-extract.png)

1. Cắm USB Ventoy.
2. Chọn đúng ổ có nhãn `Ventoy` trong danh sách USB.
3. Bấm **Refresh** nếu chưa thấy ổ.
4. Nên tích **Dry run** trước để xem danh sách file sẽ chép.
5. Bỏ Dry run rồi bấm **Copy to USB** để thực hiện.
6. Dùng **Copy Windows ISO...**, chọn ISO và trả lời `Yes = Windows 10`, `No = Windows 11`.
7. Kiểm tra log cuối trang; không rút USB khi đang chép.

Các đường dẫn ISO phải là:

```text
F:\Windows\Windows11\w11.iso
F:\Windows\Windows10\w10.iso
```

Ký tự `F:` chỉ là ví dụ; trên máy khác có thể là ký tự khác. Script chỉ cho phép chép tới ổ USB tháo rời và không xóa các file không liên quan trên USB. File trùng tên có thể bị ghi đè.

## 10. Trang Settings và Help

**Settings** đổi ngôn ngữ English/Tiếng Việt và theme Light/Dark. Bấm **Save** để áp dụng.

**Help** giải thích nhanh quy trình và đường dẫn USB. Đây là phần tham khảo, không thay thế việc kiểm tra Dry run.

## 11. Boot và cài vào Disk 1

1. Tắt máy đích, cắm USB.
2. Mở Boot Menu (`F12`, `F11`, `Esc` hoặc phím của mainboard).
3. Chọn mục dạng **UEFI: Ventoy**. Trong ảnh ví dụ đó là USB **Disk 2**, không phải Disk 1.
4. Chọn Windows 10 hoặc Windows 11.
5. Chọn `AutoInstaller.xml` nếu đã cấu hình đúng Disk ID và chấp nhận xóa ổ.
6. Chọn `Manual.xml`/`Manual10.xml` nếu muốn Windows Setup hỏi lại ổ đích.
7. Giữ USB cắm sau lần đăng nhập đầu tiên để `run.exe --full` cài ứng dụng và cấu hình.

`Manual` chỉ hỏi ổ cài Windows; các ứng dụng đã chọn, cấu hình Windows và bước báo cáo vẫn chạy tự động.

## 12. Kiểm tra kết quả và xử lý lỗi

Sau khi hoàn tất, xem các file:

```text
C:\AutoInstaller\report.md
C:\AutoInstaller\run.log
C:\AutoInstaller\apps.log
C:\AutoInstaller\confwin.log
C:\AutoInstaller\drivers.log
```

- Thiếu ứng dụng: kiểm tra checkbox Apps, cột Ready và thư mục ứng dụng trên USB.
- Ứng dụng lỗi: xem `apps.log`, kiểm tra bộ cài và dependency.
- Cấu hình Windows lỗi: tìm dòng `[VALIDATION] PASS/FAIL` trong `confwin.log`.
- Driver lỗi hoặc máy khởi động lại: xem `drivers.log`; kiểm tra Internet hoặc gói SDIO.
- Không thấy ISO trong Ventoy: kiểm tra đúng tên `w10.iso`/`w11.iso` và đúng thư mục.
- Không thấy USB trong Extract: bấm Refresh; chỉ USB tháo rời mới được chấp nhận.

Nên thử toàn bộ USB trong máy ảo trước. Dự án đã có hướng dẫn tại [TEST_IN_VMWARE.md](TEST_IN_VMWARE.md); việc kiểm tra cú pháp không chứng minh được cài đặt thành công trên phần cứng thật.
