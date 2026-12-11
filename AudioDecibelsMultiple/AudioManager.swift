//
//  AudioManager.swift
//  AudioDecibels
//
//  Created by Juan Camilo Marín Ochoa on 5/06/24.
//

import AVFoundation
import Combine
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Ponderación en frecuencia aplicada a la señal antes de calcular el nivel.
enum FrequencyWeighting: String, CaseIterable, Identifiable {
    case a = "A"
    case z = "Z"

    var id: String { rawValue }

    var unit: String {
        switch self {
        case .a: return "dB(A)"
        case .z: return "dB(Z)"
        }
    }
}

/// Muestra del historial de niveles para la gráfica.
struct LevelSample: Identifiable, Equatable {
    let id: Int
    let time: Date
    let level: Double
}

/// Estado del permiso de micrófono.
enum MicrophonePermission {
    case undetermined
    case granted
    case denied
}

/// Medidor de nivel sonoro.
///
/// En iOS y macOS usa `AVAudioEngine` para leer las muestras del micrófono, aplica un filtro
/// de ponderación A (IEC 61672), integra con constante de tiempo "Fast" (125 ms) y calcula el
/// nivel equivalente (Leq) promediando energía, no decibelios. En watchOS usa la medición de
/// `AVAudioRecorder`, la API soportada en el reloj.
@MainActor
final class AudioManager: ObservableObject {
    // MARK: - Estado publicado
    @Published private(set) var decibels: Double = 0
    @Published private(set) var avgDecibels: Double = 0
    @Published private(set) var minimum: Double?
    @Published private(set) var maximum: Double?
    @Published private(set) var history: [LevelSample] = []
    @Published private(set) var isMonitoring = false
    @Published private(set) var isRecording = false
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var permission: MicrophonePermission = .undetermined
    @Published var lastError: String?

    /// Desplazamiento de calibración elegido por el usuario (dB), se suma al valor por defecto.
    @AppStorage("calibrationOffset") var calibrationOffset: Double = 0 {
        willSet { objectWillChange.send() }
    }
    @AppStorage("weighting") private var weightingRaw: String = FrequencyWeighting.a.rawValue {
        willSet { objectWillChange.send() }
    }

    var weighting: FrequencyWeighting {
        get { FrequencyWeighting(rawValue: weightingRaw) ?? .a }
        set {
            weightingRaw = newValue.rawValue
            processor.setWeighting(newValue)
            resetStatistics()
        }
    }

    // `micAuthorized`/`micDenied` se mantienen por compatibilidad con las vistas existentes.
    var micAuthorized: Bool { permission == .granted }
    var micDenied: Bool { permission == .denied }

    static let displayRange: ClosedRange<Double> = 20...130
    static let historyWindow: TimeInterval = 60

    /// Nivel en dB SPL que corresponde a 0 dBFS con la configuración por defecto de cada plataforma.
    /// Es una aproximación: cada micrófono es distinto, por eso se ofrece calibración manual.
    static var defaultReferenceOffset: Double {
#if os(macOS)
        return 100
#elseif os(watchOS)
        return 105
#else
        return 110
#endif
    }

    // MARK: - Privado
    private let processor = LevelProcessor()
    private var uiTimer: Timer?
    private var startDate: Date?
    private var sampleCounter = 0
    private var warmupUntil: Date = .distantPast

#if os(watchOS)
    private var recorder: AVAudioRecorder?
    private var watchEnergySum: Double = 0
    private var watchEnergyCount: Int = 0
#else
    private let engine = AVAudioEngine()
    private var tapInstalled = false
#endif

    let recordings = RecordingStore()

    init() {
        processor.setWeighting(FrequencyWeighting(rawValue: weightingRaw) ?? .a)
        refreshPermission()
#if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-DemoMode") { startDemo() }
        if ProcessInfo.processInfo.arguments.contains("-AutoStart") { startMonitoring() }
#endif
    }

#if DEBUG
    /// Datos sintéticos para capturas de pantalla. Solo existe en compilaciones Debug.
    private func startDemo() {
        isMonitoring = true
        let base = Double(ProcessInfo.processInfo.environment["DEMO_LEVEL"] ?? "68") ?? 68
        let now = Date()
        var values: [Double] = []
        for i in 0..<120 {
            let v = base + 6 * sin(Double(i) / 7) + 3 * sin(Double(i) / 2.3) + Double((i * 37) % 7) - 3
            values.append(v)
            history.append(LevelSample(id: i, time: now.addingTimeInterval(Double(i - 120) * 0.5), level: v))
        }
        decibels = values.last ?? base
        minimum = values.min()
        maximum = values.max()
        avgDecibels = 10 * log10(values.map { pow(10, $0 / 10) }.reduce(0, +) / Double(values.count))
        elapsed = 154
        isRecording = ProcessInfo.processInfo.arguments.contains("-DemoRecording")
    }
#endif

    // MARK: - Permisos

    func refreshPermission() {
#if os(macOS)
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: permission = .granted
        case .notDetermined: permission = .undetermined
        default: permission = .denied
        }
#else
        switch AVAudioApplication.shared.recordPermission {
        case .granted: permission = .granted
        case .denied: permission = .denied
        default: permission = .undetermined
        }
#endif
    }

    private func requestPermission() async -> Bool {
#if os(macOS)
        let granted = await AVCaptureDevice.requestAccess(for: .audio)
#else
        let granted = await AVAudioApplication.requestRecordPermission()
#endif
        permission = granted ? .granted : .denied
        return granted
    }

    // MARK: - Control

    func toggleMonitoring() {
        if isMonitoring { stopMonitoring() } else { startMonitoring() }
    }

    func startMonitoring() {
        guard !isMonitoring else { return }
        Task { await start() }
    }

    private func start() async {
        refreshPermission()
        if permission == .undetermined {
            guard await requestPermission() else { return }
        }
        guard permission == .granted else { return }

        do {
            try startCapture()
        } catch {
            lastError = error.localizedDescription
            stopCapture()
            return
        }

        resetStatistics()
        startDate = Date()
        warmupUntil = Date().addingTimeInterval(0.4)
        isMonitoring = true
        uiTimer?.invalidate()
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        uiTimer = timer
    }

    func stopMonitoring() {
        if isRecording { stopRecording() }
        uiTimer?.invalidate()
        uiTimer = nil
        stopCapture()
        isMonitoring = false
    }

    func resetStatistics() {
        processor.resetStatistics()
        minimum = nil
        maximum = nil
        avgDecibels = 0
        history.removeAll()
        sampleCounter = 0
        startDate = isMonitoring ? Date() : nil
        elapsed = 0
        warmupUntil = Date().addingTimeInterval(0.4)
#if os(watchOS)
        watchEnergySum = 0
        watchEnergyCount = 0
#endif
    }

    // MARK: - Grabación (opcional, solo con acción explícita del usuario)

    var canRecord: Bool {
#if os(watchOS)
        return false
#else
        return true
#endif
    }

    func toggleRecording() {
        if isRecording { stopRecording() } else { startRecording() }
    }

    func startRecording() {
#if !os(watchOS)
        guard isMonitoring, !isRecording else { return }
        do {
            let format = engine.inputNode.outputFormat(forBus: 0)
            let url = recordings.newRecordingURL()
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: format.sampleRate,
                AVNumberOfChannelsKey: format.channelCount,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            let file = try AVAudioFile(forWriting: url,
                                       settings: settings,
                                       commonFormat: format.commonFormat,
                                       interleaved: format.isInterleaved)
            processor.setRecordingFile(file)
            isRecording = true
        } catch {
            lastError = error.localizedDescription
        }
#endif
    }

    func stopRecording() {
#if !os(watchOS)
        processor.setRecordingFile(nil)
        isRecording = false
        recordings.reload()
#endif
    }

    // MARK: - Captura

    private func startCapture() throws {
#if os(watchOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement)
        try session.setActive(true)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("meter.caf")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16_000.0,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false
        ]
        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.isMeteringEnabled = true
        guard recorder.record() else {
            throw NSError(domain: "AudioDecibels", code: 1)
        }
        self.recorder = recorder
#else
#if os(iOS)
        let session = AVAudioSession.sharedInstance()
        // El modo de medición desactiva el control automático de ganancia y el procesado de voz,
        // lo que da lecturas mucho más estables y fieles.
        try session.setCategory(.record, mode: .measurement, options: [])
        try session.setActive(true)
#endif
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw NSError(domain: "AudioDecibels", code: 2, userInfo: [
                NSLocalizedDescriptionKey: String(localized: "No microphone is available.")
            ])
        }
        processor.configure(sampleRate: format.sampleRate)
        if tapInstalled { input.removeTap(onBus: 0) }
        let processor = self.processor
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            processor.process(buffer)
        }
        tapInstalled = true
        engine.prepare()
        try engine.start()
#endif
    }

    private func stopCapture() {
#if os(watchOS)
        recorder?.stop()
        recorder?.deleteRecording()
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false)
#else
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        engine.stop()
#if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
#endif
#endif
    }

    // MARK: - Actualización periódica

    private func tick() {
        guard isMonitoring else { return }
        let offset = Self.defaultReferenceOffset + calibrationOffset

        let fastDBFS: Double
        let leqDBFS: Double?
#if os(watchOS)
        guard let recorder else { return }
        recorder.updateMeters()
        fastDBFS = Double(recorder.averagePower(forChannel: 0))
        if Date() >= warmupUntil {
            watchEnergySum += pow(10, fastDBFS / 10)
            watchEnergyCount += 1
        }
        leqDBFS = watchEnergyCount > 0 ? 10 * log10(watchEnergySum / Double(watchEnergyCount)) : nil
#else
        let snapshot = processor.snapshot()
        fastDBFS = snapshot.fastDBFS
        leqDBFS = snapshot.leqDBFS
#endif

        let level = max(0, fastDBFS + offset)
        decibels = level
        if let startDate { elapsed = Date().timeIntervalSince(startDate) }

        guard Date() >= warmupUntil, fastDBFS.isFinite, fastDBFS > -160 else { return }
        if let leqDBFS, leqDBFS.isFinite { avgDecibels = max(0, leqDBFS + offset) }
        minimum = min(minimum ?? level, level)
        maximum = max(maximum ?? level, level)

        sampleCounter += 1
        // La gráfica guarda 2 muestras por segundo para mantenerla ligera.
        if sampleCounter % 5 == 0 {
            let now = Date()
            history.append(LevelSample(id: sampleCounter, time: now, level: level))
            let cutoff = now.addingTimeInterval(-Self.historyWindow)
            if let first = history.firstIndex(where: { $0.time >= cutoff }), first > 0 {
                history.removeFirst(first)
            }
        }
    }

#if os(macOS)
    func openMicrophonePrivacyPane() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }
#elseif os(iOS)
    func openMicrophonePrivacyPane() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
#endif
}

// MARK: - Procesado de señal (hilo de audio)

/// Procesa los buffers del micrófono en el hilo de audio. Protegido con un lock.
final class LevelProcessor: @unchecked Sendable {
    struct Snapshot {
        let fastDBFS: Double
        let leqDBFS: Double?
    }

    private let lock = NSLock()
    private var filter = AWeightingFilter(sampleRate: 48_000)
    private var weighting: FrequencyWeighting = .a
    private var sampleRate: Double = 48_000
    private var fastMeanSquare: Double = 0
    private var energySum: Double = 0
    private var energySamples: Double = 0
    private var skipSamples: Double = 0
    private var recordingFile: AVAudioFile?

    func configure(sampleRate: Double) {
        lock.lock(); defer { lock.unlock() }
        self.sampleRate = sampleRate
        filter = AWeightingFilter(sampleRate: sampleRate)
        fastMeanSquare = 0
        energySum = 0
        energySamples = 0
        skipSamples = sampleRate * 0.4
    }

    func setWeighting(_ weighting: FrequencyWeighting) {
        lock.lock(); defer { lock.unlock() }
        self.weighting = weighting
        filter.reset()
    }

    func resetStatistics() {
        lock.lock(); defer { lock.unlock() }
        energySum = 0
        energySamples = 0
        skipSamples = sampleRate * 0.4
    }

    func setRecordingFile(_ file: AVAudioFile?) {
        lock.lock(); defer { lock.unlock() }
        recordingFile = file
    }

    func snapshot() -> Snapshot {
        lock.lock(); defer { lock.unlock() }
        let fast = 10 * log10(max(fastMeanSquare, 1e-16))
        let leq = energySamples > 0 ? 10 * log10(max(energySum / energySamples, 1e-16)) : nil
        return Snapshot(fastDBFS: fast, leqDBFS: leq)
    }

    func process(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); defer { lock.unlock() }
        if let recordingFile {
            try? recordingFile.write(from: buffer)
        }
        guard let channel = buffer.floatChannelData?[0] else { return }
        let frames = Int(buffer.frameLength)
        guard frames > 0 else { return }

        // Constante de tiempo "Fast" = 125 ms, aplicada muestra a muestra.
        let alpha = exp(-1.0 / (0.125 * sampleRate))
        var ms = fastMeanSquare
        var blockEnergy: Double = 0
        let useA = weighting == .a
        for i in 0..<frames {
            var x = Double(channel[i])
            if useA { x = filter.process(x) }
            let x2 = x * x
            ms = alpha * ms + (1 - alpha) * x2
            blockEnergy += x2
        }
        fastMeanSquare = ms

        if skipSamples > 0 {
            skipSamples -= Double(frames)
        } else {
            energySum += blockEnergy
            energySamples += Double(frames)
        }
    }
}

/// Filtro de ponderación A (IEC 61672-1) implementado como cascada de secciones de primer orden
/// obtenidas por transformación bilineal con pre-distorsión de frecuencias. Ganancia 0 dB a 1 kHz.
struct AWeightingFilter {
    private struct Section {
        var b0: Double, b1: Double, a1: Double
        var x1: Double = 0, y1: Double = 0

        mutating func process(_ x: Double) -> Double {
            let y = b0 * x + b1 * x1 - a1 * y1
            x1 = x
            y1 = y
            return y
        }

        func response(at omega: Double) -> (Double, Double) {
            // H(e^jw) = (b0 + b1 e^-jw) / (1 + a1 e^-jw)
            let c = cos(omega), s = sin(omega)
            let nr = b0 + b1 * c, ni = -b1 * s
            let dr = 1 + a1 * c, di = -a1 * s
            let den = dr * dr + di * di
            return ((nr * dr + ni * di) / den, (ni * dr - nr * di) / den)
        }
    }

    private var sections: [Section] = []
    private var gain: Double = 1

    init(sampleRate fs: Double) {
        let poles: [(Double, Bool)] = [
            (20.598997, true), (20.598997, true),   // pasa-altos
            (107.65265, true), (737.86223, true),   // pasa-altos
            (12194.217, false), (12194.217, false)  // pasa-bajos
        ]
        let k = 2 * fs
        for (f, highPass) in poles {
            let fc = min(f, fs * 0.45)
            let w = k * tan(Double.pi * fc / fs) // frecuencia analógica pre-distorsionada
            let a1 = (w - k) / (k + w)
            if highPass {
                sections.append(Section(b0: k / (k + w), b1: -k / (k + w), a1: a1))
            } else {
                sections.append(Section(b0: w / (k + w), b1: w / (k + w), a1: a1))
            }
        }
        // Normalizar a 0 dB en 1 kHz.
        let omega = 2 * Double.pi * 1000 / fs
        var re = 1.0, im = 0.0
        for section in sections {
            let (r, i) = section.response(at: omega)
            (re, im) = (re * r - im * i, re * i + im * r)
        }
        let magnitude = sqrt(re * re + im * im)
        gain = magnitude > 0 ? 1 / magnitude : 1
    }

    mutating func reset() {
        for i in sections.indices {
            sections[i].x1 = 0
            sections[i].y1 = 0
        }
    }

    mutating func process(_ x: Double) -> Double {
        var y = x * gain
        for i in sections.indices {
            y = sections[i].process(y)
        }
        return y
    }
}

// MARK: - Grabaciones

struct Recording: Identifiable, Hashable {
    let url: URL
    let date: Date
    let duration: TimeInterval
    var id: URL { url }
}

/// Gestiona los archivos de audio grabados, que se guardan solo en el dispositivo.
@MainActor
final class RecordingStore: ObservableObject {
    @Published private(set) var items: [Recording] = []

    private var directory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    init() { reload() }

    func newRecordingURL() -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return directory.appendingPathComponent("AudioDecibels_\(formatter.string(from: Date())).m4a")
    }

    func reload() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles])) ?? []
        items = urls
            .filter { $0.pathExtension == "m4a" }
            .map { url in
                let date = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date()
                let duration = (try? AVAudioPlayer(contentsOf: url).duration) ?? 0
                return Recording(url: url, date: date, duration: duration)
            }
            .sorted { $0.date > $1.date }
    }

    func delete(_ recording: Recording) {
        try? FileManager.default.removeItem(at: recording.url)
        reload()
    }
}
