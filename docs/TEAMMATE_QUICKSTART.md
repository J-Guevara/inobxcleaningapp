# Teammate Quickstart — Inbox Cleaner

A short guide for anyone joining the project. For the full walkthrough with screenshots-level detail, see [SETUP.md](SETUP.md); for the App Store roadmap, see [apple-submission-checklist.md](apple-submission-checklist.md).

## The 60-second version (copy-paste friendly)

> Hey! Here's how to get our Inbox Cleaner app running:
>
> 1. Repo: https://github.com/J-Guevara/inobxcleaningapp — clone it (branch: `claude/inbox-cleaner-apple-ready-w9zmkk` until PR #1 merges)
> 2. You need a Mac with Xcode 16+ (free on the Mac App Store)
> 3. Open `InboxCleaner.xcodeproj`
> 4. Ask me for the Google client ID and paste it into `InboxCleaner/Config.swift` (replaces "REPLACE_ME")
> 5. In Xcode: select the InboxCleaner target → Signing & Capabilities → set Team to your Apple ID, and I'll tell you the bundle ID to use
> 6. Also send me your Gmail address so I can add you as a test user in Google Cloud — sign-in won't work until I do
> 7. Press ⌘R to run on a simulator, tap "Connect your Gmail" (tap through Google's "unverified app" warning via Advanced — expected until we finish verification)
>
> The app scans your latest 500 inbox emails, groups them by sender, and lets you unsubscribe / archive / trash in bulk. Nothing is permanently deleted. Full setup doc is in docs/SETUP.md.

## What each person needs to share

| From the project owner | To the teammate |
|---|---|
| Google OAuth **client ID** | goes in `Config.swift` |
| **Bundle ID** registered with Google | goes in Xcode Signing & Capabilities |
| Add teammate's Gmail as a **test user** | in Google Cloud Console → OAuth consent screen |
| GitHub repo **access** (collaborator invite) | github.com repo → Settings → Collaborators |

Do NOT text secrets beyond the client ID — an iOS OAuth client has no secret, and the client ID alone is not sensitive, but never share refresh tokens or App Store Connect credentials over SMS.

## How we work on the code

1. **Branches:** `main` is the stable branch. Current work lives on `claude/inbox-cleaner-apple-ready-w9zmkk` (PR #1). Make new work on a fresh branch off `main` and open a PR.
2. **Secrets:** the iOS client ID is safe to commit, but keep anything with tokens or passwords out of the repo.
3. **Where things live:**
   - `Config.swift` — client ID, scan limit, privacy policy URL
   - `Services/` — OAuth, Gmail API calls, inbox grouping logic
   - `Views/` — the four SwiftUI screens (Connect, Overview, Sender Detail, Settings)
   - `AppModel.swift` — app state and the bulk actions
4. **Testing safely:** use a throwaway/test Gmail account when trying bulk actions. Trash is recoverable for 30 days and the app can't permanently delete, but don't experiment on your real inbox.

## Current TODO snapshot

- [ ] Build the project on a real Mac (first build may surface small compiler fixes — report errors on PR #1)
- [ ] Create the Google Cloud project + OAuth client, share client ID
- [ ] App icon (1024×1024) into `Assets.xcassets/AppIcon.appiconset`
- [ ] Write + host the privacy policy, update the URL in `Config.swift`
- [ ] Apple Developer Program enrollment ($99/yr) → TestFlight
- [ ] Start Google OAuth verification + CASA assessment (slowest step — see checklist doc)
