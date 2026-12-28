import Foundation

/// App Store pages of the speaker makers' own apps (used only as "learn more" links).
enum ExternalApps {
    static let googleHomeStore = URL(string: "https://apps.apple.com/app/google-home/id680819774")!
    static let alexaStore = URL(string: "https://apps.apple.com/app/amazon-alexa/id944011620")!
}

/// Your own web pages, required by the App Store.
/// Served by GitHub Pages from the docs/ folder (see README).
enum AppLinks {
    static let privacy = URL(string: "https://levidn1980.github.io/VoiceHome/privacy.html")!
    static let support = URL(string: "https://levidn1980.github.io/VoiceHome/support.html")!
    /// Apple's standard licence agreement (EULA), used as the Terms of Use for subscriptions.
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}
