import ActivityKit
import SwiftUI
import WidgetKit
import WortwegCore

/// The running sprint on the Lock Screen and in the Dynamic Island (0038): cards done, the combo,
/// and time counting up. Spacing follows the app's 4/8/16 scale.
struct SprintActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SprintActivityAttributes.self) { context in
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.attributes.title).font(.system(size: 15, weight: .heavy))
                    Text("\(context.state.done)/\(context.state.total)")
                        .font(.system(size: 40, weight: .black).width(.expanded))
                        .contentTransition(.numericText(value: Double(context.state.done)))
                    ProgressView(value: context.state.fraction).tint(.primary)
                }
                VStack(alignment: .trailing, spacing: 4) {
                    if context.state.combo > 1 {
                        Text("×\(context.state.combo)").font(.system(size: 24, weight: .black).width(.expanded))
                    }
                    Text(timerInterval: context.attributes.startedAt...Date.distantFuture, countsDown: false)
                        .font(.system(size: 15, weight: .heavy).monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(.systemBackground))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.title).font(.system(size: 15, weight: .heavy))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.combo > 1 {
                        Text("×\(context.state.combo)").font(.system(size: 15, weight: .black))
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(context.state.done) dari \(context.state.total) kartu")
                            .font(.system(size: 17, weight: .black).width(.expanded))
                        ProgressView(value: context.state.fraction).tint(.white)
                    }
                }
            } compactLeading: {
                Text("\(context.state.done)/\(context.state.total)").font(.system(size: 13, weight: .black))
            } compactTrailing: {
                ProgressView(value: context.state.fraction)
                    .progressViewStyle(.circular)
                    .tint(.white)
            } minimal: {
                Text("\(context.state.done)").font(.system(size: 13, weight: .black))
            }
        }
    }
}
