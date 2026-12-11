# Build và đưa Voice Home lên App Store bằng Codemagic

Mọi việc đều làm trên **trình duyệt**. Không cần Xcode.

Các mã đã được điền sẵn trong code:

| Mục | Giá trị |
|---|---|
| Bundle ID của app | `com.levidn1980.voicehome` |
| Bundle ID của widget | `com.levidn1980.voicehome.widget` |
| App Group | `group.com.levidn1980.voicehome` |

---

## Phần A. Kết nối Codemagic với GitHub (5 phút)

1. Vào **codemagic.io** → **Sign up** → chọn **Continue with GitHub** rồi cho phép truy cập.
2. Bấm **Add application** → chọn **GitHub** → chọn repo **VoiceHome**.
3. Nếu được hỏi loại dự án, chọn **iOS App** (hoặc *Other*). Codemagic sẽ tự đọc file `codemagic.yaml` có sẵn trong repo.

## Phần B. Build thử, chưa cần tài khoản Apple (rất nên làm trước)

1. Trong trang app trên Codemagic, bấm **Start new build**.
2. Ở ô Workflow, chọn **1. Check build (no signing)** rồi bấm **Start new build**.
3. Chờ khoảng 10–20 phút:
   - ✅ **Xanh**: code biên dịch thành công. Chuyển sang Phần C.
   - ❌ **Đỏ**: bấm vào bước bị đỏ, copy các dòng có chữ `error:` (hoặc tải file `xcodebuild.log` ở mục Artifacts) rồi gửi cho Claude để sửa.

## Phần C. Chuẩn bị bên Apple (trên web)

Cần có tài khoản **Apple Developer Program** (99 USD/năm).

**C1. Tạo App Group** – developer.apple.com → Account → **Certificates, IDs & Profiles** → **Identifiers** → bấm **+** → chọn **App Groups** → Continue.
- Description: `Voice Home`
- Identifier: `group.com.levidn1980.voicehome` → Continue → Register.

**C2. Tạo App ID cho app** – bấm **+** → **App IDs** → **App** → Continue.
- Description: `Voice Home`, Bundle ID chọn **Explicit**: `com.levidn1980.voicehome`
- Trong danh sách Capabilities, đánh dấu **App Groups**. Sau khi lưu, mở lại App ID này, bấm **Configure** cạnh App Groups và chọn group ở bước C1 → Save.

**C3. Tạo App ID cho widget** – làm giống C2 với:
- Description: `Voice Home Widget`, Bundle ID: `com.levidn1980.voicehome.widget`
- Cũng bật **App Groups** và chọn cùng group.

**C4. Tạo app trên App Store Connect** – appstoreconnect.apple.com → **Apps** → **+** → **New App**:
- Platform iOS, Name `Voice Home: Speaker Remote`, Primary language English, Bundle ID chọn `com.levidn1980.voicehome`, SKU `voicehome001`.

**C5. Tạo API key** – App Store Connect → **Users and Access** → **Integrations** → **App Store Connect API** → bấm **+**:
- Name: `Codemagic`, Access: **Admin**.
- Ghi lại **Issuer ID** (dòng trên cùng của trang) và **Key ID**.
- Bấm **Download** để tải file `AuthKey_XXXX.p8`. File này **chỉ tải được một lần**, nên giữ kỹ.

## Phần D. Khai báo khoá và chứng chỉ trong Codemagic

**D1. Thêm API key** – Codemagic → biểu tượng hồ sơ / **Teams** → **Team settings** → **Team integrations** → **Developer Portal** → **Manage keys** → **Add key**:
- **App Store Connect API key name**: gõ đúng `VoiceHome ASC Key` (phải trùng tên trong `codemagic.yaml`)
- Issuer ID, Key ID: theo bước C5
- **API key**: chọn file `.p8`
- Bấm **Save**.

**D2. Tạo chứng chỉ phát hành** – **Team settings** → **codemagic.yaml settings** → **Code signing identities** → tab **iOS certificates**:
- Chọn **Generate certificate** → Type **Apple Distribution**, chọn key `VoiceHome ASC Key`, Reference name `voicehome_distribution` → **Create certificate**.
- Tải file chứng chỉ về và ghi lại mật khẩu Codemagic hiện ra. Codemagic chỉ cho tải một lần, cần giữ kỹ.

**D3. Tạo 2 provisioning profile** (trên developer.apple.com) – **Profiles** → **+** → chọn **App Store Connect** (mục Distribution) → Continue:
- App ID: `com.levidn1980.voicehome` → chọn chứng chỉ **Apple Distribution** vừa tạo ở D2 → Profile Name `VoiceHome AppStore` → Generate.
- Làm lại lần nữa với App ID `com.levidn1980.voicehome.widget`, đặt tên `VoiceHome Widget AppStore`.

**D4. Đưa profile vào Codemagic** – **Code signing identities** → tab **iOS provisioning profiles** → **Fetch profiles** → chọn key `VoiceHome ASC Key` → đánh dấu cả 2 profile ở D3 → **Download selected**.

## Phần E. Build và gửi lên App Store Connect

1. Codemagic → app VoiceHome → **Start new build** → Workflow **2. App Store (TestFlight)** → Start.
2. Sau khoảng 20–30 phút, nếu ✅, bản build tự được gửi lên App Store Connect. Mở **TestFlight** để thấy bản build. Apple cần thêm 10–30 phút để xử lý.
3. Muốn thử trên iPhone: cài app **TestFlight** từ App Store, thêm email của bạn vào **Internal Testing** trong App Store Connect.

## Phần F. Gửi Apple duyệt

1. Bật trang Privacy/Support: GitHub → repo VoiceHome → **Settings → Pages** → Source **Deploy from a branch**, Branch `main`, thư mục `/docs` → Save. Trước đó, sửa `YOUR-EMAIL@example.com` trong `docs/privacy.html` và `docs/support.html` thành email của bạn.
2. Trong App Store Connect, điền trang app theo file **`APP_STORE_TEXT.md`**: tên, mô tả, từ khoá, ảnh chụp màn hình, App Privacy, URL Privacy/Support và **App Review Notes**.
3. Chọn bản build trong mục **Build** → **Add for Review** → **Submit**.

---

## Lỗi thường gặp

| Lỗi | Cách xử lý |
|---|---|
| `No matching profiles found` | Kiểm tra bước D3 và D4: phải có đủ 2 profile (app và widget), tạo **sau** khi đã bật App Groups. |
| Profile báo thiếu App Groups | Bật App Groups cho App ID (C2/C3), rồi **tạo lại** profile (D3) và Fetch lại (D4). Thay đổi capability làm profile cũ hết hiệu lực. |
| `app_store_connect` key not found | Tên key ở D1 phải đúng `VoiceHome ASC Key`. |
| Build number đã tồn tại | Chạy build lại. Codemagic tự tăng số build mỗi lần. |
| Lỗi Swift (`error:` trong file `.swift`) | Gửi các dòng lỗi cho Claude. |
