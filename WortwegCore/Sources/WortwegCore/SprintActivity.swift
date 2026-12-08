import Foundation

#if os(iOS)
    import ActivityKit

    /// The Live Activity of a running sprint, shared by the app (starts, updates, ends it) and the
    /// widget extension (draws it). It shows progress and the combo, and counts time up, never down:
    /// no countdown pressure (0006, 0038).
    public struct SprintActivityAttributes: ActivityAttributes {
        public struct ContentState: Codable, Hashable, Sendable {
            public var done: Int
            public var total: Int
            public var combo: Int
            public init(done: Int, total: Int, combo: Int) {
                self.done = done
                self.total = total
                self.combo = combo
            }
            public var fraction: Double { total == 0 ? 0 : min(Double(done) / Double(total), 1) }
        }

        /// "Kartu", "Kalimat" or "Kilat".
        public var title: String
        public var startedAt: Date
        public init(title: String, startedAt: Date) {
            self.title = title
            self.startedAt = startedAt
        }
    }
#endif
