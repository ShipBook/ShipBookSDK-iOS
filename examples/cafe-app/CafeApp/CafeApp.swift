import SwiftUI
import ShipBookSDK

@main
struct CafeApp: App {
  init() {
    ShipBook.registerUser(userId: UserDefaults.standard.string(forKey: "demoUser") ?? "maria.s")
    ShipBook.start(appId: Bundle.main.object(forInfoDictionaryKey: "ShipbookAppId") as! String,
                   appKey: Bundle.main.object(forInfoDictionaryKey: "ShipbookAppKey") as! String)
  }

  var body: some Scene {
    WindowGroup {
      OrderView()
    }
  }
}
