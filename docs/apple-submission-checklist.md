# Apple App Store Submission Checklist — Inbox Cleaner

This is the step-by-step path from an empty repository to an approved app on the App Store. Items are ordered roughly by when you need them. Check them off as you go.

---

## Phase 1 — Accounts and paperwork (can start today)

- [ ] **Enroll in the Apple Developer Program** — $99/year, at [developer.apple.com](https://developer.apple.com/programs/enroll/). Approval takes a day or two. Decide whether to enroll as an individual or a company (a company/LLC shows the business name in the App Store and separates liability, but requires a D-U-N-S number and takes longer).
- [ ] **Create a Google Cloud project** at [console.cloud.google.com](https://console.cloud.google.com) and enable the **Gmail API**. This is how the app will read and clean the user's inbox.
- [ ] **Write a privacy policy** and host it at a public URL (a simple page on a free site is fine). Apple requires the URL at submission, and Google requires it for API verification. It must say what data the app accesses (email), what it does with it, and that it isn't sold or shared.
- [ ] **Reserve the app name** in App Store Connect once the developer account is active. Names are first-come-first-served.

## Phase 2 — Google Gmail API verification (start early — this is the slowest step)

Reading, modifying, and deleting email uses Gmail **restricted scopes**. Google gates these heavily:

- [ ] Configure the **OAuth consent screen** with app name, logo, privacy policy URL, and the exact scopes needed. Request the *minimum* scopes:
  - `gmail.readonly` is NOT enough — cleaning requires `gmail.modify` (archive/label/trash). Avoid full `mail.google.com/` scope if possible.
- [ ] Submit for **Google OAuth verification** (brand + scope justification video).
- [ ] Complete the **CASA security assessment** (Cloud Application Security Assessment) — required annually for restricted-scope apps distributed to the public. Tier 2 self-scan is often accepted; budget a few weeks and possibly a few hundred dollars.
- [ ] Until verification completes, the app works in "testing" mode limited to 100 test users — enough for all of development and TestFlight.

## Phase 3 — Build the app

Recommended stack: **Swift + SwiftUI**, native iOS. Native apps have the smoothest App Review experience and the best mail-handling performance.

- [ ] Set up the Xcode project with a **bundle ID** (e.g. `com.yourname.inboxcleaner`) matching an App ID registered in the developer account.
- [ ] **Google Sign-In / Gmail OAuth flow** — use `ASWebAuthenticationSession` or Google's iOS SDK. Store tokens in the **Keychain**, never in plain files.
- [ ] Core features (in build order):
  1. Connect Gmail account
  2. Scan inbox → group by sender / category (promotions, newsletters, social)
  3. Bulk actions: archive, trash, unsubscribe (via `List-Unsubscribe` header when present)
  4. "Protected senders" list that bulk actions never touch
  5. Settings: disconnect account, wipe local data
- [ ] **Keep processing on-device.** If email content never leaves the phone (no backend server), the privacy story is dramatically simpler for both Apple and Google, and there's no server to build or secure.
- [ ] **Destructive-action safety:** always confirm before deleting; prefer archive over delete by default; support undo. App Review tests these flows.

## Phase 4 — Apple compliance requirements (the things reviewers reject apps for)

- [ ] **Sign in with Apple (Guideline 4.8):** if the app presents Google login as *the way to log into the app*, Apple requires an equivalent privacy-focused option (Sign in with Apple). **Recommended approach:** the app has no account system at all — the Google OAuth flow is framed as "Connect your Gmail," which is exempt because it's connecting a specific third-party service, not logging in.
- [ ] **Account deletion (Guideline 5.1.1(v)):** only applies if we create accounts. With the no-account design, we just need a "Disconnect & erase data" button.
- [ ] **Privacy manifest (`PrivacyInfo.xcprivacy`):** required in the app bundle. Declares data collected and "required-reason" API usage. Third-party SDKs (e.g. Google Sign-In) ship their own manifests — keep SDKs updated.
- [ ] **App Privacy labels** in App Store Connect: declare access to Contacts/Email content honestly. "Data not collected" is only claimable if nothing leaves the device — another reason to stay on-device.
- [ ] **Minimum functionality (Guideline 4.2):** the app must feel like a real app, not a web page in a wrapper. Native SwiftUI covers this.
- [ ] **Payments (Guideline 3.1.1):** if we charge (e.g. one-time unlock or subscription), it must use Apple In-App Purchase. Decide the pricing model *before* submission; free-at-launch is the fastest path to a first approval.
- [ ] **Permission prompt copy:** every system permission dialog needs a clear purpose string (e.g. notifications for "cleaning complete" alerts).

## Phase 5 — Test

- [ ] Create the app record in **App Store Connect** (name, bundle ID, SKU, primary category — likely *Productivity*).
- [ ] Upload a build via Xcode and distribute through **TestFlight**:
  - Internal testers (up to 100, instant) → you and your partner first.
  - External testers (up to 10,000, requires a lightweight beta review) once stable.
- [ ] Test the full journey on a real device: connect Gmail → scan → bulk clean → disconnect. Verify nothing is deleted without confirmation.
- [ ] Test with a **fresh Gmail account** the reviewer could replicate — and prepare a **demo account** (email + password) to give App Review, since they can't use a real personal inbox.

## Phase 6 — Submit for review

- [ ] **App icon** (1024×1024, no transparency) and **screenshots** for required device sizes (6.9" and 6.5" iPhone at minimum; iPad if we support it).
- [ ] **App description, subtitle, keywords** — no mention of other platforms, no unverifiable claims ("#1 inbox cleaner").
- [ ] **Age rating** questionnaire (this app should land at 4+).
- [ ] **App Review notes:** explain what the app does, include the demo Gmail account credentials, and note that email processing happens on-device. Good review notes prevent most rejections.
- [ ] Submit. First reviews typically take **24–48 hours**. Rejections are normal for a first app — Apple tells you the guideline number, you fix and resubmit.

## Phase 7 — After approval

- [ ] Set up **App Store Connect users** so both partners have access.
- [ ] Watch crash reports (Xcode Organizer) and reviews.
- [ ] Renew yearly: Apple Developer membership ($99) and Google CASA assessment.

---

## Cost summary

| Item | Cost | When |
|------|------|------|
| Apple Developer Program | $99/year | Phase 1 |
| Google CASA security assessment | ~$0–600/year (tier-dependent) | Phase 2 |
| Privacy policy hosting | ~$0 | Phase 1 |
| Mac with Xcode (required to build/submit) | already have / one-time | Phase 3 |

## Realistic timeline

- Phases 1–2 paperwork: start now; Google verification runs in the background (weeks).
- Phase 3 build: the long pole — a focused MVP (connect, scan, bulk archive/unsubscribe) is a few weeks of evenings, not months, if scope stays tight.
- Phases 5–6: 1–2 weeks of testing plus 1–3 days of Apple review.
