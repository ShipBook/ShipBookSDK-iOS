import Foundation

struct CartItem: Identifiable {
  let id: String
  let name: String
  let price: Double
}

enum Shop {
  static let cart = [
    CartItem(id: "shoes", name: "Trail running shoes", price: 89),
    CartItem(id: "socks", name: "Running socks, 3 pack", price: 15),
  ]

  // What the promo API returns: the discount is a JSON string, always written with a dot.
  static let promos = ["SPRING10": "10.5"]
}

struct DiscountParser {
  let locale: Locale

  func percent(from raw: String) -> Double? {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.locale = locale
    return formatter.number(from: raw)?.doubleValue
  }
}
