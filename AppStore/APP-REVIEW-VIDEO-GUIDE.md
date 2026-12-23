# Physical iPhone Review Video

Device: iPhone xy / iPhone 15 Pro
OS: latest installed iOS
App build: the submitted TestFlight / App Store Connect build

## Before recording

1. Connect and unlock the iPhone.
2. Trust the Mac if iOS asks.
3. Install/open the submitted build in TestFlight, not a newer local Development build.
4. Reset demo state only if this is a disposable test install.
5. Do not show personal names, messages, email, lock-screen notifications, or sensitive content.

## Suggested 90-second flow

1. Start from the Home Screen and launch DurchZug.
2. On a fresh app state, tap "Rauchfrei-Start wählen".
3. Select a date, the product, and daily consumption. Optional cost fields can be left out or shown briefly.
4. Save and show the overview with smoke-free days, progress, and streak.
5. Open "Situationen", create a simple situation, and set the repeat goal.
6. Confirm one completed situation and show the points result.
7. Open "Hilfsmittel", create one aid, and return to the situation to show optional aid selection.
8. Open "Belohnungen" and create a personal reward with one difficulty requirement. Show that old successes do not count retroactively.
9. Open "Mein Körper" and scroll through the product-specific timeline and source links.
10. Open Configuration and show optional milestone notifications and Privacy.
11. In Privacy, show the local-data deletion action but cancel the confirmation so no final deletion is performed.
12. Return to the overview and finish.

## Narration, if desired

"DurchZug is a local personal log for a smoke-free everyday routine. It needs no account or login. Users enter their own start date, situations, aids, costs, and personal rewards. Entries stay on the device, and the app has no ads, analytics, cloud sync, accounts, subscriptions, or In-App Purchases."

## macOS capture command

When the iPhone is available to `devicectl`:

```sh
xcrun devicectl device capture screenrecording \
  --device '00008130-000A40240AC0001C' \
  --duration 120 \
  --destination "$PWD/AppStore/Review-Video/DurchZug-Review.mp4"
```

Apple's review request explicitly asks for a recording that begins with launching the app. Start the recording first, then launch DurchZug on the iPhone.
