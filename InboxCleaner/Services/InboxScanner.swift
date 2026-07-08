import Foundation

/// Turns a pile of message metadata into per-sender groups, the unit the UI
/// presents for bulk cleanup.
enum InboxScanner {
    static func group(messages: [MessageMeta], protectedSenders: Set<String>) -> [SenderGroup] {
        var bySender: [String: SenderGroup] = [:]

        for message in messages {
            guard !protectedSenders.contains(message.senderEmail) else { continue }

            if var existing = bySender[message.senderEmail] {
                existing.messageIDs.append(message.id)
                if message.date > existing.latestDate {
                    existing.latestDate = message.date
                    existing.latestSubject = message.subject
                    existing.senderName = message.senderName
                }
                if existing.unsubscribeURL == nil {
                    existing.unsubscribeURL = message.unsubscribeURL
                }
                bySender[message.senderEmail] = existing
            } else {
                bySender[message.senderEmail] = SenderGroup(
                    senderEmail: message.senderEmail,
                    senderName: message.senderName,
                    messageIDs: [message.id],
                    category: MailCategory.from(labelIDs: message.labelIDs),
                    latestSubject: message.subject,
                    latestDate: message.date,
                    unsubscribeURL: message.unsubscribeURL
                )
            }
        }

        // Biggest offenders first — that's what users want to clean.
        return bySender.values.sorted {
            ($0.messageCount, $0.latestDate.timeIntervalSince1970)
                > ($1.messageCount, $1.latestDate.timeIntervalSince1970)
        }
    }
}
