import Foundation

/// Gmail's category tabs, used to bucket senders in the overview screen.
enum MailCategory: String, CaseIterable, Identifiable, Hashable {
    case promotions
    case social
    case updates
    case forums
    case primary

    var id: String { rawValue }

    var title: String {
        switch self {
        case .promotions: return "Promotions"
        case .social: return "Social"
        case .updates: return "Updates"
        case .forums: return "Forums"
        case .primary: return "Everything Else"
        }
    }

    var symbolName: String {
        switch self {
        case .promotions: return "tag"
        case .social: return "person.2"
        case .updates: return "bell"
        case .forums: return "bubble.left.and.bubble.right"
        case .primary: return "tray"
        }
    }

    static func from(labelIDs: [String]) -> MailCategory {
        if labelIDs.contains("CATEGORY_PROMOTIONS") { return .promotions }
        if labelIDs.contains("CATEGORY_SOCIAL") { return .social }
        if labelIDs.contains("CATEGORY_UPDATES") { return .updates }
        if labelIDs.contains("CATEGORY_FORUMS") { return .forums }
        return .primary
    }
}

/// The metadata the scanner needs from one message — headers only, never the body.
struct MessageMeta: Hashable {
    let id: String
    let senderName: String
    let senderEmail: String
    let subject: String
    let date: Date
    let labelIDs: [String]
    let unsubscribeURL: URL?
}

/// All messages from one sender, the unit users act on (archive/trash/unsubscribe).
struct SenderGroup: Identifiable, Hashable {
    let senderEmail: String
    var senderName: String
    var messageIDs: [String]
    var category: MailCategory
    var latestSubject: String
    var latestDate: Date
    var unsubscribeURL: URL?

    var id: String { senderEmail }
    var messageCount: Int { messageIDs.count }
}
