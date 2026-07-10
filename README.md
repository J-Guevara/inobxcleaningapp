# Inbox Cleaner

An iOS app that helps people take back control of a messy email inbox. Instead of scrolling and deleting one message at a time, the app scans your inbox, groups the clutter, and lets you clean it up in a few taps.

> **Current status:** working MVP scaffold. The repository contains a complete native iOS app (Swift/SwiftUI, Xcode project) implementing connect → scan → bulk clean. To build and run it on a Mac, follow **[docs/SETUP.md](docs/SETUP.md)**. The road to the App Store is in [docs/apple-submission-checklist.md](docs/apple-submission-checklist.md).

## What the app does

1. **Connect your email** — the user signs in to their email account (Gmail first; Outlook/iCloud can come later). The app only asks for the permissions it actually needs.
2. **Scan and group the clutter** — the app looks through the inbox and sorts messages into buckets: newsletters, promotions, social notifications, old unread mail, and senders that email you the most.
3. **Clean up in bulk** — with one tap per group, the user can:
   - **Unsubscribe** from newsletters and marketing lists
   - **Delete or archive** hundreds of old messages at once
   - **Keep** senders they care about so they're never touched
4. **Stay clean** — optional rules keep the inbox tidy going forward (e.g. "always archive promotions older than 30 days").

## Why people would use it

- The average inbox has thousands of unread promotional emails.
- Unsubscribing manually means opening every email and hunting for a tiny link.
- Built-in mail apps don't offer "clean up everything from this sender" in one tap.

## How we plan to build it (high level)

| Step | What happens | Owner / tool |
|------|--------------|--------------|
| 1. Design | Sketch the 4–5 core screens (connect, scan results, clean-up, settings) | Figma or paper |
| 2. Apple accounts | Enroll in the Apple Developer Program ($99/year) | developer.apple.com |
| 3. Google API access | Register the app in Google Cloud Console for Gmail access and pass Google's verification for restricted scopes | console.cloud.google.com |
| 4. Build the app | Native iOS app in Swift/SwiftUI (Apple's preferred stack, easiest to get approved) | Xcode |
| 5. Privacy work | Privacy policy, in-app account deletion, App Privacy labels, privacy manifest | see checklist |
| 6. Test | Internal testing via TestFlight with friends/family | App Store Connect |
| 7. Submit | Screenshots, description, review notes, submit for App Review | App Store Connect |

The detailed, check-off-able version of this list lives in **[docs/apple-submission-checklist.md](docs/apple-submission-checklist.md)**.

## The biggest approval risks (read this first)

Apple and Google both have rules that will sink an email-cleaning app if ignored. These are the four that matter most:

1. **Google's Gmail rules are stricter than Apple's.** Reading and deleting a user's email uses Gmail "restricted scopes." Google requires app verification and, in most cases, an annual third-party security assessment (CASA) before the app can go public. Budget time and money for this.
2. **Sign in with Apple.** If the app offers "Sign in with Google," Apple requires us to also offer Sign in with Apple (App Review Guideline 4.8) — or structure the Google login purely as connecting a mail account, not as the app's login.
3. **Account deletion.** If users create an account, the app must let them delete it from inside the app (Guideline 5.1.1). Simplest fix: don't create accounts at all — keep everything on-device.
4. **Subscriptions must use Apple's In-App Purchase.** If we charge for the app, payment has to go through Apple (they take 15–30%). No linking out to a website to pay.
