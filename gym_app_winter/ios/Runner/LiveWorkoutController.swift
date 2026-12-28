import ActivityKit
import Flutter
import UIKit

/// iOS half of `LiveWorkout` (lib/services/live_workout.dart): starts, updates
/// and ends the Live Activity, and passes its button presses to Dart.
@available(iOS 16.2, *)
@MainActor
final class LiveWorkoutController {
  static let shared = LiveWorkoutController()

  /// Presses made while no Dart code was running; handed over by "ready".
  private static let waitingKey = "liveWorkoutWaitingPresses"

  private typealias State = LiveWorkoutAttributes.ContentState

  private var channel: FlutterMethodChannel?
  private var isDartReady = false

  /// The user swiped the activity away; don't bring it back this workout.
  private var wasDismissed = false

  private var activity: Activity<LiveWorkoutAttributes>? {
    Activity<LiveWorkoutAttributes>.activities.first {
      $0.activityState == .active || $0.activityState == .stale
    }
  }

  /// Must run at launch: a press can be what started the app.
  func listenForPresses() {
    LiveWorkoutPress.handler = { [weak self] press in await self?.handle(press) }
  }

  func connect(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "gym_app_winter/live_workout", binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      Task { @MainActor in
        guard let self else { return result(nil) }
        switch call.method {
        case "ready":
          self.isDartReady = true
          let waiting = UserDefaults.standard.array(forKey: Self.waitingKey) ?? []
          UserDefaults.standard.removeObject(forKey: Self.waitingKey)
          result(waiting)
        case "update":
          await self.update(call.arguments)
          result(nil)
        case "end":
          await self.end()
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  private func update(_ arguments: Any?) async {
    guard let arguments,
      let data = try? JSONSerialization.data(withJSONObject: arguments),
      let state = try? JSONDecoder().decode(State.self, from: data)
    else { return }

    // When a countdown ends with the app suspended, iOS redraws by itself.
    let staleDate = state.timerEndMs.map { Date(timeIntervalSince1970: $0 / 1000) }
    let content = ActivityContent(state: state, staleDate: staleDate)
    if let activity {
      await activity.update(content)
      return
    }
    guard !wasDismissed, ActivityAuthorizationInfo().areActivitiesEnabled,
      UIApplication.shared.applicationState != .background
    else { return }
    do {
      let started = try Activity.request(attributes: LiveWorkoutAttributes(), content: content)
      Task { [weak self] in
        for await state in started.activityStateUpdates where state == .dismissed {
          self?.wasDismissed = true
        }
      }
    } catch {
      NSLog("Starting the workout activity failed: \(error)")
    }
  }

  private func end() async {
    for activity in Activity<LiveWorkoutAttributes>.activities {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
    wasDismissed = false
  }

  private func handle(_ press: [String: Any]) async {
    guard isDartReady, let channel else {
      // iOS had ended the app. Flutter only starts with the app's window, so
      // keep the press and say what to do.
      var waiting = UserDefaults.standard.array(forKey: Self.waitingKey) ?? []
      waiting.append(press)
      UserDefaults.standard.set(waiting, forKey: Self.waitingKey)
      if let activity {
        var state = activity.content.state
        state.waitingForApp = true
        await activity.update(ActivityContent(state: state, staleDate: nil))
      }
      return
    }
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      var isDone = false
      let finish = {
        guard !isDone else { return }
        isDone = true
        continuation.resume()
      }
      channel.invokeMethod("action", arguments: press) { _ in finish() }
      // iOS only allows an intent a short time.
      DispatchQueue.main.asyncAfter(deadline: .now() + 5) { finish() }
    }
  }
}
