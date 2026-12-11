//
//  ContentView.swift
//  AudioDecibelsWatch
//
//  Created by Juan Camilo Marin Ochoa on 21/07/24.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var audioManager = AudioManager()

    var body: some View {
        NavigationStack {
            TabView {
                meterPage
                statsPage
            }
            .tabViewStyle(.verticalPage)
            .navigationTitle(Text("Decibels"))
        }
    }

    private var level: Double { audioManager.decibels }

    private var meterPage: some View {
        VStack(spacing: 6) {
            DecibelGaugeView(decibels: level,
                             unit: audioManager.weighting == .a ? "dB" : audioManager.weighting.unit,
                             isActive: audioManager.isMonitoring,
                             lineWidth: 10,
                             compact: true)
            if audioManager.isMonitoring {
                Text(NoiseLevel.description(for: level))
                    .font(.caption2)
                    .foregroundStyle(NoiseLevel.color(for: level))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Spacer()
                Button {
                    audioManager.toggleMonitoring()
                } label: {
                    Image(systemName: audioManager.isMonitoring ? "stop.fill" : "play.fill")
                }
                .tint(audioManager.isMonitoring ? .red : .green)
                .accessibilityLabel(audioManager.isMonitoring ? Text("Stop") : Text("Start"))
                Spacer()
            }
        }
    }

    private var statsPage: some View {
        List {
            row("Min", audioManager.minimum)
            row("Avg (Leq)", audioManager.minimum == nil ? nil : audioManager.avgDecibels)
            row("Max", audioManager.maximum)
            if audioManager.permission == .denied {
                Text("Allow microphone access in the Settings app on your Apple Watch.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button("Reset statistics") { audioManager.resetStatistics() }
        }
    }

    private func row(_ title: LocalizedStringKey, _ value: Double?) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value.map { $0.formatted(.number.precision(.fractionLength(1))) + " dB" } ?? "--")
                .monospacedDigit()
                .bold()
                .foregroundStyle(value.map { NoiseLevel.color(for: $0) } ?? .secondary)
        }
    }
}

#Preview {
    ContentView()
}
