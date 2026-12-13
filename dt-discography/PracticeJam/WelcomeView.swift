import SwiftUI

struct WelcomeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var jam = PracticeJam()
    @State private var showsArtist = false

    private let mint = Color(red: 0.42, green: 0.98, blue: 0.79)

    var body: some View {
        NavigationStack {
            ScrollView {
                welcomeContent
                    .padding(.horizontal, 24)
                    .padding(.vertical, verticalSizeClass == .compact ? 16 : 32)
                    .frame(maxWidth: .infinity)
            }
            .background {
                RadialGradient(
                    colors: [Color(red: 0.10, green: 0.21, blue: 0.22), Color(red: 0.035, green: 0.055, blue: 0.085)],
                    center: .topTrailing, startRadius: 0, endRadius: 520
                )
                .ignoresSafeArea()
            }
            .toolbar(.hidden, for: .navigationBar)
            .onDisappear { jam.stop() }
            .sheet(isPresented: $showsArtist) {
                ArtistView()
                    .safeAreaInset(edge: .top, alignment: .trailing) {
                        Button("Done") { showsArtist = false }
                            .padding()
                    }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { jam.stop() }
        }
    }

    @ViewBuilder private var welcomeContent: some View {
        if verticalSizeClass == .compact {
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 16) {
                    heading
                    explore
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                instrument
                    .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: 840)
        } else {
            VStack(alignment: .leading, spacing: 28) {
                heading
                instrument
                explore
            }
            .frame(maxWidth: 560)
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("THE PLAY ROOM", systemImage: "waveform")
                .font(.caption.monospaced().weight(.semibold))
                .tracking(3)
                .foregroundStyle(mint)
                .accessibilityHidden(true)

            Text("Practice Jam")
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .accessibilityAddTraits(.isHeader)

            Text("Play a phrase. Hear one back.")
                .font(.title3.weight(.medium))
        }
    }

    private var instrument: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(status)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("jamStatus")

            keyboard
            controls

            if let error = jam.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.045))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.white.opacity(0.12))
                .allowsHitTesting(false)
        }
    }

    private var keyboard: some View {
        HStack(spacing: 6) {
            ForEach(Array(zip(PracticeJam.pitches, ["C", "D", "E", "G", "A"])), id: \.0) { pitch, name in
                Button {
                    jam.play(pitch)
                } label: {
                    Text(name)
                        .font(.subheadline.monospaced().bold())
                        .frame(maxWidth: .infinity, minHeight: 84, alignment: .bottom)
                        .padding(.bottom, 12)
                        .background {
                            RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.09))
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play \(name)")
                .accessibilityIdentifier("jamKey\(pitch)")
            }
        }
        .foregroundStyle(jam.canPlay ? mint : Color.white.opacity(0.35))
        .disabled(!jam.canPlay)
    }

    @ViewBuilder private var controls: some View {
        if jam.phase == .ready {
            Button {
                jam.start()
            } label: {
                Label(jam.hasRecording ? "Go again" : "Start a 30-second jam", systemImage: "play.fill")
                    .frame(maxWidth: .infinity, minHeight: 32)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 12))
            .tint(mint)
            .foregroundStyle(.black)
            .accessibilityIdentifier("startJam")

            Button {
                if jam.hasRecording { jam.replay() } else { jam.demo() }
            } label: {
                Label(
                    jam.hasRecording ? "Play it back" : "Hear a demo",
                    systemImage: jam.hasRecording ? "arrow.counterclockwise" : "headphones"
                )
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(mint)
            .accessibilityIdentifier(jam.hasRecording ? "replayJam" : "demoJam")
        } else {
            Button {
                jam.stop()
            } label: {
                Label("Stop", systemImage: "stop.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("stopJam")
        }
    }

    private var status: String {
        switch jam.phase {
        case .ready: "Tap any key to try it. Replies are generated by the app."
        case .countIn: "Listen for the four-beat count-in."
        case .play: "Your turn · Round \(jam.round) of 3"
        case .reply: "Listen to the reply · Round \(jam.round) of 3"
        case .demo: "Playing the demo…"
        case .playback: "Playing your jam…"
        }
    }

    private var explore: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Explore Jordan Rudess")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            NavigationLink {
                DiscographyView()
            } label: {
                exploreRow("Discography", icon: "opticaldisc", arrow: "chevron.right")
            }
            Button {
                jam.stop()
                showsArtist = true
            } label: {
                exploreRow("Artist profile", icon: "person.crop.circle", arrow: "chevron.right")
            }
            Link(destination: URL(string: "https://www.jordanrudess.com/wizdom-music/")!) {
                exploreRow("Wizdom Music apps", icon: "square.grid.2x2", arrow: "arrow.up.right")
            }
            .simultaneousGesture(TapGesture().onEnded { jam.stop() })
        }
        .buttonStyle(.plain)
    }

    private func exploreRow(_ title: String, icon: String, arrow: String) -> some View {
        HStack(spacing: 12) {
            Label(title, systemImage: icon)
            Spacer()
            Image(systemName: arrow)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background {
            RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06))
        }
        .contentShape(Rectangle())
    }
}

#Preview {
    WelcomeView()
}
