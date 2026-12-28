import SwiftUI
import ShipBookSDK

enum OrderError: Error {
  case refused
}

@MainActor
final class OrderModel: ObservableObject {
  enum Status {
    case placed
    case failed
  }

  private let log = ShipBook.getLogger("Order")

  @Published private(set) var status: Status?

  func placeOrder(pickup: Date, now: Date = .now) {
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "HH:mm"
    let pickup = format.string(from: pickup)
    let zone = TimeZone.current.identifier
    log.i("Place order pickup=\(pickup) zone=\(zone)")

    do {
      if case .refused(let reason) = try Store.placeOrder(pickup: pickup, now: now) {
        log.w("Store refused: \(reason)")
        throw OrderError.refused
      }
      status = .placed
    } catch {
      log.e("Order failed: \(error)")
      status = .failed
    }
  }
}

struct OrderView: View {
  @StateObject private var model = OrderModel()

  var body: some View {
    TimelineView(.everyMinute) { context in
      let pickup = Store.earliestPickup(from: context.date)
      VStack(alignment: .leading, spacing: 16) {
        Text("Café")
          .font(.system(size: 52, weight: .bold, design: .serif))
          .padding(.top, 24)
        Text("Your order")
          .font(.title2)
          .foregroundStyle(.secondary)
        VStack(spacing: 20) {
          ForEach(Store.order) { item in
            HStack(spacing: 14) {
              Image(systemName: item.icon)
                .font(.title)
                .foregroundStyle(.tint)
                .frame(width: 44)
              Text(item.name)
              Spacer()
              Text(item.price, format: .currency(code: "EUR"))
            }
          }
          Divider()
          HStack {
            Text("Total")
            Spacer()
            Text(Store.order.map(\.price).reduce(0, +), format: .currency(code: "EUR"))
          }
          .bold()
        }
        .card()
        HStack {
          Text("Pickup")
          Spacer()
          Text(pickup, style: .time)
            .font(.system(size: 40, weight: .bold, design: .rounded))
            .monospacedDigit()
        }
        .card()
        Spacer()
        Group {
          switch model.status {
          case .placed:
            Label("Order placed", systemImage: "checkmark.circle.fill")
              .foregroundStyle(Color(red: 0.1, green: 0.5, blue: 0.25))
          case .failed:
            Label("Something went wrong", systemImage: "exclamationmark.circle.fill")
              .foregroundStyle(.red)
          case nil:
            EmptyView()
          }
        }
        .font(.title2.bold())
        .frame(maxWidth: .infinity)
        Button {
          model.placeOrder(pickup: pickup)
        } label: {
          Text("Place order")
            .font(.title2.bold())
            .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .padding(.bottom, 12)
      }
      .font(.title2)
      .padding(.horizontal, 24)
      .background(Color(red: 0.98, green: 0.96, blue: 0.92))
    }
    .tint(Color(red: 0.44, green: 0.27, blue: 0.16))
    .preferredColorScheme(.light)
    // A 24-hour clock on every phone, so the screen shows the hour that is in the log.
    .environment(\.locale, Locale(identifier: "en_GB"))
  }
}

private extension View {
  func card() -> some View {
    padding(20).background(.white, in: .rect(cornerRadius: 24))
  }
}
