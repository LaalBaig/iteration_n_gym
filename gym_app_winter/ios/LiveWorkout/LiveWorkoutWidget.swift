import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct LiveWorkoutBundle: WidgetBundle {
  var body: some Widget {
    LiveWorkoutWidget()
  }
}

struct LiveWorkoutWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LiveWorkoutAttributes.self) { context in
      LockScreenView(state: context.state, isStale: context.isStale)
        .padding(16)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: "dumbbell.fill").foregroundStyle(Color.brand)
        }
        DynamicIslandExpandedRegion(.trailing) {
          ClockText(state: context.state, isStale: context.isStale)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 8) {
            StepText(state: context.state, isStale: context.isStale)
            TimerBar(state: context.state, isStale: context.isStale)
            ActionButtons(state: context.state)
          }
        }
      } compactLeading: {
        Image(systemName: "dumbbell.fill").foregroundStyle(Color.brand)
      } compactTrailing: {
        if context.state.countdown(isStale: context.isStale) != nil || context.state.timer == "set" {
          ClockText(state: context.state, isStale: context.isStale).frame(maxWidth: 48)
        } else {
          Text(context.state.progress).monospacedDigit()
        }
      } minimal: {
        Image(systemName: "dumbbell.fill").foregroundStyle(Color.brand)
      }
    }
  }
}

extension Color {
  /// The app's primary colour; lighter in dark mode, as in the app.
  static let brand = Color(
    uiColor: UIColor { traits in
      traits.userInterfaceStyle == .dark
        ? UIColor(red: 0.60, green: 0.55, blue: 0.96, alpha: 1)
        : UIColor(red: 0.30, green: 0.23, blue: 0.79, alpha: 1)
    })
}

extension LiveWorkoutAttributes.ContentState {
  private static func date(_ ms: Double) -> Date { Date(timeIntervalSince1970: ms / 1000) }

  var workoutStart: Date { Self.date(workoutStartMs) }

  /// The rest or target time that is counting down; nil once it has ended.
  /// iOS can mark an activity stale some time after its date, so the views
  /// must also make sense at 0:00 until then.
  func countdown(isStale: Bool) -> ClosedRange<Date>? {
    guard !isStale, let timerStartMs, let timerEndMs, timerEndMs > timerStartMs else { return nil }
    // Extra rest can put the start in the future; the bar then starts now.
    let start = min(Self.date(timerStartMs), Date())
    return start...Self.date(timerEndMs)
  }

  /// A timed set without a target counts up.
  var countUpStart: Date? {
    guard timer == "set", timerEndMs == nil, let timerStartMs else { return nil }
    return Self.date(timerStartMs)
  }

  func reachedTarget(isStale: Bool) -> Bool { isStale && timer == "set" && timerEndMs != nil }
}

private struct LockScreenView: View {
  let state: LiveWorkoutAttributes.ContentState
  let isStale: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .top) {
        StepText(state: state, isStale: isStale)
        Spacer(minLength: 12)
        ClockText(state: state, isStale: isStale)
      }
      TimerBar(state: state, isStale: isStale)
      ActionButtons(state: state)
    }
  }
}

private struct StepText: View {
  let state: LiveWorkoutAttributes.ContentState
  let isStale: Bool

  private var detail: String {
    if state.waitingForApp == true { return "Saved. Open the app to continue" }
    if state.reachedTarget(isStale: isStale) { return "Target time reached" }
    return state.detail
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(state.title).font(.headline).lineLimit(2)
      Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

private struct ClockText: View {
  let state: LiveWorkoutAttributes.ContentState
  let isStale: Bool

  var body: some View {
    VStack(alignment: .trailing, spacing: 2) {
      if let range = state.countdown(isStale: isStale) {
        Text(timerInterval: range, countsDown: true).foregroundStyle(Color.brand)
        if state.timer == "rest" { Text("Rest").font(.caption).foregroundStyle(.secondary) }
      } else if !state.reachedTarget(isStale: isStale) {
        // As long as iOS keeps an activity: 8 hours.
        let start = state.countUpStart ?? state.workoutStart
        Text(timerInterval: start...start.addingTimeInterval(8 * 3600), countsDown: false)
          .foregroundStyle(state.countUpStart == nil ? Color.secondary : Color.brand)
      }
    }
    .font(.headline)
    .monospacedDigit()
    .multilineTextAlignment(.trailing)
    .frame(maxWidth: 76, alignment: .trailing)
  }
}

private struct TimerBar: View {
  let state: LiveWorkoutAttributes.ContentState
  let isStale: Bool

  var body: some View {
    if let range = state.countdown(isStale: isStale) {
      // A set fills up to its target, a rest runs out.
      ProgressView(timerInterval: range, countsDown: state.timer == "rest") {
      } currentValueLabel: {
      }
      .tint(Color.brand)
    } else if state.reachedTarget(isStale: isStale) {
      ProgressView(value: 1).tint(Color.brand)
    }
  }
}

private struct ActionButtons: View {
  let state: LiveWorkoutAttributes.ContentState

  private func label(_ action: String) -> String {
    switch action {
    case "done": return "Done"
    case "start": return "Start"
    case "stop": return "Stop"
    default: return "Skip"
    }
  }

  var body: some View {
    if #available(iOS 17.0, *), state.waitingForApp != true, !state.actions.isEmpty {
      HStack(spacing: 10) {
        ForEach(state.actions, id: \.self) { action in
          Button(intent: LiveWorkoutIntent(action: action, exercise: state.exercise, index: state.index)) {
            Text(label(action)).fontWeight(.semibold).frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          .tint(action == "skip" ? Color.secondary.opacity(0.25) : Color.brand)
          .foregroundStyle(action == "skip" ? Color.primary : Color.white)
        }
      }
    }
  }
}
