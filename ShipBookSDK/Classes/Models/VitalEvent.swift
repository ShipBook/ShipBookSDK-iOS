//
//  VitalEvent.swift
//  ShipBook
//
//  Copyright © 2026 ShipBook Ltd. All rights reserved.
//

import Foundation

class VitalEvent: BaseEvent {
  enum Name: String, Codable {
    case coldStart
    case warmStart
    case frames
  }

  var name: Name
  var value: Double
  var slow: Int?
  var frozen: Int?

  init(name: Name, value: Double, slow: Int? = nil, frozen: Int? = nil) {
    self.name = name
    self.value = value
    self.slow = slow
    self.frozen = frozen
    super.init(type: "vitalEvent")
  }

  enum CodingKeys: String, CodingKey {
    case name
    case value
    case slow
    case frozen
  }

  required init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.name = try container.decode(Name.self, forKey: .name)
    self.value = try container.decode(Double.self, forKey: .value)
    self.slow = try container.decodeIfPresent(Int.self, forKey: .slow)
    self.frozen = try container.decodeIfPresent(Int.self, forKey: .frozen)
    try super.init(from: decoder)
  }

  override func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(name, forKey: .name)
    try container.encode(value, forKey: .value)
    try container.encodeIfPresent(slow, forKey: .slow)
    try container.encodeIfPresent(frozen, forKey: .frozen)
    try super.encode(to: encoder)
  }
}
