//
//  MeterScreen.swift
//  AudioDecibels
//
//  Pantalla principal compartida entre iOS y macOS.
//

#if !os(watchOS)
import SwiftUI
import AVFoundation

struct MeterScreen: View {
    @StateObject private var audioManager = AudioManager()
    @AppStorage("recordingConsentGiven") private var recordingConsentGiven = false
    @State private var showSettings = false
    @State private var showRecordings = false
    @State private var showRecordingConsent = false
    @State private var showPermissionAlert = false
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isWide: Bool { sizeClass == .regular }
#else
    private let isWide = false
#endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    gaugeCard
                    controls
                    StatisticsRow(audioManager: audioManager)
                        .padding(.vertical, 12)
                        .cardBackground()
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Last minute", systemImage: "waveform.path.ecg")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        LevelHistoryChart(samples: audioManager.history)
                            .frame(height: isWide ? 220 : 120)
                    }
                    .padding()
                    .cardBackground()
                    Text("Readings are approximate and depend on the microphone of your device. Use calibration in Settings to adjust them against a reference meter.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
                .frame(maxWidth: isWide ? 720 : 560)
                .frame(maxWidth: .infinity)
            }
            .background(backgroundColor.ignoresSafeArea())
            .navigationTitle(Text("Decibel Meter"))
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        showRecordings = true
                    } label: {
                        Label("Recordings", systemImage: "list.bullet")
                    }
                    Button {
                        showSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(audioManager: audioManager)
            }
            .sheet(isPresented: $showRecordings) {
                RecordingsView(store: audioManager.recordings)
            }
            .alert("Record audio?", isPresented: $showRecordingConsent) {
                Button("Allow recording") {
                    recordingConsentGiven = true
                    audioManager.startRecording()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("While recording is on, the sound captured by the microphone is saved as an audio file on this device only. It is never uploaded. You can stop and delete recordings at any time.")
            }
            .alert("Microphone access denied", isPresented: $showPermissionAlert) {
                Button("Open Settings") { audioManager.openMicrophonePrivacyPane() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Allow microphone access in Settings so the app can measure the sound level around you.")
            }
            .alert("Something went wrong", isPresented: Binding(
                get: { audioManager.lastError != nil },
                set: { if !$0 { audioManager.lastError = nil } })) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(audioManager.lastError ?? "")
            }
#if DEBUG
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-ShowSettings") { showSettings = true }
                if args.contains("-ShowRecordings") { showRecordings = true }
            }
#endif
            .onChange(of: audioManager.permission) { _, newValue in
                if newValue == .denied { showPermissionAlert = true }
            }
        }
#if os(macOS)
        .frame(minWidth: 400, idealWidth: 460, minHeight: 640, idealHeight: 860)
#endif
    }

    private var level: Double { audioManager.decibels }

    private var gaugeCard: some View {
        VStack(spacing: 12) {
            DecibelGaugeView(decibels: level,
                             unit: audioManager.weighting.unit,
                             isActive: audioManager.isMonitoring)
                .frame(maxWidth: isWide ? 380 : 250)
                .padding(.bottom, -24)

            if audioManager.isMonitoring {
                Text(NoiseLevel.description(for: level))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(NoiseLevel.color(for: level))
                    .animation(.default, value: Int(level / 5))
                Label(NoiseLevel.exposureText(for: level),
                      systemImage: level >= 85 ? "exclamationmark.triangle.fill" : "ear")
                    .font(.subheadline)
                    .foregroundStyle(level >= 85 ? .orange : .secondary)
                HStack(spacing: 16) {
                    Label(Duration.seconds(audioManager.elapsed).formatted(.time(pattern: .minuteSecond)),
                          systemImage: "timer")
                    if audioManager.isRecording {
                        Label("Recording", systemImage: "record.circle")
                            .foregroundStyle(.red)
                            .symbolEffect(.pulse)
                    }
                }
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
            } else {
                Text(audioManager.permission == .denied
                     ? "Microphone access is needed to measure sound."
                     : "Press Start to measure the sound around you.")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .cardBackground()
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button {
                if audioManager.permission == .denied {
                    showPermissionAlert = true
                } else {
                    audioManager.toggleMonitoring()
                }
            } label: {
                Label(audioManager.isMonitoring ? "Stop" : "Start",
                      systemImage: audioManager.isMonitoring ? "stop.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .meterButtonStyle(prominent: true, color: audioManager.isMonitoring ? .red : .green)
            .keyboardShortcut(.space, modifiers: [])

            Button {
                if audioManager.isRecording {
                    audioManager.stopRecording()
                } else if recordingConsentGiven {
                    audioManager.startRecording()
                } else {
                    showRecordingConsent = true
                }
            } label: {
                Label(audioManager.isRecording ? "Save" : "Record",
                      systemImage: audioManager.isRecording ? "square.and.arrow.down" : "record.circle")
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity)
            }
            .meterButtonStyle(prominent: false, color: .red)
            .disabled(!audioManager.isMonitoring)

            Button {
                audioManager.resetStatistics()
            } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
                    .labelStyle(.iconOnly)
            }
            .meterButtonStyle(prominent: false, color: .accentColor)
            .accessibilityLabel(Text("Reset statistics"))
        }
        .controlSize(.large)
        .font(.headline)
    }

    private var backgroundColor: Color {
#if os(macOS)
        Color(nsColor: .windowBackgroundColor)
#else
        Color(uiColor: .systemGroupedBackground)
#endif
    }
}

private struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
#if os(macOS)
                    .fill(Color.primary.opacity(0.05))
#else
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
#endif
            }
    }
}

extension View {
    func cardBackground() -> some View { modifier(CardBackground()) }

    @ViewBuilder
    func meterButtonStyle(prominent: Bool, color: Color) -> some View {
#if os(macOS)
        self.buttonStyle(MacMeterButtonStyle(prominent: prominent, color: color))
#else
        if prominent {
            self.buttonStyle(.borderedProminent).tint(color)
        } else {
            self.buttonStyle(.bordered).tint(color)
        }
#endif
    }
}

#if os(macOS)
/// En macOS los botones con color se vuelven grises cuando la ventana no está activa;
/// este estilo mantiene los colores del medidor siempre visibles.
private struct MacMeterButtonStyle: ButtonStyle {
    var prominent: Bool
    var color: Color
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .foregroundStyle(prominent ? Color.white : color)
            .background(Capsule().fill(prominent ? color : color.opacity(0.15)))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .contentShape(Capsule())
    }
}
#endif

// MARK: - Ajustes

struct SettingsView: View {
    @ObservedObject var audioManager: AudioManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Frequency weighting", selection: Binding(
                        get: { audioManager.weighting },
                        set: { audioManager.weighting = $0 })) {
                        Text("A-weighting (human hearing)").tag(FrequencyWeighting.a)
                        Text("Z-weighting (flat)").tag(FrequencyWeighting.z)
                    }
                } footer: {
                    Text("A-weighting matches how the human ear perceives loudness and is the standard for noise and hearing protection.")
                }

                Section {
                    HStack {
                        Text("Offset")
                        Spacer()
                        Text(audioManager.calibrationOffset.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always())) + " dB")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $audioManager.calibrationOffset, in: -20...20, step: 0.5) {
                        Text("Calibration")
                    } minimumValueLabel: {
                        Text("-20")
                    } maximumValueLabel: {
                        Text("+20")
                    }
                    .labelsHidden()
                    Button("Reset calibration") {
                        audioManager.calibrationOffset = 0
                    }
                    .disabled(audioManager.calibrationOffset == 0)
                } header: {
                    Text("Calibration")
                } footer: {
                    Text("Place your device next to a sound level meter and adjust the offset until both readings match.")
                }

                Section("Reference levels") {
                    ForEach([30.0, 50, 65, 80, 90, 105, 120], id: \.self) { db in
                        HStack {
                            Text("\(Int(db)) dB")
                                .monospacedDigit()
                                .bold()
                                .foregroundStyle(NoiseLevel.color(for: db))
                                .frame(width: 64, alignment: .leading)
                            Text(NoiseLevel.description(for: db))
                                .font(.callout)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(Text("Settings"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
#if os(macOS)
        .frame(minWidth: 440, minHeight: 560)
#endif
    }
}

// MARK: - Grabaciones

struct RecordingsView: View {
    @ObservedObject var store: RecordingStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var player = RecordingPlayer()

    var body: some View {
        NavigationStack {
            Group {
                if store.items.isEmpty {
                    ContentUnavailableView("No recordings",
                                           systemImage: "waveform",
                                           description: Text("Start measuring and tap Record to save the audio on this device."))
                } else {
                    List {
                        ForEach(store.items) { recording in
                            HStack(spacing: 12) {
                                Button {
                                    player.toggle(recording.url)
                                } label: {
                                    Image(systemName: player.playingURL == recording.url ? "stop.circle.fill" : "play.circle.fill")
                                        .font(.title)
                                        .foregroundStyle(Color.accentColor)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(player.playingURL == recording.url ? Text("Stop") : Text("Play"))

                                VStack(alignment: .leading) {
                                    Text(recording.date.formatted(date: .abbreviated, time: .shortened))
                                    Text(Duration.seconds(recording.duration).formatted(.time(pattern: .minuteSecond)))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                                Spacer()
                                ShareLink(item: recording.url) {
                                    Image(systemName: "square.and.arrow.up")
                                }
                                .buttonStyle(.borderless)
                                Button(role: .destructive) {
                                    if player.playingURL == recording.url { player.stop() }
                                    store.delete(recording)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel(Text("Delete"))
                            }
                        }
                    }
                }
            }
            .navigationTitle(Text("Recordings"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { store.reload() }
            .onDisappear { player.stop() }
        }
#if os(macOS)
        .frame(minWidth: 440, minHeight: 420)
#endif
    }
}

@MainActor
final class RecordingPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var playingURL: URL?
    private var player: AVAudioPlayer?

    func toggle(_ url: URL) {
        if playingURL == url { stop(); return }
        stop()
#if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
#endif
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        if player?.play() == true { playingURL = url }
    }

    func stop() {
        player?.stop()
        player = nil
        playingURL = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.stop() }
    }
}

#Preview {
    MeterScreen()
}
#endif
