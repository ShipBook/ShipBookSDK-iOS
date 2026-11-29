import SwiftUI
import ShipBookSDK

@main
struct PromoApp: App {
  init() {
    let user = UserDefaults.standard.string(forKey: "demoUser") ?? "lena.becker"
    ShipBook.registerUser(userId: user, fullName: user.split(separator: ".").map(\.capitalized).joined(separator: " "))
    ShipBook.start(appId: Bundle.main.object(forInfoDictionaryKey: "ShipbookAppId") as! String,
                   appKey: Bundle.main.object(forInfoDictionaryKey: "ShipbookAppKey") as! String)
  }

  var body: some Scene {
    WindowGroup {
      CheckoutView()
    }
  }
}
