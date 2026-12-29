import Foundation

/// Step-by-step setup help for devices in the Google Home / Nest family.
/// Short summaries of Google's own help pages; every guide links to the official page,
/// because Google changes its apps and steps over time.
struct SetupGuide: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let models: [String]
    let intro: String
    let steps: [String]
    let tips: [String]
    let officialURL: URL
    /// What to do in Voice Home afterwards, if anything.
    let voiceHomeTip: String?
}

struct SetupGuideGroup: Identifiable {
    let id: String
    let title: String
    let guides: [SetupGuide]
}

enum SetupGuides {
    /// Checks that solve most setup problems on iPhone, from Google's help pages.
    static let beforeYouStart: [String] = [
        "Install the latest Google Home app from the App Store and sign in with your Google Account.",
        "iPhone on iOS 17 or later, with Bluetooth turned on.",
        "In iPhone Settings → Privacy & Security, allow Google Home to use Location and Local Network.",
        "Use your main home Wi-Fi (2.4 GHz or 5 GHz), not a guest network. Work networks with WPA2-Enterprise won't work.",
        "Turn off VPN, iCloud Private Relay and mobile data during setup.",
        "If the device was used before, factory reset it first.",
    ]

    static let groups: [SetupGuideGroup] = [
        SetupGuideGroup(id: "speakers", title: "Speakers & displays", guides: [
            SetupGuide(
                id: "speaker",
                title: "Smart speakers & displays",
                symbol: "hifispeaker.2.fill",
                models: ["Google Home Speaker (2026)", "Nest Audio", "Nest Mini", "Home Mini", "Google Home", "Home Max",
                         "Nest Hub", "Nest Hub Max"],
                intro: "Speakers and displays are set up in the Google Home app in a few minutes.",
                steps: [
                    "Plug the speaker or display into a wall outlet and wait until it says it's ready.",
                    "Open the Google Home app and tap Add (+) at the top right, then Device. If a setup screen pops up by itself, tap Set up.",
                    "Scan the QR code on the device or its screen. If you can't, tap Use setup code, or Add a different way and search for your device.",
                    "Wait for \"Connected\", then follow the steps in the app: choose a room, join your Wi-Fi and pick your settings.",
                    "Optional: turn on Voice Match so the speaker knows your voice. You can do this later.",
                ],
                tips: [
                    "If the app can't find the speaker, move your iPhone closer and check Bluetooth and Local Network access.",
                    "If setup fails, try your router's 2.4 GHz network.",
                ],
                officialURL: URL(string: "https://support.google.com/googlenest/answer/7029485?co=GENIE.Platform%3DiOS")!,
                voiceHomeTip: "In Voice Home, open Settings and pick the assistant your speaker uses, so the right wake word is spoken. If the speaker only answers voices it knows, allow guest voices in the Google Home app."
            ),
        ]),
        SetupGuideGroup(id: "tv", title: "TV & streaming", guides: [
            SetupGuide(
                id: "tvstreamer",
                title: "Google TV Streamer & Chromecast with Google TV",
                symbol: "tv.fill",
                models: ["Google TV Streamer (4K)", "Chromecast with Google TV (4K / HD)", "Voice Remote"],
                intro: "You start on the TV screen and finish with the Google Home app on your iPhone.",
                steps: [
                    "Connect the device to your TV with HDMI and plug in its power adapter. Switch the TV to that HDMI input.",
                    "Pair the remote when the TV asks, then choose your language and region.",
                    "When the TV shows a QR code or asks you to use the Google Home app, open the app on your iPhone and tap Add (+) → Device.",
                    "Scan the code on the TV and follow the app until it says \"Setup here is finished\".",
                    "Finish the last steps on the TV with the remote: sign in, choose apps and set up remote control of your TV's volume and power.",
                ],
                tips: [
                    "No phone handy or stuck? On the remote, hold the Back button and choose to finish setup on the TV.",
                    "For 4K you need a TV that supports HDCP 2.2.",
                ],
                officialURL: URL(string: "https://support.google.com/chromecast/answer/15157762")!,
                voiceHomeTip: "With a speaker in the same home, you can set a default TV in the Google Home app and send TV commands from Voice Home's TV & Video ideas."
            ),
            SetupGuide(
                id: "chromecast",
                title: "Chromecast (3rd gen or older) & Chromecast Audio",
                symbol: "airplayvideo",
                models: ["Chromecast", "Chromecast Ultra", "Chromecast Audio"],
                intro: "These older models are set up entirely in the Google Home app.",
                steps: [
                    "Plug the Chromecast into the TV (or speaker for Chromecast Audio) and into power.",
                    "Open the Google Home app and tap Add (+) → Device.",
                    "Choose your home, pick the Chromecast the app finds and check the code shown on the TV matches.",
                    "Join your Wi-Fi and follow the remaining steps in the app.",
                ],
                tips: [
                    "If it fails, tap Try again. Still stuck? Factory reset the Chromecast and start over.",
                    "Chromecast (1st gen) no longer gets updates or support from Google.",
                ],
                officialURL: URL(string: "https://support.google.com/chromecast/answer/2998456")!,
                voiceHomeTip: nil
            ),
        ]),
        SetupGuideGroup(id: "wifi", title: "Wi-Fi", guides: [
            SetupGuide(
                id: "wifi",
                title: "Nest Wifi Pro, Nest Wifi & Google Wifi",
                symbol: "wifi.router.fill",
                models: ["Nest Wifi Pro", "Nest Wifi router & point", "Google Wifi"],
                intro: "Set up the router first, then add points to cover more of your home.",
                steps: [
                    "Make sure your modem is working and connected to the internet.",
                    "Connect an Ethernet cable from the modem to the router's WAN port, then plug the router into power.",
                    "Wait about 1–2 minutes until the light slowly pulses (blue on Nest Wifi Pro and Google Wifi, white on Nest Wifi).",
                    "Open the Google Home app, tap Add (+) → Device, choose your home and scan the QR code on the bottom of the router.",
                    "Follow the app to name your network and set a password.",
                    "To add a point, plug it in where you need coverage and add it the same way.",
                ],
                tips: [
                    "Nest Wifi Pro (Wi-Fi 6E) can't be mixed with Nest Wifi or Google Wifi in one mesh network.",
                    "Place points in open spots, not inside cabinets, about halfway between the router and the weak area.",
                ],
                officialURL: URL(string: "https://support.google.com/googlenest/answer/9548301")!,
                voiceHomeTip: nil
            ),
        ]),
        SetupGuideGroup(id: "security", title: "Cameras, doorbells & locks", guides: [
            SetupGuide(
                id: "camera",
                title: "Nest cameras",
                symbol: "video.fill",
                models: ["Nest Cam (battery)", "Nest Cam (wired)", "Nest Cam with Floodlight", "Nest Cam Indoor", "Nest Cam Outdoor"],
                intro: "Add the camera to the app before you mount it, because the QR code is on the back or bottom.",
                steps: [
                    "Battery models: charge the camera fully first.",
                    "Open the Google Home app and tap Add (+) → Device, then choose your home.",
                    "Pick your camera model when asked and scan the QR code on the camera (or tap Use setup code).",
                    "Join your Wi-Fi and follow the steps in the app.",
                    "Hold the camera where you want to mount it and check the live view and Wi-Fi signal there, then mount it.",
                ],
                tips: [
                    "Older models (Nest Cam IQ and the first Nest Cam Indoor/Outdoor) were set up in the Nest app. Google retires the Nest app on January 25, 2027, so check Google's help page for the current way.",
                    "Weak Wi-Fi at the door or garden? Move the router or add a Wifi point.",
                ],
                officialURL: URL(string: "https://support.google.com/googlenest/answer/9293657")!,
                voiceHomeTip: "With a Nest Hub nearby, a Voice Home button like \"show the front door camera\" can bring up the camera on the display."
            ),
            SetupGuide(
                id: "doorbell",
                title: "Nest doorbells",
                symbol: "bell.fill",
                models: ["Nest Doorbell (battery)", "Nest Doorbell (wired, 2nd & 3rd gen)"],
                intro: "Connect the doorbell to the app first, then install it at the door.",
                steps: [
                    "Battery model: charge it until the light is solid white.",
                    "Wired models: turn off power to your old doorbell at the circuit breaker before you remove it.",
                    "Open the Google Home app, tap Add (+) → Device and scan the QR code on the back of the doorbell.",
                    "Join your Wi-Fi, then follow the app's step-by-step installation.",
                    "Ring the doorbell to test it and check the live view.",
                ],
                tips: [
                    "A battery doorbell installed without wires can't ring your indoor chime. Use a Google speaker or display to announce visitors.",
                    "Your internet upload speed should be at least 2 Mbps for video.",
                ],
                officialURL: URL(string: "https://support.google.com/googlenest/answer/10732535")!,
                voiceHomeTip: nil
            ),
            SetupGuide(
                id: "lock",
                title: "Smart locks",
                symbol: "lock.fill",
                models: ["Yale Smart Lock with Matter", "Nest × Yale Lock"],
                intro: "Which steps you need depends on your lock model.",
                steps: [
                    "Yale Smart Lock with Matter: you need a Matter hub for Google Home and a Thread border router (for example a Nest Hub (2nd gen), Nest Hub Max or Nest Wifi Pro).",
                    "Install the lock on the door with the printed guide, then open the Google Home app and tap Add (+) → Device and scan the Matter code.",
                    "Nest × Yale Lock: set up a Nest Connect first. The lock talks to Wi-Fi through it.",
                    "After installing the Nest × Yale Lock, create a master passcode on the keypad, then add the lock in the app.",
                    "Test locking and unlocking from the app and from the keypad.",
                ],
                tips: [
                    "If the lock shows Offline, move the Nest Connect or hub closer to the door.",
                    "Always keep a physical key or working passcode in case the batteries run out.",
                ],
                officialURL: URL(string: "https://support.google.com/googlehome/answer/9210317")!,
                voiceHomeTip: nil
            ),
        ]),
        SetupGuideGroup(id: "climate", title: "Climate & safety", guides: [
            SetupGuide(
                id: "thermostat",
                title: "Nest thermostats",
                symbol: "thermometer.medium",
                models: ["Nest Learning Thermostat (4th gen)", "Nest Thermostat", "Nest Learning Thermostat (3rd gen)", "Nest Thermostat E"],
                intro: "The Google Home app checks compatibility and walks you through the wiring.",
                steps: [
                    "Before buying or installing, run Google's thermostat compatibility checker.",
                    "Get a screwdriver ready. Make sure your current heating and cooling works.",
                    "Open the Google Home app and tap Add (+) → Device. The app starts the installation guide.",
                    "Turn off power to the system at the circuit breaker, remove the old thermostat and photograph the wiring.",
                    "Connect the wires to the new base as the app shows, attach the display until it clicks, then turn the power back on.",
                    "Finish setup in the app: Wi-Fi, schedule and temperatures. The 4th gen also asks to set up its Temperature Sensor.",
                ],
                tips: [
                    "Installed by a professional? Just add the thermostat in the Google Home app so you don't change their settings.",
                    "Not sure about wiring? Ask a professional installer.",
                ],
                officialURL: URL(string: "https://support.google.com/googlenest/answer/10125150")!,
                voiceHomeTip: "Add buttons like \"set the thermostat to 22 degrees\" in Voice Home's Climate ideas or your rooms."
            ),
            SetupGuide(
                id: "protect",
                title: "Nest Protect (smoke & CO alarm)",
                symbol: "smoke.fill",
                models: ["Nest Protect (2nd gen)"],
                intro: "Nest Protect is no longer sold but is still supported. Add it to the app before you mount it.",
                steps: [
                    "Put the Protect on a table near your Wi-Fi router.",
                    "Add it in the app by scanning the QR code on the back. Google moved initial setup from the Nest app; check the official page for the current app to use.",
                    "Join your Wi-Fi and follow the app's steps.",
                    "Mount it on the ceiling or wall where the app suggests and run a Sound Check.",
                ],
                tips: [
                    "Even without the app, Nest Protect still sounds the alarm. The app adds phone alerts and silencing.",
                    "The Nest app retires on January 25, 2027. Your Protect is managed in the Google Home app after that.",
                ],
                officialURL: URL(string: "https://support.google.com/googlenest/answer/9247146")!,
                voiceHomeTip: nil
            ),
        ]),
    ]

    static var all: [SetupGuide] { groups.flatMap(\.guides) }

    static let helpCenter = URL(string: "https://support.google.com/googlehome")!
}
