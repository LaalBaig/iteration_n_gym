// In both targets: the app sends this state, the widget extension draws it.
import ActivityKit
import AppIntents
import Foundation

@available(iOS 16.2, *)
struct LiveWorkoutAttributes: ActivityAttributes {
  /// Built by `LiveWorkout.content()` in lib/services/live_workout.dart.
  struct ContentState: Codable, Hashable {
    var title: String
    var detail: String
    var progress: String
    var exercise: String
    var index: Int
    var actions: [String]
    var workoutStartMs: Double
    var timerStartMs: Double?
    var timerEndMs: Double?
    /// "set", "rest" or "none".
    var timer: String
    /// Set natively when a press couldn't reach the app's Dart code.
    var waitingForApp: Bool?
  }
}

@available(iOS 17.0, *)
struct LiveWorkoutIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Update workout"
  static var isDiscoverable = false

  @Parameter(title: "Action") var action: String
  @Parameter(title: "Exercise") var exercise: String
  @Parameter(title: "Set") var index: Int

  init() {}

  init(action: String, exercise: String, index: Int) {
    self.action = action
    self.exercise = exercise
    self.index = index
  }

  /// iOS runs this in the app's process, starting it in the background if
  /// needed. In the extension the handler is never set.
  func perform() async throws -> some IntentResult {
    await LiveWorkoutPress.handler?(["action": action, "exercise": exercise, "index": index])
    return .result()
  }
}

enum LiveWorkoutPress {
  @MainActor static var handler: (([String: Any]) async -> Void)?
}
