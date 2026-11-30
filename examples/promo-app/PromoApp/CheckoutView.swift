import SwiftUI
import ShipBookSDK

@MainActor
final class CheckoutModel: ObservableObject {
  private let log = ShipBook.getLogger("Checkout")

  @Published var code = ""
  @Published private(set) var discountPercent = 0.0
  @Published private(set) var message: String?

  let subtotal = Shop.cart.map(\.price).reduce(0, +)
  var discount: Double { subtotal * discountPercent / 100 }
  var total: Double { subtotal - discount }

  func applyPromo() {
    let code = code.trimmingCharacters(in: .whitespaces).uppercased()
    log.i("Apply promo code=\(code) subtotal=\(subtotal)")
    guard let raw = Shop.promos[code] else {
      log.i("Promo code \(code) not found")
      message = "Unknown code"
      return
    }
    message = "Code applied"
    guard let percent = DiscountParser(locale: .current).percent(from: raw) else {
      log.w("Promo \(code): discount \"\(raw)\" could not be parsed, locale=\(Locale.current.identifier) decimalSeparator=\(Locale.current.decimalSeparator ?? "?"). No discount applied.")
      discountPercent = 0
      return
    }
    discountPercent = percent
    log.i("Promo \(code) applied: \(percent)% off, total=\(total)")
  }

  func placeOrder() {
    log.i("Place order total=\(total) discount=\(discount)")
  }
}

struct CheckoutView: View {
  @StateObject private var model = CheckoutModel()

  var body: some View {
    NavigationStack {
      Form {
        Section("Cart") {
          ForEach(Shop.cart) { item in
            LabeledContent(item.name, value: item.price, format: .currency(code: "EUR"))
          }
        }
        Section("Promo code") {
          HStack {
            TextField("Code", text: $model.code)
              .textInputAutocapitalization(.characters)
              .autocorrectionDisabled()
            Button("Apply", action: model.applyPromo)
              .disabled(model.code.isEmpty)
          }
          if let message = model.message {
            Text(message).foregroundStyle(message == "Code applied" ? .green : .red)
          }
        }
        Section {
          LabeledContent("Subtotal", value: model.subtotal, format: .currency(code: "EUR"))
          LabeledContent("Discount", value: 0 - model.discount, format: .currency(code: "EUR"))
          LabeledContent("Total", value: model.total, format: .currency(code: "EUR"))
            .bold()
        }
        Button("Place order", action: model.placeOrder)
          .frame(maxWidth: .infinity)
      }
      .navigationTitle("Checkout")
      .onAppear { ShipBook.screen(name: "Checkout") }
    }
  }
}
