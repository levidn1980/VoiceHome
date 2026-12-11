import Foundation

/// App Store pages of the speaker makers' own apps (used only as "learn more" links).
enum ExternalApps {
    static let googleHomeStore = URL(string: "https://apps.apple.com/app/google-home/id680819774")!
    static let alexaStore = URL(string: "https://apps.apple.com/app/amazon-alexa/id944011620")!
}

/// Your own web pages, required by the App Store.
/// After turning on GitHub Pages (see README), replace YOUR-GITHUB-USERNAME.
enum AppLinks {
    static let privacy = URL(string: "https://YOUR-GITHUB-USERNAME.github.io/VoiceHome/privacy.html")!
    static let support = URL(string: "https://YOUR-GITHUB-USERNAME.github.io/VoiceHome/support.html")!
}
