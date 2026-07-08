import AuthenticationServices
import CryptoKit
import Foundation
import UIKit

struct OAuthTokens: Codable {
    var accessToken: String
    var refreshToken: String?
    var expiresAt: Date

    /// Treat tokens as expired a minute early so an in-flight request
    /// never races the real expiry.
    var isExpired: Bool { Date() >= expiresAt.addingTimeInterval(-60) }
}

enum OAuthError: LocalizedError {
    case canceled
    case missingAuthorizationCode
    case notConnected
    case tokenEndpoint(status: Int)

    var errorDescription: String? {
        switch self {
        case .canceled:
            return "Sign-in was canceled."
        case .missingAuthorizationCode:
            return "Google did not return an authorization code."
        case .notConnected:
            return "No Gmail account is connected."
        case .tokenEndpoint(let status):
            return "Google sign-in failed (HTTP \(status)). Check the client ID in Config.swift."
        }
    }
}

/// Google OAuth 2.0 with PKCE via ASWebAuthenticationSession.
///
/// This is deliberately framed as "connect your Gmail account", not an app
/// login: the app has no account system of its own, which keeps it outside
/// Apple's Sign in with Apple requirement (Guideline 4.8) and the in-app
/// account-deletion requirement (5.1.1(v)).
@MainActor
final class GoogleOAuth: NSObject, ASWebAuthenticationPresentationContextProviding {
    private let keychain = KeychainStore(service: Bundle.main.bundleIdentifier ?? "InboxCleaner")
    private let tokenAccount = "google-oauth"
    private var activeSession: ASWebAuthenticationSession?

    private(set) var tokens: OAuthTokens?

    override init() {
        super.init()
        tokens = try? keychain.load(OAuthTokens.self, account: tokenAccount)
    }

    var isConnected: Bool { tokens != nil }

    // MARK: - Connect / disconnect

    func connect() async throws {
        let verifier = Self.randomURLSafeString(byteCount: 48)
        let challenge = Self.codeChallenge(for: verifier)

        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: GoogleOAuthConfig.clientID),
            URLQueryItem(name: "redirect_uri", value: GoogleOAuthConfig.redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: GoogleOAuthConfig.scopes.joined(separator: " ")),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
        ]

        let callbackURL = try await authenticate(url: components.url!)
        guard let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value
        else {
            throw OAuthError.missingAuthorizationCode
        }

        let newTokens = try await requestTokens(body: [
            "client_id": GoogleOAuthConfig.clientID,
            "code": code,
            "code_verifier": verifier,
            "grant_type": "authorization_code",
            "redirect_uri": GoogleOAuthConfig.redirectURI,
        ])
        tokens = newTokens
        try keychain.save(newTokens, account: tokenAccount)
    }

    /// Revokes the grant with Google (best effort) and erases local tokens.
    func disconnect() async {
        if let token = tokens?.refreshToken ?? tokens?.accessToken {
            var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/revoke")!)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = "token=\(token)".data(using: .utf8)
            _ = try? await URLSession.shared.data(for: request)
        }
        keychain.delete(account: tokenAccount)
        tokens = nil
    }

    // MARK: - Access tokens

    func validAccessToken() async throws -> String {
        guard let current = tokens else { throw OAuthError.notConnected }
        if !current.isExpired { return current.accessToken }
        guard let refreshToken = current.refreshToken else { throw OAuthError.notConnected }

        var refreshed = try await requestTokens(body: [
            "client_id": GoogleOAuthConfig.clientID,
            "refresh_token": refreshToken,
            "grant_type": "refresh_token",
        ])
        // Google omits the refresh token on refresh responses; keep the old one.
        if refreshed.refreshToken == nil { refreshed.refreshToken = refreshToken }
        tokens = refreshed
        try keychain.save(refreshed, account: tokenAccount)
        return refreshed.accessToken
    }

    // MARK: - Internals

    private func authenticate(url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: GoogleOAuthConfig.redirectScheme
            ) { callbackURL, error in
                if let callbackURL {
                    continuation.resume(returning: callbackURL)
                } else if let error = error as? ASWebAuthenticationSessionError,
                          error.code == .canceledLogin {
                    continuation.resume(throwing: OAuthError.canceled)
                } else {
                    continuation.resume(throwing: error ?? OAuthError.canceled)
                }
            }
            session.presentationContextProvider = self
            activeSession = session
            session.start()
        }
    }

    private struct TokenResponse: Decodable {
        let access_token: String
        let expires_in: Int
        let refresh_token: String?
    }

    private func requestTokens(body: [String: String]) async throws -> OAuthTokens {
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var components = URLComponents()
        components.queryItems = body.map { URLQueryItem(name: $0.key, value: $0.value) }
        request.httpBody = components.percentEncodedQuery?.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw OAuthError.tokenEndpoint(status: status) }

        let decoded = try JSONDecoder().decode(TokenResponse.self, from: data)
        return OAuthTokens(
            accessToken: decoded.access_token,
            refreshToken: decoded.refresh_token,
            expiresAt: Date().addingTimeInterval(TimeInterval(decoded.expires_in))
        )
    }

    private static func randomURLSafeString(byteCount: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        return Data(bytes).base64URLEncodedString()
    }

    private static func codeChallenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest).base64URLEncodedString()
    }

    // MARK: - ASWebAuthenticationPresentationContextProviding

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            UIApplication.shared.connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.keyWindow }
                .first ?? ASPresentationAnchor()
        }
    }
}

extension Data {
    func base64URLEncodedString() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
