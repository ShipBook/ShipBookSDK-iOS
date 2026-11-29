import XCTest
@testable import PromoApp

final class DiscountParserTests: XCTestCase {
  func testPromoDiscountParsesOnEnglishPhones() {
    XCTAssertEqual(DiscountParser(locale: Locale(identifier: "en_US")).percent(from: Shop.promos["SPRING10"]!), 10.5)
  }

  func testPromoDiscountIsLostOnCommaDecimalPhones() {
    for id in ["de_DE", "fr_FR", "it_IT"] {
      XCTAssertNil(DiscountParser(locale: Locale(identifier: id)).percent(from: Shop.promos["SPRING10"]!), id)
    }
  }
}
