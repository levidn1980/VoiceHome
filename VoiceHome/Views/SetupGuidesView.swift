import SwiftUI

// MARK: - Data types

struct SetupStep: Hashable {
    let title: String
    let detail: String
    let symbol: String
    let badge: String
    /// Shows a button that opens the Google Home app's App Store page.
    var appLink = false
}

struct SetupDevice: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let models: [String]
    let steps: [SetupStep]
    let tips: [String]
    let officialURL: URL
    let voiceHomeTip: String?
}

// MARK: - Pick a device

struct SetupGuidesView: View {
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("What are you setting up?")
                    .font(.title2.bold())
                    .padding(.top, 4)

                NavigationLink {
                    SetupWizardView(title: "Before you start", steps: SetupGuides.beforeYouStart,
                                    color: Palette.green, device: nil)
                } label: {
                    HStack(spacing: 12) {
                        IconBadge(symbol: "checklist", color: .white, size: 44)
                            .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Before you start").font(.headline)
                            Text("Quick checks on your iPhone").font(.subheadline).opacity(0.9)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.headline)
                    }
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(Palette.green.gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(SetupGuides.devices.enumerated()), id: \.element.id) { index, device in
                        NavigationLink {
                            SetupWizardView(title: device.name, steps: device.steps,
                                            color: Palette.color(at: index), device: device)
                        } label: {
                            DeviceTile(device: device, color: Palette.color(at: index))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("Short summaries of Google's help pages. Each device links to the official guide. Google, Google Home, Google Nest, Chromecast and Google TV are trademarks of Google LLC. Home Helper is not affiliated with Google.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
        }
        .background(Color.screenBackground)
        .navigationTitle("Set up a device")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DeviceTile: View {
    let device: SetupDevice
    let color: Color

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: device.symbol)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            Text(device.name)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the setup steps")
    }
}

// MARK: - One step at a time

struct SetupWizardView: View {
    let title: String
    let steps: [SetupStep]
    let color: Color
    let device: SetupDevice?
    var startPage = 0

    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    @State private var didStart = false

    private var pageCount: Int { steps.count + 1 }   // last page = "Done"
    private var isDone: Bool { page >= steps.count }

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(min(page + 1, pageCount)), total: Double(pageCount))
                .tint(color)
                .padding(.horizontal, 20)
                .padding(.top, 8)

            TabView(selection: $page) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    StepPage(step: step, number: index + 1, total: steps.count, color: color, active: page == index)
                        .tag(index)
                }
                DonePage(device: device, color: color)
                    .tag(steps.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: page)

            HStack(spacing: 12) {
                if page > 0 {
                    Button {
                        page -= 1
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(color)
                    }
                    .frame(maxWidth: 130)
                }
                Button {
                    if isDone { dismiss() } else { page += 1 }
                } label: {
                    Text(isDone ? "Finish" : (page == steps.count - 1 ? "Done" : "Next"))
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(color.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .padding(.top, 4)
        }
        .background(Color.screenBackground)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !didStart { didStart = true; page = min(startPage, steps.count) }
        }
    }
}

private struct StepIllustration: View {
    let symbol: String
    let badge: String
    let color: Color
    let active: Bool

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: 44, style: .continuous)
                    .fill(color.gradient)
                Circle()
                    .fill(.white.opacity(0.12))
                    .frame(width: 170, height: 170)
                    .offset(x: -60, y: -70)
                Circle()
                    .fill(.white.opacity(0.10))
                    .frame(width: 120, height: 120)
                    .offset(x: 80, y: 80)
                Image(systemName: symbol)
                    .font(.system(size: 92, weight: .semibold))
                    .foregroundStyle(.white)
                    .symbolEffect(.bounce, value: active)
            }
            .frame(width: 230, height: 230)
            .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))

            Image(systemName: badge)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 74, height: 74)
                .background(.white, in: Circle())
                .overlay(Circle().stroke(color.opacity(0.25), lineWidth: 3))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                .offset(x: 18, y: 18)
        }
        .padding(.trailing, 18)
        .padding(.bottom, 18)
        .accessibilityHidden(true)
    }
}

private struct StepPage: View {
    let step: SetupStep
    let number: Int
    let total: Int
    let color: Color
    let active: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Spacer(minLength: 8)
                StepIllustration(symbol: step.symbol, badge: step.badge, color: color, active: active)
                Text(step.title)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                Text(step.detail)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                if step.appLink {
                    Link(destination: SetupGuides.googleHomeApp) {
                        Label("Get Google Home on the App Store", systemImage: "arrow.down.app.fill")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .frame(minHeight: 50)
                            .foregroundStyle(color)
                            .background(color.opacity(0.14), in: Capsule())
                    }
                    .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
        }
    }
}

private struct DonePage: View {
    let device: SetupDevice?
    let color: Color

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                StepIllustration(symbol: "checkmark", badge: "party.popper.fill", color: Palette.green, active: true)
                    .padding(.top, 8)
                Text(device == nil ? "You're ready!" : "All set!")
                    .font(.title.bold())
                Text(device == nil ? "Now pick the device you want to set up." : "Say “What time is it?” to test it.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if let device {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("If something goes wrong", systemImage: "lightbulb.fill")
                            .font(.headline)
                            .foregroundStyle(Palette.orange)
                        ForEach(device.tips, id: \.self) { tip in
                            Text("• " + tip).font(.body)
                        }
                        if let tip = device.voiceHomeTip {
                            Label(tip, systemImage: "speaker.wave.2.fill")
                                .font(.body)
                                .foregroundStyle(color)
                                .padding(.top, 4)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(spacing: 0) {
                        Link(destination: device.officialURL) {
                            Label("Google's official guide", systemImage: "arrow.up.right.square")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                        }
                        Divider().padding(.leading, 16)
                        Link(destination: SetupGuides.googleHomeApp) {
                            Label("Get the Google Home app", systemImage: "arrow.down.app")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                        }
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(color)
                    .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
    }
}
