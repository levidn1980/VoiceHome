# Nội dung để dán vào App Store Connect

Copy từng phần dưới đây vào đúng ô trong App Store Connect. Bản này đã định vị lại app thành **"remote và kịch bản cho loa thông minh"**, không còn là "hướng dẫn cài Google Home", để giảm rủi ro bị từ chối vì lỗi 4.3 (Spam).

---

## 1. App Review Information → Notes (ghi chú cho người duyệt)

> Thank you for reviewing Voice Home.
>
> **What it is:** a voice remote and routine player for smart speakers. When the user taps a button, routine, Home Screen widget or asks Siri, the iPhone speaks the speaker's wake word and the request out loud with AVSpeechSynthesizer. A nearby smart speaker hears it and responds. The app does not pair with, sign in to, or control any device or account directly.
>
> **How to test without a smart speaker:** turn the volume up and tap Remote → Quick buttons → "Lights On". You will hear "Hey Google, turn on the lights". The teal bar at the top shows what is being said and has a Stop button.
>
> **What is different from command-list apps:**
> 1. Routines (Routines tab): several requests in a row. Run "Good Night".
> 2. Smart wait (Settings → Speaking): optional. With microphone permission, the app measures only the room's sound level on-device to wait until the speaker has finished answering before the next step. Nothing is recorded or sent.
> 3. Gemini mode (Settings → Your speaker → Gemini for Home): a routine can be spoken as one natural sentence; "Run step by step" is offered as a fallback.
> 4. Siri / Shortcuts: "Run Good Night in Voice Home" (App Intents + App Shortcuts).
> 5. Configurable Home Screen widget (small/medium/large) and a Live Activity with a Stop button while a routine runs.
> 6. Family mode (Settings → Family mode): a locked screen of large buttons with custom (e.g. Vietnamese) labels and an optional PIN. Demo PIN: none is set by default.
> 7. Rooms tab: commands generated from the user's own room and device names. Voice Lab: voice, speed, pitch, volume.
>
> **Background audio:** used only so a routine that is already running keeps speaking if the screen locks; it stops when the routine ends.
>
> **Privacy:** no account, no analytics of our own. Ads by Google AdMob (see notes.txt).
>
> **Trademarks:** Voice Home is independent and not affiliated with Google or Amazon. Assistant names appear only so users can pick which wake word to say (nominative use). Name, icon and design are our own.

**Sign-in required:** No.

---

## 2. Tên và mô tả

**Name (≤ 30 ký tự):** Voice Home: Speaker Remote

**Subtitle (≤ 30 ký tự):** Routines for smart speakers

> ⚠️ Không đặt "Google", "Nest", "Gemini", "Alexa" vào Name, Subtitle, Keywords hay icon.

**Promotional Text:**
> One tap, and your iPhone tells your smart speaker what to do. Run routines from Siri, your widget or the Lock Screen.

**Description:**
> Voice Home is a remote for your smart speaker. Tap a button and your iPhone says it out loud, wake word first, so the speaker nearby hears it and gets it done.
>
> ROUTINES THAT WAIT FOR THE ANSWER
> "Good Night" can turn off the lights, set an alarm and play calm music. With Smart wait, each step waits until your speaker has finished answering, so nothing gets talked over.
>
> SPEAK NATURALLY
> Using a speaker with a newer AI assistant? Send a whole routine as one natural sentence, with a one-tap step-by-step fallback.
>
> SIRI, WIDGET AND LOCK SCREEN
> "Hey Siri, run Good Night in Voice Home." Pick the buttons on your Home Screen widget. Follow a running routine on the Lock Screen and Dynamic Island, and stop it with one tap.
>
> FAMILY MODE
> A locked screen of big, clear buttons for parents, grandparents and kids. Write button labels in your own language while the speaker still hears the command it understands. Optional PIN.
>
> YOUR ROOMS
> Add rooms and devices once and get ready-made commands with your own names.
>
> VOICE LAB
> Choose the voice, speed, pitch and volume your speaker understands best.
>
> PLUS
> Quick buttons, ideas in 10 groups, favorites, your own commands, a command builder, history and suggestions, large text, dark mode and VoiceOver support.
>
> PRIVATE BY DESIGN
> No account needed. Your routines and settings stay on your iPhone. Free with ads; Family mode has no ads.
>
> Works with smart speakers that respond to a spoken wake word. Voice Home is an independent app and is not affiliated with Google LLC or Amazon.com, Inc.

**Keywords (≤ 100 ký tự):**
`smart speaker,remote,routine,voice,siri shortcut,widget,family,elderly,smart home,lights,timer`

**Category:** Primary: Utilities · Secondary: Lifestyle

**Age Rating:** chọn "None" cho mọi mục → 4+

---

## 3. App Privacy

Từ bản có quảng cáo AdMob: KHÔNG chọn "Data Not Collected" nữa. Khai các loại dữ liệu AdMob thu thập (xem hướng dẫn trong chat).
(Micro chỉ dùng trên máy và không lưu, không gửi đi, nên không tính là "thu thập".)

**Privacy Policy URL:** `https://TÊN-GITHUB-CỦA-BẠN.github.io/VoiceHome/privacy.html`
**Support URL:** `https://TÊN-GITHUB-CỦA-BẠN.github.io/VoiceHome/support.html`

---

## 4. Ảnh chụp màn hình

Tải về từ GitHub Actions (Artifacts → `screenshots`). Thứ tự nên dùng: Remote → Routines → Rooms → Settings → Welcome.
Có thể thêm chữ lên ảnh (bằng Canva hoặc Keynote): "One tap → your speaker", "Routines that wait for the answer", "Family mode".

---

## 5. Lịch cập nhật (để không bị xếp vào nhóm "không được cải thiện")

Apple có thể gỡ app trong nhóm bão hoà nếu app không được cập nhật. Nên ra bản cập nhật nhỏ khoảng 4–8 tuần một lần, ví dụ: thêm ý tưởng lệnh, thêm biểu tượng, cải thiện Smart wait.
