import SwiftUI

/// List of setup guides for Google Home and Nest devices.
struct SetupGuidesView: View {
    @State private var showChecklist = false

    var body: some View {
        List {
            Section {
                Button { showChecklist.toggle() } label: {
                    HStack(spacing: 14) {
                        IconBadge(symbol: "checklist", color: Palette.green, size: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Before you start").font(.headline).foregroundStyle(.primary)
                            Text("6 checks that fix most setup problems").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: showChecklist ? "chevron.up" : "chevron.down")
                            .font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                    }
                }
                if showChecklist {
                    ForEach(Array(SetupGuides.beforeYouStart.enumerated()), id: \.offset) { index, item in
                        NumberedRow(number: index + 1, text: item, color: Palette.color(at: index))
                    }
                }
            }

            ForEach(Array(SetupGuides.groups.enumerated()), id: \.element.id) { groupIndex, group in
                Section(group.title) {
                    ForEach(Array(group.guides.enumerated()), id: \.element.id) { index, guide in
                        NavigationLink { SetupGuideDetailView(guide: guide, color: color(groupIndex, index)) } label: {
                            HStack(spacing: 14) {
                                IconBadge(symbol: guide.symbol, color: color(groupIndex, index), size: 42)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(guide.title).font(.body.weight(.semibold))
                                    Text(guide.models.prefix(3).joined(separator: ", ") + (guide.models.count > 3 ? "…" : ""))
                                        .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }

            Section {
                Link(destination: SetupGuides.helpCenter) {
                    Label("Google Home & Nest Help Center", systemImage: "safari")
                }
            } footer: {
                Text("Short summaries of Google's help pages. Apps and steps change over time, so each guide links to the official page. Google, Google Home, Google Nest, Chromecast and Google TV are trademarks of Google LLC. Voice Home is not affiliated with Google.")
            }
        }
        .navigationTitle("Device setup guides")
    }

    private func color(_ group: Int, _ index: Int) -> Color {
        Palette.color(at: group * 2 + index)
    }
}

struct SetupGuideDetailView: View {
    let guide: SetupGuide
    let color: Color

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        IconBadge(symbol: guide.symbol, color: color, size: 56)
                        Text(guide.title).font(.title3.bold())
                    }
                    Text(guide.intro).foregroundStyle(.secondary)
                    FlowChips(items: guide.models, color: color)
                }
                .padding(.vertical, 6)
            }

            Section("Steps") {
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    NumberedRow(number: index + 1, text: step, color: Palette.color(at: index))
                }
            }

            if !guide.tips.isEmpty {
                Section("Tips") {
                    ForEach(guide.tips, id: \.self) { tip in
                        Label {
                            Text(tip)
                        } icon: {
                            Image(systemName: "lightbulb.fill").foregroundStyle(Palette.yellow)
                        }
                    }
                }
            }

            if let tip = guide.voiceHomeTip {
                Section("Then in Voice Home") {
                    Label {
                        Text(tip)
                    } icon: {
                        Image(systemName: "sparkles").foregroundStyle(Palette.purple)
                    }
                }
            }

            Section {
                Link(destination: guide.officialURL) {
                    Label("Open Google's official guide", systemImage: "safari")
                }
                Link(destination: URL(string: "https://apps.apple.com/app/id680819774")!) {
                    Label("Get the Google Home app", systemImage: "arrow.down.app")
                }
            } footer: {
                Text("Steps can change when Google updates its apps. If something looks different, follow the official guide.")
            }
        }
        .navigationTitle(guide.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct NumberedRow: View {
    let number: Int
    let text: String
    let color: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(color, in: Circle())
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(number). \(text)")
    }
}

/// Model names as small coloured chips that wrap onto new lines.
private struct FlowChips: View {
    let items: [String]
    let color: Color

    var body: some View {
        WrapLayout(spacing: 6) {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(color)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(color.opacity(0.12), in: Capsule())
            }
        }
    }
}

private struct WrapLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
