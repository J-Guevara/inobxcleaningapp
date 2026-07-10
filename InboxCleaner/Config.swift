import Foundation

/// App-wide configuration.
///
/// Before the app can talk to Gmail you must create an **iOS OAuth client** in
/// Google Cloud Console and paste its client ID below. Full walkthrough:
/// docs/SETUP.md in the repository root.
enum GoogleOAuthConfig {
    /// Replace with your real iOS client ID from Google Cloud Console.
    /// It looks like "1234567890-abc123.apps.googleusercontent.com".
    static let clientID = "REPLACE_ME.apps.googleusercontent.com"

    /// gmail.modify allows reading, labeling, archiving, and trashing mail,
    /// but NOT permanent deletion — the least-privilege scope that still
    /// supports every feature in the app. Google reviews scope choices
    /// during verification, so keep this minimal.
    static let scopes = ["https://www.googleapis.com/auth/gmail.modify"]

    /// Google iOS clients redirect to a reversed-client-ID custom scheme.
    /// ASWebAuthenticationSession intercepts this directly, so the scheme
    /// does not need to be declared in Info.plist.
    static var redirectScheme: String {
        let prefix = clientID.replacingOccurrences(of: ".apps.googleusercontent.com", with: "")
        return "com.googleusercontent.apps." + prefix
    }

    static var redirectURI: String { redirectScheme + ":/oauth2redirect" }
}

enum AppConfig {
    /// How many of the most recent inbox messages a scan examines.
    /// Kept modest for the MVP so a scan finishes in a few seconds.
    static let scanLimit = 500

    /// Public privacy policy shown in Settings. Required by both Apple and
    /// Google — replace with your hosted URL before submission.
    static let privacyPolicyURL = URL(string: "https://example.com/inbox-cleaner/privacy")!
}
