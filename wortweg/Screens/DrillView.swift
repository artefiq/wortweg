import SwiftUI
import WortwegCore

/// One pass through a grammar point's drills (0033). Gap drills are typed; order drills are
/// built by tapping tiles. Right answers move on by themselves; wrong ones show the answer,
/// wait, and come back once at the end.
struct DrillView: View {
    let point: GrammarPoint
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var run: DrillRun
    @State private var typed = ""
    @State private var placed: [Int] = []
    @State private var verdict: Bool?
    @State private var shownAt = Date.now
    @State private var newlyMastered = false
    @State private var shake: CGFloat = 0
    /// Right answers in a row, and a counter whose changes play the right-answer pop (0050).
    @State private var combo = 0
    @State private var rightPulse = 0
    @FocusState private var focused: Bool
    @Namespace private var tileSpace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(point: GrammarPoint) {
        self.point = point
        _run = State(initialValue: DrillRun(drills: point.drills))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack {
                Text(point.title).font(.label(15)).opacity(0.7)
                Spacer()
                if !run.isFinished {
                    if combo >= 2 {
                        Text("×\(combo)").font(.displayBold(17)).foregroundStyle(Cheer.glow)
                            .contentTransition(.numericText())
                            .rightPop(rightPulse)
                            .accessibilityLabel("Kombo \(combo)")
                    }
                    Text("\(run.progress.done + 1) / \(run.progress.total)").font(.label(15)).monospacedDigit()
                }
                Button("Tutup", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 17, weight: .black))
                    .frame(width: 44, height: 44)
                    .accessibilityIdentifier("drill.close")
            }
            if let drill = run.current {
                question(drill)
            } else {
                finished
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.top, Spacing.xs)
        .rightGlow(rightPulse)
        .background(Palette.ground)
        .foregroundStyle(Palette.ink)
    }

    // MARK: Question

    @ViewBuilder private func question(_ drill: Drill) -> some View {
        Text(drill.prompt).font(.label(17)).accessibilityIdentifier("drill.prompt")
        switch drill.kind {
        case .gap: gap(drill)
        case .order: order(drill)
        }
        if let verdict {
            feedback(drill, right: verdict)
        }
        Spacer()
        Button {
            verdict == nil ? submit(drill) : next()
        } label: {
            Text(verdict == nil ? "Cek" : "Lanjut").font(.display(24))
                .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
        .disabled(verdict == nil && answer(drill).isEmpty)
        .opacity(verdict == nil && answer(drill).isEmpty ? 0.3 : 1)
        .accessibilityIdentifier("drill.submit")
        .padding(.bottom, Spacing.xs)
    }

    private func gap(_ drill: Drill) -> some View {
        let parts = (drill.sentence ?? "___").components(separatedBy: "___")
        return VStack(alignment: .leading, spacing: Spacing.s) {
            Text("\(parts.first ?? "")____\(parts.last ?? "")").font(.display(28)).kerning(-1)
                .modifier(Shake(travel: shake))
            // The same filled field and ä ö ü ß keys as the card answers (AnswerBar), so the
            // field reads as a field in both themes; a bare underline looked like nothing.
            TextField(
                "", text: $typed,
                prompt: Text("Ketik jawaban").foregroundStyle(Palette.ink.opacity(0.4))
            )
            .font(.displayBold(22))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focused)
            .submitLabel(.done)
            .onSubmit { verdict == nil ? submit(drill) : next() }
            // Stays enabled while the answer shows, so the keyboard never drops between drills.
            .onChange(of: typed) { old, _ in if verdict != nil { typed = old } }
            .padding(.horizontal, Spacing.s)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(
                Palette.ground.mix(with: Palette.ink, by: 0.08),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .rightPop(rightPulse)
            .accessibilityIdentifier("drill.field")
            .onAppear { focused = true }
            if verdict == nil { extraKeys }
        }
    }

    private var extraKeys: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(["ä", "ö", "ü", "ß"], id: \.self) { key in
                Button {
                    typed += key
                } label: {
                    Text(key).font(.displayBold(20)).frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(
                    KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink, radius: 12, depth: Spacing.xxs))
            }
        }
    }

    /// Tapped tiles fly up onto one underline per word; tapping a placed tile sends it back.
    /// Each tile leaves a dashed outline behind so the bank never reflows.
    private func order(_ drill: Drill) -> some View {
        let tiles = drill.tiles
        return VStack(alignment: .leading, spacing: Spacing.l) {
            FlowLayout(spacing: Spacing.xs) {
                ForEach(tiles.indices, id: \.self) { slot in
                    if slot < placed.count {
                        tile(tiles[placed[slot]], index: placed[slot])
                            .rightPop(rightPulse, delay: Double(slot) * 0.06)
                    } else {
                        emptySlot
                    }
                }
                if !drill.closing.isEmpty && placed.count == tiles.count {
                    Text(drill.closing).font(.display(28)).frame(minHeight: 56).padding(.bottom, Spacing.xs)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(Shake(travel: shake))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("drill.built")
            FlowLayout(spacing: Spacing.xs) {
                ForEach(tiles.indices, id: \.self) { index in
                    if placed.contains(index) {
                        ghost(tiles[index])
                    } else {
                        tile(tiles[index], index: index)
                    }
                }
            }
            if !placed.isEmpty && verdict == nil {
                Button("Hapus", systemImage: "delete.left") { move { placed.removeAll() } }.font(.label(15))
            }
        }
    }

    private func tile(_ word: String, index: Int) -> some View {
        Button {
            move {
                if let at = placed.firstIndex(of: index) { placed.remove(at: at) } else { placed.append(index) }
            }
        } label: {
            Text(word).font(.displayBold(20)).padding(.horizontal, Spacing.s).frame(minHeight: 56)
        }
        .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink, radius: 16))
        .disabled(verdict != nil)
        .matchedGeometryEffect(id: index, in: tileSpace)
        .accessibilityIdentifier("drill.tile.\(index)")
    }

    /// Where a placed tile was: same size, so the rest of the bank stays put.
    private func ghost(_ word: String) -> some View {
        Text(word).font(.displayBold(20)).padding(.horizontal, Spacing.s).frame(minHeight: 56)
            .hidden()
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Palette.ink.opacity(0.2), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }
            .padding(.bottom, Spacing.xs)
            .accessibilityHidden(true)
    }

    /// One underline per word still to place, at a tile's height so the row does not jump.
    private var emptySlot: some View {
        Rectangle().fill(Palette.ink.opacity(0.35)).frame(width: 56, height: 3)
            .frame(height: 56, alignment: .bottom)
            .padding(.bottom, Spacing.xs)
            .accessibilityHidden(true)
    }

    private func move(_ change: () -> Void) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.3), change)
    }

    private func feedback(_ drill: Drill, right: Bool) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(right ? "Benar" : "Jawabannya:").font(.label(15))
            Text(drill.solution).font(.displayBold(20))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("drill.feedback")
    }

    private func answer(_ drill: Drill) -> String {
        switch drill.kind {
        case .gap: typed
        case .order: placed.map { drill.tiles[$0] }.joined(separator: " ")
        }
    }

    private func submit(_ drill: Drill) {
        let given = answer(drill)
        guard !given.isEmpty else { return }
        let right = drill.check(given)
        verdict = right
        store.addStudy(min(Date.now.timeIntervalSince(shownAt), StrandTime.cardCap), to: .form)
        Speaker.shared.say(drill.solution)
        if right {
            combo += 1
            rightPulse += 1
            Cheer.right(.typed, combo: combo)
            Task {
                try? await Task.sleep(for: .milliseconds(900))
                if verdict == true, run.current?.id == drill.id { next() }
            }
        } else {
            combo = 0
            Haptics.shared.wrong()
            Sounds.shared.play(.miss)
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
        }
    }

    private func next() {
        guard let right = verdict else { return }
        run.answer(right: right)
        verdict = nil
        typed = ""
        placed = []
        shownAt = .now
        if run.current?.kind == .gap { focused = true }
        if run.isFinished {
            newlyMastered = store.recordGrammar(point, score: run.score)
            if newlyMastered { Haptics.shared.celebrate() }
        }
    }

    // MARK: Finished

    private var finished: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Spacer()
            Text("\(Int((run.score * 100).rounded()))%").font(.display(120)).kerning(-6)
                .accessibilityIdentifier("drill.score")
            Text(
                run.score >= Units.masteredAt
                    ? (newlyMastered
                        ? String(localized: "Dikuasai! Titik ini terisi di peta.")
                        : String(localized: "Masih dikuasai."))
                    : String(localized: "Benar di percobaan pertama. \(Int(Units.masteredAt * 100))% untuk menguasai.")
            )
            .font(.label(17))
            Spacer()
            Button {
                run = DrillRun(drills: point.drills)
                combo = 0
                newlyMastered = false
                shownAt = .now
            } label: {
                Text("Ulangi").font(.displayBold(20)).frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
            Button {
                dismiss()
            } label: {
                Text("Selesai").font(.display(24)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            .accessibilityIdentifier("drill.done")
            .padding(.bottom, Spacing.xs)
        }
    }
}

/// Lays children out in rows, wrapping when a row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(subviews, width: proposal.width ?? .infinity)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.items {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private func rows(_ subviews: Subviews, width: CGFloat) -> [(items: [Int], width: CGFloat, height: CGFloat)] {
        var rows: [(items: [Int], width: CGFloat, height: CGFloat)] = []
        var current: (items: [Int], width: CGFloat, height: CGFloat) = ([], 0, 0)
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.items.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.items.isEmpty {
                rows.append(current)
                current = ([index], size.width, size.height)
            } else {
                current = (current.items + [index], needed, max(current.height, size.height))
            }
        }
        if !current.items.isEmpty { rows.append(current) }
        return rows
    }
}
