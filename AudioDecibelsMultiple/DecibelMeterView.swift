//
//  DecibelMeterView.swift
//  AudioDecibels
//
//  Created by Juan Camilo Marín Ochoa on 8/06/24.
//

import SwiftUI
import Charts

// MARK: - Información de niveles

enum NoiseLevel {
    /// Descripción de una fuente sonora típica para el nivel dado (rangos sin solapamientos).
    static func description(for db: Double) -> LocalizedStringKey {
        switch db {
        case ..<30: return "Near silence, a quiet bedroom at night"
        case ..<40: return "Whisper, rustling leaves"
        case ..<50: return "Quiet library, light rain"
        case ..<60: return "Quiet office, moderate rainfall"
        case ..<70: return "Normal conversation, background music"
        case ..<75: return "Busy office, inside a car"
        case ..<80: return "Vacuum cleaner, loud radio"
        case ..<85: return "City traffic, loud restaurant"
        case ..<90: return "Lawn mower, heavy traffic"
        case ..<95: return "Subway train, shouting"
        case ..<100: return "Motorcycle, power tools"
        case ..<110: return "Chainsaw, leaf blower"
        case ..<120: return "Rock concert, stadium crowd"
        case ..<130: return "Thunderclap, ambulance siren"
        default: return "Jet engine at takeoff, fireworks"
        }
    }

    static func color(for db: Double) -> Color {
        switch db {
        case ..<40: return ._40DB
        case ..<60: return ._60DB
        case ..<70: return ._70DB
        case ..<75: return ._75DB
        case ..<80: return ._80DB
        case ..<90: return ._90DB
        case ..<100: return ._100DB
        case ..<110: return ._110DB
        case ..<120: return ._120DB
        case ..<130: return ._130DB
        default: return ._140DB
        }
    }

    /// Tiempo de exposición diaria recomendado (criterio NIOSH: 85 dB(A) durante 8 h, tasa de intercambio 3 dB).
    static func safeExposure(for db: Double) -> TimeInterval? {
        guard db >= 85 else { return nil }
        return 8 * 3600 / pow(2, (db - 85) / 3)
    }

    static func exposureText(for db: Double) -> String {
        guard let seconds = safeExposure(for: db) else {
            return String(localized: "Safe for prolonged exposure")
        }
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = seconds >= 3600 ? [.hour, .minute] : (seconds >= 60 ? [.minute] : [.second])
        formatter.maximumUnitCount = 2
        let duration = formatter.string(from: max(1, seconds)) ?? ""
        return String(localized: "Safe daily limit: \(duration)")
    }

    static let gradient = Gradient(colors: [._40DB, ._60DB, ._70DB, ._80DB, ._100DB, ._120DB, ._140DB])
}

// MARK: - Indicador circular

struct DecibelGaugeView: View {
    var decibels: Double
    var unit: String
    var isActive: Bool
    var lineWidth: CGFloat = 22
    var compact = false

    private let startTrim: CGFloat = 0.125
    private let endTrim: CGFloat = 0.875

    private var fraction: Double {
        let range = AudioManager.displayRange
        return min(1, max(0, (decibels - range.lowerBound) / (range.upperBound - range.lowerBound)))
    }

    var body: some View {
        ZStack {
            Circle()
                .trim(from: startTrim, to: endTrim)
                .stroke(Color.secondary.opacity(0.15), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(90))

            Circle()
                .trim(from: startTrim, to: startTrim + (endTrim - startTrim) * fraction)
                .stroke(AngularGradient(gradient: NoiseLevel.gradient,
                                        center: .center,
                                        startAngle: .degrees(45),
                                        endAngle: .degrees(315)),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(90))
                .opacity(isActive ? 1 : 0.35)
                .animation(.easeOut(duration: 0.15), value: fraction)

            VStack(spacing: compact ? 0 : 4) {
                Text(isActive ? decibels.formatted(.number.precision(.fractionLength(0))) : "--")
                    .font(.system(size: compact ? 40 : 76, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: decibels))
                    .animation(.snappy(duration: 0.2), value: Int(decibels))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(unit)
                    .font(compact ? .caption2 : .headline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, lineWidth * 1.5)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Sound level"))
        .accessibilityValue(isActive ? Text("\(Int(decibels)) decibels") : Text("Not measuring"))
    }
}

// MARK: - Estadísticas

struct StatisticView: View {
    var title: LocalizedStringKey
    var value: Double?
    var systemImage: String

    var body: some View {
        VStack(spacing: 4) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "--")
                .font(.title2.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(value.map { NoiseLevel.color(for: $0) } ?? .secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct StatisticsRow: View {
    @ObservedObject var audioManager: AudioManager

    var body: some View {
        HStack {
            StatisticView(title: "Min", value: audioManager.minimum, systemImage: "arrow.down")
            Divider().frame(height: 36)
            StatisticView(title: "Avg (Leq)", value: audioManager.minimum == nil ? nil : audioManager.avgDecibels, systemImage: "equal")
            Divider().frame(height: 36)
            StatisticView(title: "Max", value: audioManager.maximum, systemImage: "arrow.up")
        }
    }
}

// MARK: - Gráfica

struct LevelHistoryChart: View {
    var samples: [LevelSample]

    var body: some View {
        Chart(samples) { sample in
            AreaMark(x: .value("Time", sample.time),
                     yStart: .value("Base", AudioManager.displayRange.lowerBound),
                     yEnd: .value("Level", sample.level))
                .foregroundStyle(LinearGradient(colors: [NoiseLevel.color(for: sample.level).opacity(0.35), .clear],
                                                startPoint: .top, endPoint: .bottom))
                .interpolationMethod(.monotone)
            LineMark(x: .value("Time", sample.time), y: .value("Level", sample.level))
                .foregroundStyle(Color.accentColor)
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 2))
            RuleMark(y: .value("Limit", 85))
                .foregroundStyle(Color.red.opacity(0.5))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
        }
        .chartYScale(domain: AudioManager.displayRange)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: [30, 60, 85, 110]) { _ in
                AxisGridLine()
                AxisValueLabel()
            }
        }
        .overlay {
            if samples.isEmpty {
                Text("The last minute of readings will appear here")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
            }
        }
        .accessibilityLabel(Text("Sound level over the last minute"))
    }
}

// MARK: - Barra vertical (compatibilidad)

struct DecibelMeterView: View {
    var decibels: Float
    var color: Color

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let fraction = min(1, max(0, CGFloat(decibels) / 130))
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 8).fill(Color.gray.opacity(0.2))
                RoundedRectangle(cornerRadius: 8).fill(color).frame(height: fraction * height)
            }
        }
    }
}

#Preview {
    DecibelGaugeView(decibels: 72, unit: "dB(A)", isActive: true)
        .frame(width: 280)
        .padding()
}
