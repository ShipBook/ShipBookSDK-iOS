import Foundation

struct OrderItem: Identifiable {
  let id: String
  let name: String
  let icon: String
  let price: Double
}

enum StoreError: Error {
  case unreadablePickup(String)
}

// Stands in for the café's server, in Madrid.
enum Store {
  enum Reply: Equatable {
    case accepted
    case refused(String)
  }

  static let order = [
    OrderItem(id: "flat-white", name: "Flat white", icon: "cup.and.saucer.fill", price: 3.2),
    OrderItem(id: "cheesecake", name: "Cheesecake", icon: "birthday.cake.fill", price: 4.3),
  ]

  // Half an hour from now, rounded up to 5 minutes.
  static func earliestPickup(from now: Date) -> Date {
    let step = 5.0 * 60
    return Date(timeIntervalSinceReferenceDate: ((now.timeIntervalSinceReferenceDate + 30 * 60) / step).rounded(.up) * step)
  }

  static func placeOrder(pickup: String, now: Date) throws -> Reply {
    let time = try pickupTime(pickup, now: now)
    return time < now ? .refused("pickup time is in the past") : .accepted
  }

  private static func pickupTime(_ pickup: String, now: Date) throws -> Date {
    if let time = try? Date(pickup, strategy: .iso8601) { return time }

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Madrid")!
    let parts = pickup.split(separator: ":").compactMap { Int($0) }
    guard parts.count == 2,
          case let hour = DateComponents(hour: parts[0], minute: parts[1]),
          let next = calendar.nextDate(after: now, matching: hour, matchingPolicy: .nextTime),
          let last = calendar.nextDate(after: now, matching: hour, matchingPolicy: .nextTime, direction: .backward)
    else { throw StoreError.unreadablePickup(pickup) }
    // An hour has no day either: taking the closest one keeps 00:15, ordered at 23:45, for tomorrow.
    return next.timeIntervalSince(now) < now.timeIntervalSince(last) ? next : last
  }
}
