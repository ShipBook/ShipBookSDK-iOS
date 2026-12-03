//
//  VitalManager.swift
//  ShipBook
//
//  Copyright © 2026 ShipBook Ltd. All rights reserved.
//
#if canImport(UIKit)
import Foundation
import UIKit

class VitalManager: NSObject {
  static let shared: VitalManager = {
    var mib = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    let found = sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0
    let started = info.kp_proc.p_un.__p_starttime
    // Apple documents no way to tell a prewarmed launch; the system marks one with this variable while the app launches.
    return VitalManager(processStart: found ? TimeInterval(started.tv_sec) + TimeInterval(started.tv_usec) / 1_000_000 : nil,
                        prewarmed: ProcessInfo.processInfo.environment["ActivePrewarm"] == "1")
  }()
  private static let maxStart: TimeInterval = 60
  private static let frozenFrame: CFTimeInterval = 0.7
  // Vsync times jitter by microseconds, so a frame is slow only once it passes its frame time by a tenth.
  private static let slowFrameMargin = 1.1

  let processStart: TimeInterval?
  var chosen: Bool? {
    didSet { updateLink() }
  }
  private(set) var link: CADisplayLink?
  private var coldStartPending: Bool
  // nil until UIKit says where the app is, so an app extension, which is never told, runs no display link.
  private var inFront: Bool?
  private var foregroundTime: CFTimeInterval?
  private var awaitingFirstFrame = false
  private var lastTimestamp: CFTimeInterval = 0
  private var frameTime: CFTimeInterval = 0
  private var frames = 0
  private var slowFrames = 0
  private var frozenFrames = 0

  init(processStart: TimeInterval?, prewarmed: Bool) {
    self.processStart = processStart
    coldStartPending = !prewarmed
    super.init()
    let center = NotificationCenter.default
    center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: nil) { [weak self] _ in self?.didBecomeActive() }
    center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: nil) { [weak self] _ in self?.willResignActive() }
    center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: nil) { [weak self] _ in self?.willEnterForeground() }
    center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: nil) { [weak self] _ in self?.didEnterBackground() }
  }

  func config(chosen: Bool?) {
    DispatchQueue.main.async { self.chosen = chosen }
  }

  func didBecomeActive() {
    inFront = true
    awaitingFirstFrame = coldStartPending || foregroundTime != nil
    updateLink()
  }

  func willResignActive() {
    // Leaving the front before any activation was seen means the SDK started in an app long past its first frame.
    if !awaitingFirstFrame { coldStartPending = false }
  }

  func willEnterForeground() {
    guard inFront == false else { return }
    inFront = true
    foregroundTime = CACurrentMediaTime()
    updateLink()
  }

  func didEnterBackground() {
    inFront = false
    // A launch that reaches the background before its first frame was not started by a person.
    coldStartPending = false
    foregroundTime = nil
    awaitingFirstFrame = false
    updateLink()
    sendFrames()
  }

  func firstFrame() {
    awaitingFirstFrame = false
    updateLink()
    if coldStartPending, let processStart = processStart {
      sendStart(.coldStart, lasting: Date().timeIntervalSince1970 - processStart)
    }
    if let foregroundTime = foregroundTime {
      sendStart(.warmStart, lasting: CACurrentMediaTime() - foregroundTime)
    }
    coldStartPending = false
    foregroundTime = nil
  }

  func frame(lasting duration: CFTimeInterval, frameTime: CFTimeInterval) {
    frames += 1
    guard duration > frameTime * VitalManager.slowFrameMargin else { return }
    slowFrames += 1
    guard duration > VitalManager.frozenFrame else { return }
    frozenFrames += 1
  }

  func sendFrames() {
    // The counters belong to the main thread, so a screen() call from another thread leaves its frames to the next row.
    guard Thread.isMainThread, frames > 0 else { return }
    LogManager.shared.push(log: VitalEvent(name: .frames, value: Double(frames), slow: slowFrames, frozen: frozenFrames))
    frames = 0
    slowFrames = 0
    frozenFrames = 0
  }

  private func sendStart(_ name: VitalEvent.Name, lasting seconds: TimeInterval) {
    guard chosen != false, seconds >= 0, seconds <= VitalManager.maxStart else { return }
    LogManager.shared.push(log: VitalEvent(name: name, value: (seconds * 1000).rounded()))
  }

  private func updateLink() {
    let running = inFront == true && (awaitingFirstFrame || chosen == true)
    if link == nil {
      guard running else { return }
      link = CADisplayLink(target: self, selector: #selector(tick))
      link?.add(to: .main, forMode: .common)
    }
    link?.isPaused = !running
    if !running { lastTimestamp = 0 }
  }

  @objc private func tick(_ link: CADisplayLink) {
    if awaitingFirstFrame { firstFrame() }
    guard chosen == true else { return }
    if lastTimestamp > 0 { frame(lasting: link.timestamp - lastTimestamp, frameTime: frameTime) }
    lastTimestamp = link.timestamp
    frameTime = link.targetTimestamp - link.timestamp
  }
}
#endif
