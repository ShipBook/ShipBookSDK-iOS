# Shipbook iOS examples

- `promo-app` — a small checkout app with the Shipbook SDK, used in the "A user reported a bug: see the logs from their exact session" demo
- `cafe-app` — a small coffee ordering app with the Shipbook SDK, used in the "How to add remote logging to an iOS app written in Swift" demo

The SDK's own sample app lives in [`Example/`](../Example) and builds against the SDK source; the examples here use the published Swift package, the same way your app does.

## Bug demo: "the promo code didn't work"

The promo API sends the SPRING10 discount as the string `"10.5"`. The app reads it with a `NumberFormatter` set to the phone's locale. On a phone whose region writes decimals with a comma (Germany, France, Italy…) that returns `nil`, so the app says **Code applied** and takes nothing off. Nothing crashes, so a crash reporter never sees it; on an English phone it works every time.

1. Create an app in [console.shipbook.io](https://console.shipbook.io), copy `promo-app/Secrets.example.xcconfig` to `promo-app/Secrets.xcconfig` (gitignored) and fill in its App ID and App Key.
2. Open `promo-app/PromoApp.xcodeproj` in Xcode. Set the run scheme's region to Germany (**Edit Scheme → Run → Options → App Region**), or launch from the command line:
   ```sh
   xcrun simctl launch booted io.shipbook.examples.promo -AppleLocale de_DE -demoUser lena.becker
   ```
3. Enter **SPRING10** and tap **Apply**. It says "Code applied", and the total stays 104,00 €.
4. In the Console, search for the user `lena.becker` and open the session. Nothing failed, so there is no error: the info line `Promo SPRING10 applied: discount="10.5" percent=0.0 total=104.0 locale=en_DE` shows the discount was read as zero.
5. Search all logs for `percent=0.0` to see how many users it happened to. Run the app on a French or Italian phone (`-AppleLocale fr_FR -demoUser julien.martin`) and they show up too; an English phone (`-AppleLocale en_US`) gets `percent=10.5`.

The fix is to read data from an API with a fixed locale (`Locale(identifier: "en_US_POSIX")`), not the phone's. `PromoAppTests` shows the bug: the discount parses on an English phone and is lost on German, French and Italian ones.

## Remote logging demo: "I can't place an order"

The app sends the pickup time to the store as `"HH:mm"`, in the phone's own time zone and without saying which zone that is. The store is in Madrid and reads the hour as its own. A phone on Lisbon time is an hour behind, so a pickup half an hour from now looks half an hour old, and the store refuses it. The app says **Something went wrong** and nothing crashes; on a phone on Madrid time it works every time.

1. Create an app in [console.shipbook.io](https://console.shipbook.io), copy `cafe-app/Secrets.example.xcconfig` to `cafe-app/Secrets.xcconfig` (gitignored) and fill in its App ID and App Key.
2. Open `cafe-app/CafeApp.xcodeproj` in Xcode and run it once on a simulator. Then launch it from the command line as a phone on Lisbon time:
   ```sh
   SIMCTL_CHILD_TZ=Europe/Lisbon xcrun simctl launch --terminate-running-process booted io.shipbook.examples.cafe -demoUser maria.s
   ```
   `simctl` passes `TZ` on to the app, and the app's `TimeZone.current` follows it. The simulator's status bar keeps showing your Mac's time.
3. Tap **Place order**. It says "Something went wrong".
4. In the Console, search for the user `maria.s` and open the session. The warning is the store's answer, and the info line above it has the reason: the phone is on Lisbon time.
   ```
   Place order pickup=08:30 zone=Europe/Lisbon
   Store refused: pickup time is in the past
   Order failed: refused
   ```
5. Launch it again with `SIMCTL_CHILD_TZ=Europe/Madrid` and `-demoUser lucia.g`: the same order is placed.

The time of day doesn't matter: the store takes the hour as the closest one to now, so an order at 23:45 for 00:15 is for tomorrow. The exception is around 1:00 UTC on the two nights a year when the clocks change, when an hour is skipped or repeated.

The fix is to send the moment, not the hour on the phone's clock: in `OrderModel.placeOrder`, `pickup.ISO8601Format()` instead of the `"HH:mm"` formatter. That gives `2027-01-12T08:30:00Z`, which means the same thing everywhere. `CafeAppTests` shows both: the order is refused from Lisbon and placed from Madrid at every minute of the day, and with the fix the store accepts it from both.
