# Voice Home: đưa app lên App Store mà không cần Mac

> **Dùng Codemagic?** Làm theo file **[CODEMAGIC.md](CODEMAGIC.md)**: hướng dẫn đầy đủ từ build thử đến gửi lên App Store. Hướng dẫn GitHub Actions bên dưới chỉ là cách dự phòng (workflow GitHub hiện chỉ chạy khi bạn bấm *Run workflow*).

Bạn chỉ cần **trình duyệt web** (Chrome, Edge…) trên máy tính Windows hoặc laptop. Việc build app chạy trên **máy Mac ảo của GitHub** (GitHub Actions). Bạn không phải cài Xcode hay bất kỳ phần mềm nào.

Bạn sẽ dùng 3 trang web:

| Trang | Dùng để |
|---|---|
| github.com | Lưu mã nguồn và build app trên cloud |
| developer.apple.com | Tài khoản nhà phát triển Apple (99 USD/năm) |
| appstoreconnect.apple.com | Tạo trang app, gửi Apple duyệt |

---

## Bước 1. Đăng ký Apple Developer Program

Vào developer.apple.com/programs, bấm **Enroll** và đăng nhập bằng Apple ID của bạn (Apple ID phải bật xác thực 2 lớp). Thanh toán 99 USD. Apple thường duyệt trong 1–2 ngày.

## Bước 2. Đưa mã nguồn lên GitHub

1. Tạo tài khoản ở github.com.
2. Bấm **New repository**, đặt tên `VoiceHome`. Nên chọn **Public**, vì repo công khai được dùng máy Mac của GitHub miễn phí. Repo Private chỉ có số phút build miễn phí giới hạn.
3. Trong repo mới, bấm **uploading an existing file**. Giải nén file zip, kéo **toàn bộ nội dung bên trong thư mục `VoiceHome`** vào trang, rồi bấm **Commit changes**.
   - Kiểm tra kỹ thư mục `.github/workflows/ios.yml` đã được tải lên. Đây là thư mục ẩn, Windows có thể không hiện nó. Nếu thiếu, vào tab **Actions**, chọn **set up a workflow yourself**, dán nội dung file `ios.yml` vào rồi bấm Commit.

Ngay sau khi tải lên, GitHub tự build lần đầu. Mở tab **Actions** để xem:
- ✅ **màu xanh**: code chạy tốt. Bấm vào lần chạy đó, kéo xuống mục **Artifacts** và tải `screenshots`. Bạn sẽ có 5 ảnh chụp màn hình app (Remote, Routines, Rooms, Settings, Welcome), dùng luôn cho App Store.
- ❌ **màu đỏ**: bấm vào bước bị lỗi, copy các dòng có chữ `error:` rồi gửi cho Claude để sửa.

## Bước 3. Đặt Bundle ID của bạn (không cần sửa file)

Trong repo, vào **Settings → Secrets and variables → Actions**, chọn tab **Variables**, bấm **New repository variable**:

| Tên | Giá trị |
|---|---|
| `BUNDLE_ID` | Mã riêng của bạn, ví dụ `com.tenban.voicehome` (chỉ gồm chữ thường, số và dấu chấm) |

Khi build, máy Mac ảo sẽ tự thay mã này vào mọi chỗ cần thiết:
- App: `com.tenban.voicehome`
- Widget: `com.tenban.voicehome.widget`
- App Group (để widget và Siri đọc được kịch bản): `group.com.tenban.voicehome`

Muốn đổi tên hiện dưới icon thì sửa dòng `CFBundleDisplayName: Voice Home` trong `project.yml`. Muốn đổi icon thì thay file `VoiceHome/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (PNG 1024×1024, **không có nền trong suốt**).

## Bước 3b. Bật trang Chính sách quyền riêng tư và Hỗ trợ (miễn phí)

Thư mục `docs/` đã có sẵn 2 trang web `privacy.html` và `support.html`.

1. Trên GitHub, mở `docs/privacy.html` và `docs/support.html`. Bấm ✏️, thay `YOUR-EMAIL@example.com` bằng email của bạn rồi Commit.
2. Vào **Settings → Pages**, phần Source chọn **Deploy from a branch**, Branch chọn `main` và thư mục `/docs`, rồi bấm Save.
3. Khoảng 1–2 phút sau, trang có địa chỉ `https://TÊN-GITHUB-CỦA-BẠN.github.io/VoiceHome/privacy.html`.
4. Mở `VoiceHome/Services/ExternalApps.swift`, thay `YOUR-GITHUB-USERNAME` bằng tên GitHub của bạn (có 2 chỗ) rồi Commit.

## Bước 4. Tạo app trên Apple (đều làm trên web)

1. Vào **developer.apple.com → Account → Certificates, IDs & Profiles → Identifiers**:
   - Bấm **+**, chọn **App Groups**, nhập `group.com.tenban.voicehome` (đúng mã ở Bước 3, thêm `group.` phía trước).
   - Bấm **+**, chọn **App IDs → App**, nhập Bundle ID của app. Trong danh sách Capabilities, đánh dấu **App Groups**, bấm **Configure** và chọn group vừa tạo.
   - Làm tương tự cho widget: App ID `com.tenban.voicehome.widget`, cũng bật **App Groups** với cùng group.
   - Thường bản build sẽ tự tạo những mục này. Làm tay trước giúp tránh lỗi ký app (signing) ở lần build đầu.
2. Vào **appstoreconnect.apple.com → Apps**, bấm **+ New App**. Chọn iOS, đặt tên app, ngôn ngữ chính, chọn Bundle ID vừa tạo, SKU tuỳ ý (ví dụ `voicehome001`).
3. Lấy **Team ID** ở developer.apple.com → Account → Membership details (10 ký tự).
4. Tạo **API key** ở App Store Connect → **Users and Access → Integrations → App Store Connect API**, bấm **+**, chọn quyền **Admin**. Ghi lại **Issuer ID** và **Key ID**, rồi tải file `AuthKey_XXXX.p8`. File này chỉ tải được một lần, nên giữ kỹ.

## Bước 5. Lưu khoá bí mật vào GitHub

Trong repo, vào **Settings → Secrets and variables → Actions → New repository secret** và tạo 4 secret:

| Tên | Giá trị |
|---|---|
| `TEAM_ID` | Team ID ở Bước 4.3 |
| `ASC_KEY_ID` | Key ID |
| `ASC_ISSUER_ID` | Issuer ID |
| `ASC_KEY_P8` | Mở file `.p8` bằng Notepad, copy **toàn bộ** nội dung, kể cả dòng `-----BEGIN PRIVATE KEY-----` và `-----END…` |

GitHub mã hoá các secret này và không ai đọc lại được.

## Bước 6. Build và gửi lên Apple

Vào tab **Actions → Build iOS app → Run workflow**, đánh dấu ô **Upload to App Store Connect** rồi bấm Run. Lần build này mất khoảng 10–20 phút. Máy Mac ảo sẽ tự tạo chứng chỉ, ký app và gửi lên Apple.

Sau 10–30 phút, bản build sẽ hiện trong App Store Connect → **TestFlight**.

## Bước 7. Hoàn thiện trang App Store và gửi duyệt

Toàn bộ chữ cần điền (tên app, mô tả, từ khoá, **ghi chú cho người duyệt**) đã soạn sẵn trong file **`APP_STORE_TEXT.md`**, bạn chỉ cần copy và dán.

Trong App Store Connect, mở app của bạn rồi điền:
- **Screenshots**: dùng các ảnh tải về ở Bước 2.
- Mô tả, từ khoá, URL hỗ trợ và URL chính sách quyền riêng tư (dùng 2 trang ở Bước 3b).
- **App Review Information → Notes**: dán phần ghi chú trong `APP_STORE_TEXT.md`. Phần này giúp người duyệt thử được app khi họ không có loa thông minh.
- **App Privacy**: chọn "Data Not Collected", vì app không gửi dữ liệu đi đâu.
- **Build**: chọn bản build vừa tải lên.
- Bấm **Add for Review**, rồi **Submit**. Apple thường duyệt trong 1–3 ngày.

Mỗi lần sửa code trên GitHub, bạn chạy lại Bước 6 để gửi bản mới. Số build tự tăng. Khi phát hành phiên bản mới, hãy đổi `MARKETING_VERSION` (ví dụ `1.1`) trong `project.yml`.

---

## ⚠️ Để không bị Apple từ chối

- **Không dùng chữ "Google", "Nest", "Gemini" hay "Alexa" trong tên app, icon hay ảnh chụp màn hình** (Guideline 5.2). Chỉ nhắc tên trong mô tả để giải thích app dùng với loa nào.
- **Đừng quay lại giao diện cũ** (màu xanh dương, các tab Home/Setup/Commands, hướng dẫn cài 38 thiết bị). Phần đó giống một app đang có trên store và dễ bị từ chối vì lỗi **4.3 Spam**. Bản này đã đổi màu, đổi tên tab, đổi icon và bỏ phần đó.
- **Dán đầy đủ ghi chú cho người duyệt** trong `APP_STORE_TEXT.md`. Phần này liệt kê những điểm khác biệt (Smart wait, Siri, widget, Live Activity, Family mode).
- **Cập nhật đều** 4–8 tuần một lần. Apple có thể gỡ app trong nhóm bão hoà nếu app không được cải thiện.

## Nếu build báo lỗi ký app (signing) liên quan đến App Group

1. Làm lại Bước 4.1 bằng tay (tạo App Group, bật nó cho cả 2 App ID).
2. Chạy lại Bước 6.
3. Nếu vẫn lỗi, copy các dòng `error:` gửi cho Claude.

## App hoạt động thế nào

Khi bạn bấm nút, iPhone nói to "Hey Google… [yêu cầu]" (hoặc "Alexa…"). Loa thông minh ở gần nghe thấy và thực hiện. Các tính năng:

- **Remote**: ô "Say anything", nút chạy kịch bản, nút nhanh, lịch sử, lệnh hay dùng, kho ý tưởng (10 nhóm, có nhóm "Speak Naturally" cho Gemini), yêu thích, lệnh của tôi, Command Builder.
- **Routines**: đọc nhiều yêu cầu liên tiếp. Có chế độ **Chờ thông minh** (Smart wait): dùng micro để nghe loa trả lời xong mới đọc bước tiếp; chỉ đo độ ồn trên máy, không ghi âm. Có chế độ **đọc thành một câu** cho Gemini, kèm nút "Run step by step" phòng khi loa làm sót.
- **Rooms**: khai báo phòng và thiết bị, app tự tạo lệnh với đúng tên nhà bạn.
- **Settings**: chọn loại trợ lý (Google Assistant / Gemini / Alexa / khác), từ đánh thức, **Voice Lab** (giọng đọc, tốc độ, cao độ, âm lượng, khoảng nghỉ), chữ to, **Family mode** (màn hình nút to, nhãn tiếng Việt, khoá bằng PIN), Help & tips, lịch sử.
- **Siri**: "Hey Siri, run Good Night in Voice Home".
- **Widget**: cỡ nhỏ, vừa, lớn; giữ lâu vào widget để chọn nút.
- **Màn hình khoá và Dynamic Island**: hiện tiến độ kịch bản, có nút Stop.
- **Hướng dẫn lần đầu**: giới thiệu, chọn trợ lý, kiểm tra âm thanh, tuỳ chọn.

Muốn sửa nội dung lệnh thì mở `VoiceHome/Models/CommandCatalog.swift` trên GitHub và sửa trực tiếp.
