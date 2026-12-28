import XCTest
@testable import CafeApp

@MainActor
final class OrderTests: XCTestCase {
  // 08:00 in Lisbon, 09:00 in Madrid.
  private let morning = try! Date("2027-01-12T08:00:00Z", strategy: .iso8601)

  override func tearDown() async throws {
    NSTimeZone.resetSystemTimeZone()
    NSTimeZone.default = NSTimeZone.system
  }

  private func placeOrder(zone: String, now: Date) -> OrderModel.Status? {
    NSTimeZone.default = TimeZone(identifier: zone)!
    let model = OrderModel()
    model.placeOrder(pickup: Store.earliestPickup(from: now), now: now)
    return model.status
  }

  func testOrderFromALisbonPhoneIsRefused() throws {
    XCTAssertEqual(placeOrder(zone: "Europe/Lisbon", now: morning), .failed)
    XCTAssertEqual(try Store.placeOrder(pickup: "08:30", now: morning), .refused("pickup time is in the past"))
  }

  func testSameOrderFromAMadridPhoneIsPlaced() throws {
    XCTAssertEqual(placeOrder(zone: "Europe/Madrid", now: morning), .placed)
    XCTAssertEqual(try Store.placeOrder(pickup: "09:30", now: morning), .accepted)
  }

  func testTheTimeOfDayDoesNotMatter() {
    for minute in 0..<(24 * 60) {
      let now = morning.addingTimeInterval(Double(minute) * 60)
      XCTAssertEqual(placeOrder(zone: "Europe/Lisbon", now: now), .failed, "Lisbon, \(now)")
      XCTAssertEqual(placeOrder(zone: "Europe/Madrid", now: now), .placed, "Madrid, \(now)")
    }
  }

  func testWithTheFixBothPhonesAreAccepted() throws {
    for zone in ["Europe/Lisbon", "Europe/Madrid"] {
      NSTimeZone.default = TimeZone(identifier: zone)!
      for minute in 0..<(24 * 60) {
        let now = morning.addingTimeInterval(Double(minute) * 60)
        let pickup = Store.earliestPickup(from: now)
        XCTAssertEqual(try Store.placeOrder(pickup: pickup.ISO8601Format(), now: now), .accepted, "\(zone), \(now)")
      }
    }
  }

  func testAPickupTheStoreCannotReadIsAnError() {
    XCTAssertThrowsError(try Store.placeOrder(pickup: "soon", now: morning))
    XCTAssertThrowsError(try Store.placeOrder(pickup: "25:99", now: morning))
  }

  func testPickupIsHalfAnHourAwayRoundedUpToFiveMinutes() {
    XCTAssertEqual(Store.earliestPickup(from: morning), morning.addingTimeInterval(30 * 60))
    XCTAssertEqual(Store.earliestPickup(from: morning.addingTimeInterval(1)), morning.addingTimeInterval(35 * 60))
  }
}
