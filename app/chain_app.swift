import SwiftUI
import UIKit

@main
struct TerminusChainApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

// Stage status mirrors the event kinds from chain_run.h:
// 0 started, 1 passed, 2 failed, 3 skipped, 4 log line.
private enum StageStatus {
    case pending, running, passed, failed, skipped

    var glyph: String {
        switch self {
        case .pending: return "○"
        case .running: return "◌"
        case .passed:  return "✓"
        case .failed:  return "✗"
        case .skipped: return "–"
        }
    }

    var color: Color {
        switch self {
        case .pending: return Color(white: 0.45)
        case .running: return .yellow
        case .passed:  return .green
        case .failed:  return .red
        case .skipped: return Color(white: 0.3)
        }
    }
}

private let stageCount = 6
private let stageNames: [String] = (0..<stageCount).map { ChainStageName($0) }

struct ContentView: View {
    @State private var running = false
    @State private var statuses = Array(repeating: StageStatus.pending, count: stageCount)
    @State private var logLines: [String] = []
    @State private var statusText = "READY"
    @State private var statusColor = Color.white

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Text("TERMINUS CHAIN")
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                Text("kernel read/write demo · iOS 27.0 – 27.2.1")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color(white: 0.6))
                Text(statusText)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(statusColor)
                    .multilineTextAlignment(.center)

                VStack(spacing: 6) {
                    ForEach(0..<stageCount, id: \.self) { i in
                        HStack(spacing: 10) {
                            Text(stageNames[i])
                                .font(.system(size: 12, design: .monospaced))
                            Spacer()
                            Text(statuses[i].glyph)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(statuses[i].color)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(white: 0.12)))
                    }
                }

                logConsole

                Button(action: run) {
                    Text(running ? "RUNNING…" : "RUN CHAIN")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.white)
                        .cornerRadius(8)
                }
                .disabled(running)
                .opacity(running ? 0.55 : 1)
            }
            .padding(20)
            .foregroundStyle(Color.white)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if CommandLine.arguments.contains("--auto-run") { run() }
        }
    }

    private var logConsole: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(logLines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color(white: 0.75))
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
        .frame(maxHeight: 240)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(white: 0.07)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(white: 0.2), lineWidth: 1))
    }

    private func run() {
        guard !running else { return }
        running = true
        statuses = Array(repeating: .pending, count: stageCount)
        logLines = []
        statusText = "RUNNING"
        statusColor = .white
        UIApplication.shared.isIdleTimerDisabled = true

        ChainRun({ kind, stage, detail in
            DispatchQueue.main.async {
                switch kind {
                case 0:
                    statuses[stage] = .running
                case 1:
                    statuses[stage] = .passed
                    logLines.append("✓ \(stageNames[stage]) — \(detail)")
                case 2:
                    statuses[stage] = .failed
                    logLines.append("✗ \(stageNames[stage]) — \(detail)")
                case 3:
                    statuses[stage] = .skipped
                case 4:
                    logLines.append(detail)
                default:
                    break
                }
            }
        }, completion: { cleanHalt in
            DispatchQueue.main.async {
                running = false
                UIApplication.shared.isIdleTimerDisabled = false
                if cleanHalt {
                    statusText = "KERNEL R/W PROVEN — HALTED AT SPTM (EXPECTED)"
                    statusColor = .green
                    if CommandLine.arguments.contains("--auto-run") { exit(0) }
                } else {
                    statusText = "CHAIN FAILED — SEE LOG"
                    statusColor = .red
                    if CommandLine.arguments.contains("--auto-run") { exit(1) }
                }
            }
        })
    }
}