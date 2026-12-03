//
//  VitalManagerTests.swift
//  ShipBookTests
//
//  Copyright © 2026 ShipBook Ltd. All rights reserved.
//

#if canImport(UIKit)
import XCTest
@testable import ShipBookSDK

class VitalManagerTests: XCTestCase {
  private let sixtyHertz = 1.0 / 60
  private var appender: TestAppenderTests.TestAppender!
  private var manager: VitalManager!

  private var vitals: [VitalEvent] {
    return appender.logs.compactMap { $0 as? VitalEvent }
  }

  override func setUp() {
    super.setUp()
    continueAfterFailure = false
    appender = TestAppenderTests.TestAppender(name: "vitals", config: nil)
    LogManager.shared.clear()
    LogManager.shared.add(appender: appender, name: "vitals")
    DispatchQueue.shipBook.sync {}
    manager = VitalManager(processStart: Date().timeIntervalSince1970 - 2, prewarmed: false)
  }

  override func tearDown() {
    manager.link?.invalidate()
    VitalManager.shared.sendFrames()
    LogManager.shared.clear()
    DispatchQueue.shipBook.sync {}
    super.tearDown()
  }

  private func becomeActiveAndDrawAFrame(_ manager: VitalManager) {
    manager.didBecomeActive()
    manager.firstFrame()
  }

  private func goToBackgroundAndBack() {
    manager.willResignActive()
    manager.didEnterBackground()
    manager.willEnterForeground()
  }

  // MARK: frames

  func testAFrameIsSlowPastItsFrameTimeAndFrozenPast700Milliseconds() {
    manager.frame(lasting: sixtyHertz, frameTime: sixtyHertz)
    manager.frame(lasting: sixtyHertz + 0.00002, frameTime: sixtyHertz)
    manager.frame(lasting: 2 * sixtyHertz, frameTime: sixtyHertz)
    manager.frame(lasting: 0.7, frameTime: sixtyHertz)
    manager.frame(lasting: 0.701, frameTime: sixtyHertz)

    manager.sendFrames()

    XCTAssertEqual(vitals.count, 1)
    XCTAssertEqual(vitals[0].name, .frames)
    XCTAssertEqual(vitals[0].value, 5)
    XCTAssertEqual(vitals[0].slow, 3)
    XCTAssertEqual(vitals[0].frozen, 1)
  }

  func testTheSameFrameIsSlowOnA120HertzDisplayAndOnTimeOnA60HertzOne() {
    manager.frame(lasting: sixtyHertz, frameTime: sixtyHertz)
    manager.sendFrames()
    manager.frame(lasting: sixtyHertz, frameTime: 1.0 / 120)
    manager.sendFrames()

    XCTAssertEqual(vitals.map { $0.slow }, [0, 1])
    XCTAssertEqual(vitals.map { $0.frozen }, [0, 0])
  }

  func testAFramesRowCoversOnlyTheFramesSinceTheLastOne() {
    manager.sendFrames()
    XCTAssertEqual(vitals.count, 0, "no frames, no row")

    for _ in 0..<3 { manager.frame(lasting: 2 * sixtyHertz, frameTime: sixtyHertz) }
    manager.sendFrames()
    manager.frame(lasting: sixtyHertz, frameTime: sixtyHertz)
    manager.didEnterBackground()
    manager.sendFrames()

    XCTAssertEqual(vitals.map { $0.value }, [3, 1])
    XCTAssertEqual(vitals.map { $0.slow }, [3, 0])
  }

  func testScreenSendsTheFramesRowBeforeItsScreenRow() {
    VitalManager.shared.frame(lasting: sixtyHertz, frameTime: sixtyHertz)
    VitalManager.shared.frame(lasting: 1, frameTime: sixtyHertz)

    ShipBook.screen(name: "Cart")
    ShipBook.screen(name: "Checkout")

    XCTAssertEqual(appender.logs.map { $0.type }, ["vitalEvent", "screenEvent", "screenEvent"])
    let frames = appender.logs[0] as! VitalEvent
    XCTAssertEqual(frames.value, 2)
    XCTAssertEqual(frames.slow, 1)
    XCTAssertEqual(frames.frozen, 1)
    XCTAssertLessThan(frames.orderId, appender.logs[1].orderId)
    XCTAssertEqual((appender.logs[1] as! ScreenEvent).name, "Cart")
  }

  func testAScreenCallOffTheMainThreadSendsNoFramesRow() {
    manager.frame(lasting: sixtyHertz, frameTime: sixtyHertz)

    let done = expectation(description: "background call")
    DispatchQueue.global().async {
      self.manager.sendFrames()
      done.fulfill()
    }
    wait(for: [done], timeout: 5)
    XCTAssertEqual(vitals.count, 0)

    manager.sendFrames()
    XCTAssertEqual(vitals.map { $0.value }, [1])
  }

  // MARK: starts

  func testColdStartRunsFromTheProcessStartToTheFirstFrameAfterTheAppBecomesActive() {
    manager.didBecomeActive()
    XCTAssertEqual(vitals.count, 0, "nothing before the frame")
    manager.firstFrame()

    XCTAssertEqual(vitals.map { $0.name }, [.coldStart])
    XCTAssertEqual(vitals[0].value, 2000, accuracy: 200)
    XCTAssertNil(vitals[0].slow)
    XCTAssertNil(vitals[0].frozen)
  }

  func testColdStartIsSentOncePerLaunch() {
    becomeActiveAndDrawAFrame(manager)
    manager.willResignActive()
    becomeActiveAndDrawAFrame(manager)
    goToBackgroundAndBack()
    becomeActiveAndDrawAFrame(manager)

    XCTAssertEqual(vitals.filter { $0.name == .coldStart }.count, 1)
  }

  func testAPrewarmedLaunchSendsNoColdStart() {
    let prewarmed = VitalManager(processStart: Date().timeIntervalSince1970 - 2, prewarmed: true)

    becomeActiveAndDrawAFrame(prewarmed)

    XCTAssertEqual(vitals.count, 0)
    XCTAssertNil(prewarmed.link, "no start to time, so no display link")
  }

  func testAColdStartOver60SecondsNegativeOrOfAnUnknownProcessStartIsNotSent() {
    let slow = VitalManager(processStart: Date().timeIntervalSince1970 - 61, prewarmed: false)
    becomeActiveAndDrawAFrame(slow)
    slow.link?.invalidate()

    let clockMovedBack = VitalManager(processStart: Date().timeIntervalSince1970 + 5, prewarmed: false)
    becomeActiveAndDrawAFrame(clockMovedBack)
    clockMovedBack.link?.invalidate()

    let unknownStart = VitalManager(processStart: nil, prewarmed: false)
    becomeActiveAndDrawAFrame(unknownStart)
    unknownStart.link?.invalidate()

    XCTAssertEqual(vitals.count, 0)
  }

  func testALaunchThatReachedTheBackgroundFirstIsAWarmStartNotAColdOne() {
    manager.didEnterBackground()
    manager.willEnterForeground()
    becomeActiveAndDrawAFrame(manager)

    XCTAssertEqual(vitals.map { $0.name }, [.warmStart])
  }

  func testAnAppAlreadyInFrontWhenTheSdkStartedSendsNoColdStart() {
    manager.willResignActive()
    becomeActiveAndDrawAFrame(manager)

    XCTAssertEqual(vitals.count, 0)
  }

  func testWarmStartRunsFromEnteringTheForegroundToTheFirstFrameAfterTheAppBecomesActive() {
    becomeActiveAndDrawAFrame(manager)
    goToBackgroundAndBack()
    Thread.sleep(forTimeInterval: 0.3)
    becomeActiveAndDrawAFrame(manager)

    XCTAssertEqual(vitals.map { $0.name }, [.coldStart, .warmStart])
    XCTAssertEqual(vitals[1].value, 300, accuracy: 150)
  }

  func testBecomingActiveWithoutABackgroundIsNotAWarmStart() {
    becomeActiveAndDrawAFrame(manager)
    manager.willResignActive()
    manager.willEnterForeground()
    becomeActiveAndDrawAFrame(manager)

    XCTAssertEqual(vitals.map { $0.name }, [.coldStart])
  }

  func testAReturnThatNeverBecameActiveIsNotAWarmStart() {
    becomeActiveAndDrawAFrame(manager)
    goToBackgroundAndBack()
    manager.didEnterBackground()
    manager.firstFrame()

    XCTAssertEqual(vitals.map { $0.name }, [.coldStart])
  }

  // MARK: the capture rule

  func testStartsAreSentUnlessTheLastAnswerSaidNotChosen() {
    manager.chosen = false
    becomeActiveAndDrawAFrame(manager)
    goToBackgroundAndBack()
    becomeActiveAndDrawAFrame(manager)
    XCTAssertEqual(vitals.count, 0)

    manager.chosen = true
    goToBackgroundAndBack()
    becomeActiveAndDrawAFrame(manager)
    XCTAssertEqual(vitals.map { $0.name }, [.warmStart])
  }

  func testTheDisplayLinkRunsOnlyForAStartUntilAnAnswerSaysChosen() {
    XCTAssertNil(manager.link)
    manager.didBecomeActive()
    XCTAssertEqual(manager.link?.isPaused, false, "waiting for the first frame")
    manager.firstFrame()
    XCTAssertEqual(manager.link?.isPaused, true)

    manager.chosen = false
    XCTAssertEqual(manager.link?.isPaused, true)
    manager.chosen = true
    XCTAssertEqual(manager.link?.isPaused, false, "frames are counted from the answer on")
    manager.chosen = nil
    XCTAssertEqual(manager.link?.isPaused, true)
  }

  func testTheDisplayLinkStopsInTheBackground() {
    manager.chosen = true
    XCTAssertNil(manager.link, "not known to be in front yet")
    becomeActiveAndDrawAFrame(manager)
    XCTAssertEqual(manager.link?.isPaused, false)

    manager.willResignActive()
    XCTAssertEqual(manager.link?.isPaused, false, "still in front")
    manager.didEnterBackground()
    XCTAssertEqual(manager.link?.isPaused, true)
    manager.willEnterForeground()
    XCTAssertEqual(manager.link?.isPaused, false)
  }

  func testTheDisplayLinkSendsTheStartAndCountsFrames() {
    manager.chosen = true
    manager.didBecomeActive()

    XCTAssertTrue(waitUntil { self.vitals.count == 1 }, "the first frame after activation ends the cold start")
    XCTAssertEqual(vitals[0].name, .coldStart)
    RunLoop.current.run(until: Date().addingTimeInterval(0.5))
    manager.didEnterBackground()

    XCTAssertEqual(vitals.map { $0.name }, [.coldStart, .frames])
    XCTAssertGreaterThan(vitals[1].value, 5)
    XCTAssertLessThan(vitals[1].value, 80)
    XCTAssertLessThanOrEqual(vitals[1].slow!, Int(vitals[1].value))
    XCTAssertLessThanOrEqual(vitals[1].frozen!, vitals[1].slow!)
  }

  func testAnAnswerIsAppliedOnTheMainThread() {
    DispatchQueue.global().async { self.manager.config(chosen: true) }

    XCTAssertTrue(waitUntil { self.manager.chosen == true })
  }

  func testTheProcessStartIsRead() throws {
    let start = try XCTUnwrap(VitalManager.shared.processStart)
    let age = Date().timeIntervalSince1970 - start

    XCTAssertGreaterThan(age, 0)
    XCTAssertLessThan(age, 3600)
  }
}
#endif
