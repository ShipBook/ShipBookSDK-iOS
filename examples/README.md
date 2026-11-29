# Shipbook iOS examples

- `promo-app` — a small checkout app with the Shipbook SDK, used in the "A user reported a bug: see the logs from their exact session" demo

The SDK's own sample app lives in [`Example/`](../Example) and builds against the SDK source; the examples here use the published Swift package, the same way your app does.

## Bug demo: "the promo code didn't work"

The promo API sends the SPRING10 discount as the string `"10.5"`. The app reads it with a `NumberFormatter` set to the phone's locale. On a phone whose region writes decimals with a comma (Germany, France, Italy…) that returns `nil`, so the app says **Code applied** and takes nothing off. Nothing crashes, so a crash reporter never sees it; on an English phone it works every time.

1. Create an app in [console.shipbook.io](https://console.shipbook.io), copy `promo-app/Secrets.example.xcconfig` to `promo-app/Secrets.xcconfig` (gitignored) and fill in its App ID and App Key.
2. Open `promo-app/PromoApp.xcodeproj` in Xcode. Set the run scheme's region to Germany (**Edit Scheme → Run → Options → App Region**), or launch from the command line:
   ```sh
   xcrun simctl launch booted io.shipbook.examples.promo -AppleLocale de_DE -demoUser lena.becker
   ```
3. Enter **SPRING10** and tap **Apply**. It says "Code applied", and the total stays 104,00 €.
4. In the Console, search for the user `lena.becker` and open the session. The warning `discount "10.5" could not be parsed, locale=en_DE decimalSeparator=,` sits right after the code was entered.
5. Open that warning: its Loglytics graph shows how many devices and sessions hit it. Run the app on a French or Italian phone (`-AppleLocale fr_FR -demoUser julien.martin`) and the same warning counts them too.

The fix is to read data from an API with a fixed locale (`Locale(identifier: "en_US_POSIX")`), not the phone's. `PromoAppTests` shows the bug: the discount parses on an English phone and is lost on German, French and Italian ones.
