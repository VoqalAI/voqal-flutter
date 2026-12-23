## 2.3.7

Bundles native **iOS 2.3.7** + **Android 2.3.7**. A drop-in over 2.3.6: change `ref: 2.3.6`
to `ref: 2.3.7`, run `flutter pub upgrade voqal_flutter` and rebuild. Nothing changes until you
set one of the new handlers. The SDK version header now reads `flutter-2.3.7/ios-2.3.7` or
`flutter-2.3.7/android-2.3.7`.

**Open listings and matches in your app.** Contacting a seller or managing a match happens in
your app, so the assistant can now hand the user over to it.

**Added**

- `Voqal.onListingTapped` (iOS and Android): called with the listing id when the user taps a
  marketplace listing: a search result, one of their own listings, or the details card and its
  "Open" button. While it is null, listings behave exactly as in 2.3.6.
- `Voqal.onOpenMatchTapped` (iOS and Android): adds an "Open in app" button (English and
  Arabic) under the receipt of a joined or created open match, and is called with the match id
  when it is tapped. The button shows only while the handler is set and the receipt names a
  match. For a newly created match the id is currently the booking id that created it.
- `VoqalConfig.dismissOnOpenInApp` (default `true`): the assistant closes before either handler
  runs, like `dismissOnAddFunds`.

Both handlers are read each time the assistant opens, so set them before `present()`.

## 2.3.6

Bundles native **iOS 2.3.6** + **Android 2.3.6**. A drop-in over 2.3.5: change `ref: 2.3.5`
to `ref: 2.3.6`, run `flutter pub upgrade voqal_flutter` and rebuild. Nothing in the existing API
changes. The SDK version header now reads `flutter-2.3.6/ios-2.3.6` or
`flutter-2.3.6/android-2.3.6`.

**Answers read better.** Answers can now have paragraphs, bullet points, numbered steps and
bold words, instead of one block of text.

**New cards: open matches and marketplace listings.** The assistant can show them when your
assistant's tools return them. There is nothing to set up in your app.

All three are drawn by the native SDKs, and the engine sends them only to apps on 2.3.6 or
later. Apps on 2.3.5 keep getting plain answers and the cards they already know.

**Added**

- `VoqalConfig.allowedLinkSchemes` (iOS and Android): schemes a marketplace card may
  open besides `https`, such as your app's own deep link. Empty by default, so only https
  links open; any other link does nothing and is logged.

**Changed**

- Names that mix Latin letters and digits stay in order inside Arabic text.
- Phone numbers in answers are tappable only when they plainly are phone numbers.
- Confirming an open match never calls `Voqal.onBookingConfirmed`, even in host booking
  mode: Voqal completes it.

## 2.3.5

Bundles native **iOS 2.3.5** + **Android 2.3.5**. A drop-in over 2.3.4: change `ref: 2.3.4`
to `ref: 2.3.5`, run `flutter pub upgrade voqal_flutter` and rebuild. Nothing in the existing API changes. The
SDK version header now reads `flutter-2.3.5/ios-2.3.5` or `flutter-2.3.5/android-2.3.5`.

**Lists fold to the user's choice.** Tapping a row answers at once with a check mark and a
light haptic, and the other rows fold away. **Change** brings them back once the answer has
arrived. Extra taps do nothing.

**Rate this conversation.** A small link can appear under an answer, with stars, a few reasons
and a note. It is off until it is switched on for your assistant.

**Changed**

- Pictures arrive together with their card instead of popping in later.
- When a newer booking card arrives, the older one for the same action is switched off, so
  nobody books twice by accident.
- The assistant opens once, however often your app calls `present`. If another user has signed
  in, the open one is closed first.
- A message that fails says so in the conversation's language, and says when the connection is
  the problem. After a booking that may have gone through, the user is asked to check their
  bookings instead of trying again.
- No line of text rests cut in half under the header, also while the keyboard is open.
- If the user has refused the microphone, holding to speak now says so and suggests typing.
- Closing the assistant while holding to speak no longer sends what was said so far.

**Recommended:** send a stable `user_id` in `metadataJson`, for example
`'{"user_id":"12345"}'`. Without it, a refreshed token can look like another user, and the
conversation starts again. The SDK now logs a warning when that happens.

## 2.3.4

Bundles native **iOS 2.3.4** + **Android 2.3.3**. A drop-in over 2.3.3: change `ref: 2.3.3`
to `ref: 2.3.4`, run `flutter pub get` and rebuild. Nothing in the existing API changes. The
SDK version header now reads `flutter-2.3.4/ios-2.3.4` or `flutter-2.3.4/android-2.3.3`.

**`VoqalPeekButton` makes an entrance.** The moment the button is on screen, the ball shoots
up and jumps for about three seconds, like a hello, instead of waiting first. It does so
again when the user returns after a minute or more away. With reduced motion on, it stays a
still icon.

**Fixed on iOS 26:** the assistant opened as a smaller floating card, with gaps at the sides
and bottom, when a native screen was already open over your app, or a native app had
presented your Flutter screen. It now reaches the edges there too. Opened from your Flutter
pages it looks the same as before.

Android is unchanged.

## 2.3.3

Bundles native **iOS 2.3.3** + **Android 2.3.3**. A drop-in over 2.3.2: change
`ref: "2.3.2"` to `ref: "2.3.3"` and rebuild. Nothing in the existing API changes, and your
app has nothing to configure. The SDK version header now reads `flutter-2.3.3/ios-2.3.3` or
`flutter-2.3.3/android-2.3.3`.

**New and optional: `VoqalPeekButton`**, an animated button for opening the assistant. Apps
that don't use it are unaffected. See "An animated button" in the README.

**Android now has the same look as iOS.** 2.3.2 brought all of this to iOS only:

* **Lists can show pictures.** When the assistant sends pictures with a list, each choice
  becomes its own button with its photo or logo. A choice without a picture, or whose
  picture can't be loaded, shows the standard picture your assistant is set up with, or a
  plain tile with a photo symbol. Lists without pictures look as before.
* **Bookings are confirmed on a ticket** with the place, time, deposit and total, and an
  optional photo. Every other confirmation keeps its card, and the booking callbacks work
  as before.
* **Voice notes stop at 30 seconds** and are sent as usual; the last five seconds count
  down, in English or Arabic.
* **The label under the wave changes while the user waits** ("On it…", "Thinking…",
  "Still on it…") instead of staying the same.
* **Easier to read.** Small text has stronger contrast, long titles wrap to two lines, and
  times and prices no longer break across lines. The user's words line up with the answer,
  and a question is no longer written twice.
* **Arabic cards read from the right**, following the conversation's direction.

**Also fixed on Android:**

* An answer that came without suggestions could fail instead of showing its cards.
* One unreadable optional detail, such as a picture, could hide a whole answer. Now only
  that detail is left out.
* A failed voice request could show technical error text. It now shows a short, polite
  message.
* The end of a long voice answer, or its cards, could be lost while the screen was busy.
* When the assistant can't answer a typed message, its own explanation is now shown.
* In an Arabic line with two numbers, such as a start and end time, the digits of the
  second number could appear in the wrong order.

iOS is the same as in 2.3.2, renumbered so every Voqal SDK has one version.

## 2.3.2

Bundles native **iOS 2.3.2** with **Android 2.3.1**. A drop-in over 2.3.1: change
`ref: "2.3.1"` to `ref: "2.3.2"` and rebuild. No API changes, and your app has nothing to
configure. Everything below is on **iOS only** for now; Android behaves exactly as in 2.3.1.
The SDK version header now reads `flutter-2.3.2/ios-2.3.2` or `flutter-2.3.2/android-2.3.1`.

* **Lists can show pictures.** When the assistant sends pictures with a list, each choice
  becomes its own button with its photo or logo. A choice without a picture, or whose
  picture can't be loaded, shows the standard picture your assistant is set up with, or a
  plain tile with a photo symbol. Lists without pictures look as before.
* **Bookings are confirmed on a ticket.** A booking confirmation shows the place, time,
  deposit and total on one ticket, with an optional photo. Every other confirmation keeps
  its card, and the booking callbacks work as before.
* **Voice notes stop at 30 seconds** and are sent as usual; the last five seconds count
  down, in English or Arabic.
* **The sheet stays edge to edge while the user types** on iOS 26.
* **The label under the wave changes while the user waits** ("On it…", "Thinking…",
  "Still on it…") instead of staying the same.
* **Easier to read.** Small text has stronger contrast, long titles wrap to two lines, and
  times and prices no longer break across lines. The user's words line up with the answer,
  and a question is no longer written twice.
* **Arabic cards read from the right**, following the conversation's direction.

## 2.3.1

Bundles native **iOS 2.3.1** + **Android 2.3.1**. A drop-in over 2.3.0: change
`ref: "2.3.0"` to `ref: "2.3.1"` and rebuild. No API changes.
The SDK version header now reads `flutter-2.3.1/ios-2.3.1` or `flutter-2.3.1/android-2.3.1`.

* **The answer scrolls into view on its own.** While the assistant answers, the
  conversation now follows the newest text down, and when a list or card arrives it
  stops at the card's top, so a long list starts at its first row. Scrolling up stops
  the following until the next answer, or until the user scrolls back to the bottom; it
  never fights the user's finger. It works in Arabic, with the keyboard up and in voice
  mode, and jumps instead of animating when the system asks for reduced motion. Your app
  has nothing to configure.

## 2.3.0

Bundles native **iOS 2.3.0** + **Android 2.3.0**. A drop-in over 2.2.0: change
`ref: "2.2.0"` to `ref: "2.3.0"` and rebuild. Nothing you already call changes;
the only new API is the optional user location below.

* **User location.** Your app can share where the user is, so the assistant can
  answer "near me" questions. Pass a `VoqalLocation` (latitude and longitude, plus
  an optional accuracy, label, address and place ids) as
  `VoqalConfig.userLocation`, or call `voqal.setUserLocation(...)` at any time; it
  applies from the next turn, even with the assistant open. Call
  `voqal.clearUserLocation()` on sign-out or when permission is revoked. Your app
  owns the permission prompt and the capture: Voqal never asks for permission,
  never reads the location itself and stores nothing on the device. An invalid
  location (see `VoqalLocation.isValid`) is not sent and clears the previous one.

* **Powered by Voqal.** A small "Powered by Voqal" pill now sits at the foot of the
  voice dock, under the listening state. Tapping it opens voqal.ai, and it is guarded
  against accidental taps. It scales with large text up to a cap and is read as a
  link by screen readers. It hides while the user is typing. On Android the dock is
  about 18dp taller in voice mode to make room for it. Your app has nothing to
  configure.
* **Question widget.** The assistant can ask one clarifying question (for
  example "Did you mean New Cairo?") as a card of 2 to 6 tappable answers, instead of
  making the user type the answer. A tap sends that answer as the user's next turn,
  and the card collapses to show it. "Type another answer" opens the keyboard, and
  "Change" re-opens the latest card. The card follows the assistant's language
  (mirrored in Arabic) and supports VoiceOver/TalkBack and large text. Your app has
  nothing to handle: like every widget, it is drawn by the native SDK.
* **Arabic time ranges read in the right order.** A range such as
  "٩:٠٠ – ١٠:٣٠ م" in list, `action_list` and question rows could show its end
  before its start. Numbers and ranges are now kept left to right inside Arabic
  text. English rows look exactly as in 2.2.0.
* **One tap, one turn.** Tapping a question answer or an `action_list` row while
  the assistant is still speaking can no longer start two turns.
* **Follow-up suggestions underline every line.** A suggestion that wraps onto
  several lines is underlined on each line, like ordinary link text, and tapping
  anywhere on its text sends it (iOS), with TalkBack reading it as one button
  (Android).
* The SDK version header now reads `flutter-2.3.0/ios-2.3.0` or
  `flutter-2.3.0/android-2.3.0`.
* Booking (`bookingMode`, `onBookingConfirmed`, `onAddFundsTapped`, `onError`),
  forwarded headers and every 2.2.0 widget behave exactly as in 2.2.0.

## 2.2.0

Bundles native **iOS 2.2.0** + **Android 2.2.0**. Booking confirmations can now
be completed by your app, and a short wallet gets an Add-funds button.

* **`VoqalConfig.bookingMode`**: `server` (default, unchanged from 2.1.0) or
  `host`. In host mode, tapping **Confirm** on a booking card calls
  **`Voqal.onBookingConfirmed`** with a `VoqalBookingDetails` (venue, court,
  provider/space/area ids, venue-local date and times, duration, price/deposit/currency).
  Your handler books it and returns a `VoqalBookingResult` (success/failed, message,
  code, reference). Voqal reports it to the assistant, so the conversation continues
  with the outcome. The handler is **required** in host mode, and Voqal never books
  it for you: `null` or no handler is reported as failed (`host_no_result`), a throw
  as failed (`host_error`), and a timeout (`hostActionTimeoutSeconds`, default 300)
  as unknown (`host_timeout`), and the assistant asks the user to check their
  bookings. Voqal stops waiting after the timeout and ignores a late result.
  `VoqalBookingDetails.confirmId` identifies the card (single-use); use it as your
  booking API's idempotency key so a retry never books twice.
* **Add-funds card.** When Voqal books a booking server-side and the wallet is short,
  the assistant shows the amount due and a button titled by
  `VoqalConfig.addFundsButtonTitle` (English + Arabic). Tapping it calls
  **`Voqal.onAddFundsTapped(amount, currency)`**. With `dismissOnAddFunds` (default
  true) the assistant closes first, so the screen you open stays in front.
* **`Voqal.onError`.** A Dart error callback carrying a `VoqalError`:
  `outcomeReport` when your booking result couldn't be recorded by Voqal (with
  `outcomeStatus`, `code` and `confirmId`, so you can reconcile), `bookingHandler`
  when `onBookingConfirmed` threw, and `sdk` for other SDK errors (type name
  only). Errors carry no user data.
* **SDK version reporting.** Every request now carries `X-Voqal-SDK-Version`
  (`flutter-2.2.0/ios-2.2.0` or `flutter-2.2.0/android-2.2.0`), `X-Voqal-Platform:
  flutter` and `X-Voqal-App-Version`, so Voqal can see which build each app runs.
* **Behaviour change: forwarded headers now arrive under their own name.** Since
  2.0.0 the plugin prefixed `forwardedHeaders` with `X-Voqal-Forward-` and the native
  SDK prefixed them again, so your backend received `X-Voqal-Forward-<name>` instead of
  the documented `<name>`. 2.2.0 prefixes once: an `X-Tenant-Id` you return now reaches
  your backend as `X-Tenant-Id`. **If your backend compensated for the bug by reading
  `X-Voqal-Forward-<name>`, switch it to `<name>` when you upgrade.**
  `VoqalForwardedHeaders.filtered()` is new; `namespaced()` still returns the wire form.
* **Opt-in and drop-in.** Apart from the forwarded-header fix above, with no booking
  options set 2.2.0 behaves exactly like 2.1.0 (every 2.1.0 widget, including the tappable `action_list`, is carried over).
* Android plugin: fixes a unit test that failed since 1.5.0 (the plugin could not be
  constructed off-device).

## 2.1.0

Bundles native **iOS 2.1.0** + **Android 2.1.0** — the tappable `action_list` widget.

* **Tappable option lists.** The agent can now answer with a list whose rows are
  tap targets: tapping a row sends that row's utterance as your next message, so a
  user picks an offered option ("here are the free slots") instead of retyping it.
  Rows render exactly like the existing `list` widget plus a trailing chevron and
  press feedback. Taps route through the same guarded path as the suggestion chips,
  so they are inert while a turn is in flight, count as a text turn (no speech), and
  stay live in scroll-back.
* **No Flutter API change and no app code to write.** The plugin is a wrapper — the
  native SDK owns every pixel and decodes the render spec itself — so this is a
  version bump only. `VoqalConfig`, `Voqal`, and the method channel are unchanged;
  2.1.0 is a drop-in over 2.0.1.
* **Android also starts reporting `meta.platform` on every turn.** The native Android
  2.1.0 artifact carries one fix beyond the widget: Android turns previously reached the
  engine with no channel set, so those conversations were not attributable on the Voqal
  dashboard. Nothing in your app changes — but Android conversations that were invisible
  will start appearing. iOS already reported this.
* The widget is additive on the wire: apps still on 2.0.x decode an unknown kind and
  leave it unrendered, so the engine can emit `action_list` without gating on the
  installed SDK version.

## 2.0.1

Routes to the self-serve engine.

* The baked engine URL is now `https://api.voqal.ai/v3`, the deployment that
  serves assistants configured in the Voqal dashboard. 2.0.0 pointed at `/v2`,
  which predates self-serve, so a dashboard-published assistant's publishable
  key resolved against the wrong deployment. No API changes — drop-in over 2.0.0.
* Native SDKs bumped to iOS 2.0.1 (vendored) and `ai.voqal:voqal-sdk:2.0.1`.

## 2.0.0

Header passthrough — send your own headers straight through Voqal to your backend.

* **`VoqalConfig.forwardedHeaders`.** An optional provider — `Map<String, String>
  Function()?` — of developer headers to forward to your own backend on every
  turn-serving request. Return a fresh map each call; it is read live, so a
  rotating value (e.g. a short-lived `Authorization`) always sends its current
  value. Each entry reaches the engine namespaced as `X-Voqal-Forward-<name>`, and
  the engine strips the prefix and forwards it to your tenant's backend(s) — zero
  dashboard configuration. Reserved Voqal control headers (`X-Token`,
  `X-Voqal-Key`, `X-Request-Id`, `X-Client-Metadata`, `Content-Type`, `Accept`)
  are dropped if supplied so they can never override the SDK's own headers, while
  `Authorization` is forwarded; at most 32 headers are sent. Opt-in and fully
  backward compatible — integrations that set no provider are unaffected and issue
  no extra native traffic. Ships the send side of the cross-platform SDK 2.0.0
  header-passthrough protocol, matching iOS, Android, and React Native.

## 1.5.2

Bundles native **Android 1.5.2** (iOS unchanged at 1.5.0 — not affected).

* **Fix: Android conversation history.** The Android SDK never attached prior turns
  to a request, so the agent could forget earlier questions/answers whenever the
  engine's stored session history wasn't available (session rotation, DB fallback).
  Android now threads history on every text turn exactly like iOS always has.
  All Android versions up to 1.5.1 carry the latent bug — upgrading is recommended.

## 1.5.0

Bundles native VoqalSDK **iOS 1.5.0** + **Android 1.5.0**.

* **Optional action button.** An accent-colored call-to-action button can be shown to the
  right of the voice wave. Enable it with `VoqalConfig(actionButtonEnabled: true)` (optionally
  `actionButtonIcon` / `actionButtonDismissOnTap`), then set `voqal.onActionButtonTapped` to
  navigate from your Flutter app (e.g. `Navigator.push` to a checkout page). The SDK owns the
  button; your app owns the route. Adds the plugin's first native→Dart callback. Opt-in and
  fully backward compatible — existing integrations are unaffected.

## 1.4.0

Security fix — bundles native VoqalSDK **iOS 1.4.0** + **Android 1.4.0**.

* **Cross-account chat-history leak fixed.** The assistant now auto-detects when the
  signed-in account changes (from the token's identity) and wipes the retained
  conversation + starts a fresh session, so one user's chat can never appear for the
  next user after a logout/login. No app code change required — just this version bump.
  A refresh of the *same* account's token does not reset the chat.

## 1.3.6

Compatibility patch — no native SDK or public Dart API changes.

* Lowered the Dart SDK floor to `>=3.9.0` (was `^3.12.2`) so the plugin resolves on
  Flutter 3.35.x (Dart 3.9.2) through 3.44.x (Dart 3.12.2).
* Realigned the Android/Gradle toolchain (host-driven AGP/Kotlin, `compileSdk 35`) so the
  plugin builds under Flutter 3.35.7's Gradle 8.x as well as newer Flutter's Gradle 9.

## 1.3.5

Bundles native VoqalSDK **Android 1.3.5** + **iOS 1.3.3**.

* Android → voqal-sdk 1.3.5: copyable payment-link card, home-page balance card (mode=home),
  soft rounded card shadows (incl. under Confirm press / dimmed), configurable sheet height,
  single-font support, CTA icons.
* iOS → VoqalSDK 1.3.3: `VoqalTheme.font` now takes a UIFont (was `fontName`); light-mode card
  shadow corner fix. The Flutter `fontName` config string is mapped to a UIFont internally, so
  the Dart API is unchanged.

## 1.3.2

* Fix intermittent RTL layout on English messages (stray Arabic ؟ from STT).

## 1.3.1

* Multiple next-step suggestion pills under answers (via VoqalSDK 1.3.1).

## 0.0.1

- Initial thin Flutter bridge over the native Voqal iOS and Android SDKs.
- Public API: `Voqal.setup`, `setCredentials`, `prewarm`, `present`.
- iOS: vendored `VoqalSDK.xcframework`, minimum iOS 16.
- Android: depends on `ai.voqal:voqal-sdk`, minSdk 28 (distribution to be finalized).
- Security: push-credential model; no token logging, persistence, or read-back.