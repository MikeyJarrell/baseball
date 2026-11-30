// Their lineup, which starts from every name on their saved roster (or, for a team with no
// saved names, numbers typed in batting order).
//
// - Names and numbers, from their saved roster: the batting order from the last game against
//   them (or their whole roster), dragged into order, with a minus to take someone out. Each
//   row has the player's jersey number as a box to type in; tapping the name types in it too.
// - Numbers only: jersey numbers typed in batting order. A number that matches their saved
//   roster is that player, so names carry over; a blank is "Batter 4" until named.
//
// Numbers typed here are saved back to that opponent's roster after "Play ball".

import SwiftUI
import Model
import DesignSystem

/// The fifth pregame step: their batting order.
struct TheirLineupStep: View {
    @Binding var draft: PregameDraft
    var onNext: () -> Void

    /// The player whose name and number are open to fix.
    @State private var editing: Player?
    /// The number box being typed in: a saved player's id, or a numbers-only entry's id.
    @FocusState private var focusedNumber: PlayerID?
    @Environment(\.dynamicTypeSize) private var typeSize

    private var team: Team { draft.opponent ?? Team(id: draft.newOpponentID, name: "Opponent") }
    private var theirs: TheirLineup { draft.theirs }

    var body: some View {
        StepPage(step: .theirs, title: "\(team.name) lineup", buttonTitle: "Next: \(team.name) fielders",
                 blockedReason: theirs.battingOrder(for: team).isEmpty ? "Add at least one hitter." : nil,
                 hidesButton: focusedNumber != nil,
                 onButton: onNext) {
            switch theirs.mode {
            case .names: namesSection; benchSection
            case .numbers: numbersSection
            }
        }
        .sheet(item: $editing) { player in
            PlayerEditSheet(player: player, onSave: { draft.theirs.update($0); editing = nil }, onCancel: { editing = nil })
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedNumber = nil }
            }
        }
    }

    /// A box for a jersey number: digits only, with the number pad.
    private func numberBox(_ text: Binding<String>, focus id: PlayerID, label: String) -> some View {
        HStack(spacing: 2) {
            Text("#").foregroundStyle(ScorebookColor.textSecondary)
            TextField("No.", text: text)
                .keyboardType(.numberPad)
                .focused($focusedNumber, equals: id)
                .accessibilityLabel(Text(label))
        }
        .font(ScorebookFont.headline.monospacedDigit())
        .padding(.horizontal, Spacing.small)
        // Wider at the largest text sizes, where the box has a line of its own.
        .frame(width: typeSize.isAccessibilitySize ? 150 : 76)
        .frame(minHeight: 40)
        .background(ScorebookColor.surfaceSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: Names and numbers

    private var namesSection: some View {
        Section {
            ForEach(Array(theirs.battingOrder(for: team).enumerated()), id: \.element) { index, id in
                if let player = theirs.roster(for: team).first(where: { $0.id == id }) {
                    let box = numberBox(Binding(get: { theirs.numberEdits[id] ?? player.number ?? "" },
                                                set: { draft.theirs.setNumber($0, for: id) }),
                                        focus: id, label: "Number for \(player.displayName)")
                    let remove = RemoveButton(label: "Take \(player.displayName) out of their batting order") {
                        draft.theirs.namedOrder.removeAll { $0 == id }
                    }
                    let isNonRunner = theirs.nonRunners.contains(id)
                    let nonRunner = Button(isNonRunner ? "NR" : "Runs") { draft.theirs.toggleNonRunner(id) }
                        .buttonStyle(ChipStyle(isOn: isNonRunner, onColor: ScorebookColor.sequenceBadge, onText: ScorebookColor.onStrike))
                        .fixedSize()
                        .accessibilityLabel(Text("Designated non-runner"))
                        .accessibilityValue(Text(isNonRunner ? "On" : "Off"))
                    // Tapping the name opens their name, number and batting side to fix.
                    let name = Button { editing = player } label: {
                        Group {
                            if let name = player.name, !name.isEmpty {
                                Text(name)
                            } else {
                                Text("Name unknown").foregroundStyle(ScorebookColor.textSecondary)
                            }
                        }
                        .font(ScorebookFont.headline)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Edit name and number"))
                    HStack(spacing: Spacing.small) {
                        OrderNumber(spot: index + 1)
                        // At the largest text sizes the name gets its own line, with the number
                        // box and the minus button under it; the drag handle gives up its room.
                        if typeSize.isAccessibilitySize {
                            VStack(alignment: .leading, spacing: Spacing.extraSmall) {
                                name
                                HStack(spacing: Spacing.small) { box; nonRunner; remove }
                            }
                        } else {
                            Grip()
                            box
                            name
                            nonRunner
                            remove
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityAction(named: Text("Move up")) { move(id, by: -1) }
                    .accessibilityAction(named: Text("Move down")) { move(id, by: 1) }
                    .cardRow()
                }
            }
            .onMove { draft.theirs.namedOrder.move(fromOffsets: $0, toOffset: $1) }

            NewPlayerRow { number, name in draft.theirs.addNewHitter(name: name, number: number) }
        } header: {
            SectionHeader(title: "Batting order · \(theirs.battingOrder(for: team).count)")
        } footer: {
            Text("Hold a row and drag to reorder.")
                .font(ScorebookFont.caption)
                .foregroundStyle(ScorebookColor.textSecondary)
        }
    }

    /// Their players not batting, each with a Bat button, as on our batting order.
    private var benchSection: some View {
        Section {
            let bench = theirs.roster(for: team).filter { player in
                !theirs.battingOrder(for: team).contains(player.id) && (player.placeholder == nil || !player.isUnnamed)
            }
            if bench.isEmpty {
                Text("Everyone is batting.")
                    .font(ScorebookFont.body)
                    .foregroundStyle(ScorebookColor.textSecondary)
                    .cardRow()
            }
            ForEach(bench) { player in
                HStack(spacing: Spacing.medium) {
                    // Tapping the name opens their name and number to fix, batting or not.
                    Button { editing = player } label: {
                        Text(PregameWording.theirHitter(player)).font(ScorebookFont.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Edit name and number"))
                    Button { draft.theirs.addToNamedOrder(player.id) } label: { Label("Bat", systemImage: "plus") }
                        .buttonStyle(ChipStyle())
                        .accessibilityLabel(Text("Add \(player.displayName) to the batting order"))
                }
                .frame(minHeight: 44)
                .cardRow()
            }
        } header: {
            SectionHeader(title: "Bench")
        }
    }

    /// Moves one of their named hitters up or down a spot, for VoiceOver.
    private func move(_ id: PlayerID, by step: Int) {
        guard let from = draft.theirs.namedOrder.firstIndex(of: id),
              draft.theirs.namedOrder.indices.contains(from + step) else { return }
        draft.theirs.namedOrder.swapAt(from, from + step)
    }

    // MARK: Numbers only

    private var numbersSection: some View {
        Section {
            ForEach(Array(theirs.numbers.enumerated()), id: \.element.id) { index, entry in
                let box = numberBox(Binding(get: { draft.theirs.numbers.first { $0.id == entry.id }?.number ?? "" },
                                            set: { draft.theirs.setNumber($0, forEntry: entry.id) }),
                                    focus: entry.id, label: "Number for hitter \(index + 1)")
                let remove = RemoveButton(label: "Take hitter \(index + 1) out of their batting order") {
                    draft.theirs.numbers.removeAll { $0.id == entry.id }
                }
                let name = Button { focusedNumber = entry.id } label: {
                    Text(matchedName(entry) ?? (entry.number.isEmpty ? "Batter \(index + 1)" : ""))
                        .font(ScorebookFont.body)
                        .foregroundStyle(ScorebookColor.textSecondary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                HStack(spacing: Spacing.small) {
                    OrderNumber(spot: index + 1)
                    // At the largest text sizes the number box and minus button get a line of
                    // their own, with the matched name under them.
                    if typeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: Spacing.extraSmall) {
                            HStack(spacing: Spacing.small) { box; remove }
                            name
                        }
                    } else {
                        Grip()
                        box
                        name
                        remove
                    }
                }
                .cardRow()
            }
            .onMove { draft.theirs.numbers.move(fromOffsets: $0, toOffset: $1) }

            AddRow(title: "Add a hitter") {
                draft.theirs.addNumber()
                focusedNumber = draft.theirs.numbers.last?.id
            }
            .cardRow()
            .moveDisabled(true)
        } header: {
            SectionHeader(title: "Batting order · \(theirs.numbers.count)")
        } footer: {
            Text("Hold a row and drag to reorder.")
                .font(ScorebookFont.caption)
                .foregroundStyle(ScorebookColor.textSecondary)
        }
    }

    /// The saved player a typed number matches, if any: "Marcus Hale".
    private func matchedName(_ entry: NumberEntry) -> String? {
        guard !entry.number.isEmpty else { return nil }
        return team.roster.first { $0.number == entry.number }?.name
    }
}
