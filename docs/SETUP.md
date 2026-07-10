# Getting Inbox Cleaner running on your Mac

This guide takes you from cloning the repo to tapping "Connect your Gmail" on a simulator or real iPhone. Budget about 30–45 minutes the first time; almost all of it is one-time Google/Apple setup.

## What you need

- A Mac with **Xcode 16 or newer** (free from the Mac App Store)
- A free **Apple ID** (the $99 developer program is only needed later, for TestFlight and the App Store)
- A **Google account** to create the OAuth client (any Gmail account works)

## Step 1 — Create the Google OAuth client

The app talks to Gmail on the user's behalf, so Google needs to know about it.

1. Go to [console.cloud.google.com](https://console.cloud.google.com) and create a project (e.g. "Inbox Cleaner").
2. In **APIs & Services → Library**, search for **Gmail API** and click **Enable**.
3. In **APIs & Services → OAuth consent screen**:
   - User type: **External**, then fill in the app name and your email.
   - Scopes: add `https://www.googleapis.com/auth/gmail.modify`.
   - Add yourself (and your partner) under **Test users**. While the app is in "Testing" mode, only listed test users can sign in — that's fine for all of development.
4. In **APIs & Services → Credentials**, click **Create Credentials → OAuth client ID**:
   - Application type: **iOS**
   - Bundle ID: whatever you'll use in Xcode (see Step 3), e.g. `com.yourname.inboxcleaner`
5. Copy the **client ID** — it looks like `1234567890-abc123.apps.googleusercontent.com`.

## Step 2 — Put the client ID in the app

Open `InboxCleaner/Config.swift` and replace:

```swift
static let clientID = "REPLACE_ME.apps.googleusercontent.com"
```

with your real client ID. That's the only code change needed.

## Step 3 — Open and run in Xcode

1. Double-click `InboxCleaner.xcodeproj`.
2. Select the **InboxCleaner** target → **Signing & Capabilities**:
   - Set **Team** to your Apple ID (add it under Xcode → Settings → Accounts if it's not there).
   - Set the **Bundle Identifier** to the same value you gave Google in Step 1.
3. Pick a simulator (e.g. iPhone 16) or your own iPhone and press **Run** (⌘R).
4. Tap **Connect your Gmail**, sign in with a test-user account, and grant access. Google will warn that the app is unverified — that's expected until we complete verification; tap through via "Advanced".

## What the app does once connected

1. Scans the most recent 500 inbox messages (headers only — never bodies).
2. Groups them by sender and Gmail category (Promotions, Social, Updates…).
3. For each sender you can: **Unsubscribe** (when the mailing list supports it), **Archive all**, **Move all to Trash** (with confirmation; recoverable for 30 days), or **Protect** the sender so it's never touched.
4. Settings has **Disconnect & erase data**, which revokes the app's Google access and wipes everything locally.

## Project layout

```
InboxCleaner.xcodeproj      Xcode project (open this)
InboxCleaner/
  InboxCleanerApp.swift     App entry point
  Config.swift              ← paste your Google client ID here
  Models.swift              Message metadata, sender groups, categories
  AppModel.swift            App state + bulk actions
  Services/
    GoogleOAuth.swift       Sign-in with PKCE; tokens stored in the Keychain
    GmailAPI.swift          Gmail REST calls (list, metadata, batch modify)
    InboxScanner.swift      Groups messages by sender
    KeychainStore.swift     Secure token storage
  Views/                    SwiftUI screens (Connect, Overview, Detail, Settings)
  PrivacyInfo.xcprivacy     Apple-required privacy manifest
  Assets.xcassets           App icon + accent color (icon art still needed)
```

## Before App Store submission (quick reminders)

The full checklist is in [apple-submission-checklist.md](apple-submission-checklist.md). The code-adjacent items:

- Replace the placeholder **privacy policy URL** in `Config.swift` with a real hosted page.
- Add a real **1024×1024 app icon** to `Assets.xcassets/AppIcon.appiconset`.
- Submit the Google OAuth client for **verification + CASA assessment** so non-test-users can sign in.
- Create the app record in **App Store Connect** with the same bundle ID.
