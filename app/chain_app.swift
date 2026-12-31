import SwiftUI
import UIKit

// TerminusChain — research demo UI.
//
// Visual design (main-screen layout, colours, the expandable run button and
// its streaming log) is derived from Dopamine by Lars Fröder (opa334),
// MIT License, Copyright (c) 2023-2024 Lars Fröder (opa334).
// See NOTICE.md and third_party/Dopamine/LICENSE.md.
// Rebranded for Terminus Chain: name, supported-version text, contributors
// and credits are TerminusChain's own; the Dopamine name and logo are not
// used anywhere in this app.

@main
struct TerminusChainApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

// MARK: - Dopamine default theme (Themes.plist, key "default")
// Plist colours are AARRGGBB; menuColorWithAlpha:1.0 makes the menu card
// opaque, the window tint stays translucent over the blurred background.
private let doMenuColor = Color(red: 0x3F / 255.0, green: 0x3F / 255.0, blue: 0x3F / 255.0)
private let doWindowColor = Color(red: 0x4C / 255.0, green: 0x4C / 255.0, blue: 0x4C / 255.0).opacity(153.0 / 255.0)

// MARK: - Chain plumbing (event contract from chain_run.h)

private let stageCount = 6
private let stageNames: [String] = (0..<stageCount).map { ChainStageName($0) }

private enum LogMark { case none, pass, fail, skip }

private struct LogEntry: Identifiable {
    let id: UUID
    let mark: LogMark
    let text: String
}

struct ContentView: View {
    @State private var running = false
    @State private var expanded = false
    @State private var entries: [LogEntry] = []
    @State private var stageIDs: [Int: UUID] = [:]
    @State private var statusText = "READY"
    @State private var statusColor = Color.white
    @State private var showSupport = false
    @State private var showCredits = false

    var body: some View {
        ZStack {
            background
            mainScreen
                .opacity(expanded ? 0 : 1)
                .scaleEffect(expanded ? 0.6 : 1)
                .offset(y: expanded ? -75 : 0)
                .allowsHitTesting(!expanded)
            if expanded {
                logScreen
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSupport) { SupportSheet() }
        .sheet(isPresented: $showCredits) { CreditsSheet() }
        .onAppear {
            if CommandLine.arguments.contains("--auto-run") { run() }
        }
    }

    // MARK: Background (Dopamine default theme: image + blur + window tint)

    private var background: some View {
        ZStack {
            Image("Background_Green")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .blur(radius: 18)
            doWindowColor.ignoresSafeArea()
        }
    }

    // MARK: Main screen

    private var mainScreen: some View {
        GeometryReader { geo in
            VStack(spacing: 18) {
                header
                menu
                if statusText != "READY" {
                    Text(statusText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(statusColor)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                Spacer(minLength: 60)
                runButton
            }
            .frame(width: geo.size.width - 32, height: geo.size.height * 0.75)
            .position(x: geo.size.width / 2, y: geo.size.height * 0.52)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text("TerminusChain")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("iOS 27.0 – 27.2.1")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
            Text("Made by madcatteryt99-gif")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var menu: some View {
        VStack(spacing: 0) {
            menuRow(icon: "checkmark.shield", title: "Device Support", chevron: true) {
                showSupport = true
            }
            separator
            menuRow(icon: "info.circle", title: "Credits", chevron: true) {
                showCredits = true
            }
        }
        .background(doMenuColor)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func menuRow(icon: String, title: String, chevron: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                Spacer()
                if chevron {
                    Image(systemName: "chevron.forward")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(Color.white.opacity(0.6))
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var separator: some View {
        Rectangle()
            .fill(Color(white: 0.6).opacity(0.3))
            .frame(height: 1)
            .padding(.leading, 10)
            .padding(.trailing, 10)
    }

    private var runButton: some View {
        Button(action: run) {
            HStack(spacing: 10) {
                Image(systemName: "lock.open")
                    .font(.system(size: 17, weight: .medium))
                Text(running ? "Running…" : "Run Chain")
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(doMenuColor)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(running)
    }

    // MARK: Expanded log screen (Dopamine-style)

    private var logScreen: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 0) {
                if !running {
                    Text(statusText)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(statusColor)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 25)
                        .padding(.top, 30)
                        .padding(.bottom, 10)
                }
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(entries) { entry in
                                logRow(entry).id(entry.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 25)
                        .padding(.vertical, 12)
                    }
                    .onChange(of: entries.count) { _, _ in
                        if let last = entries.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                if running {
                    DoubleHelixIndicator()
                        .padding(.vertical, 30)
                } else {
                    Text("Tap anywhere to close")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.vertical, 20)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if !running {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    expanded = false
                }
            }
        }
    }

    private func logRow(_ entry: LogEntry) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Group {
                switch entry.mark {
                case .none: Color.clear.frame(width: 1)
                case .pass: Image(systemName: "checkmark").foregroundStyle(.green)
                case .fail: Image(systemName: "exclamationmark.circle").foregroundStyle(.red)
                case .skip: Image(systemName: "minus").foregroundStyle(Color(white: 0.5))
                }
            }
            .font(.system(size: 15))
            .frame(width: 20)
            Text(entry.text)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
    }

    // MARK: Run

    private func upsertStage(_ stage: Int, mark: LogMark, text: String) {
        if let id = stageIDs[stage], let idx = entries.firstIndex(where: { $0.id == id }) {
            entries[idx] = LogEntry(id: id, mark: mark, text: text)
        } else {
            let id = UUID()
            stageIDs[stage] = id
            entries.append(LogEntry(id: id, mark: mark, text: text))
        }
    }

    private func run() {
        guard !running else { return }
        running = true
        entries = []
        stageIDs = [:]
        statusText = "RUNNING"
        statusColor = .white
        UIApplication.shared.isIdleTimerDisabled = true

        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            expanded = true
        }

        ChainRun({ kind, stage, detail in
            DispatchQueue.main.async {
                switch kind {
                case 0:
                    upsertStage(stage, mark: .none, text: "\(stageNames[stage])…")
                case 1:
                    upsertStage(stage, mark: .pass, text: "\(stageNames[stage]) — \(detail)")
                case 2:
                    upsertStage(stage, mark: .fail, text: detail)
                case 3:
                    upsertStage(stage, mark: .skip, text: "\(stageNames[stage]) — skipped")
                case 4:
                    entries.append(LogEntry(id: UUID(), mark: .none, text: detail))
                default:
                    break
                }
            }
        }, { cleanHalt in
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

// MARK: - Dopamine-style double helix loading indicator

private struct DoubleHelixIndicator: View {
    @State private var angle = 0.0

    var body: some View {
        ZStack {
            helixArc(opacity: 1.0)
            helixArc(opacity: 0.35).rotationEffect(.degrees(180))
        }
        .frame(width: 32, height: 32)
        .rotationEffect(.degrees(angle))
        .onAppear {
            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                angle = 360
            }
        }
    }

    private func helixArc(opacity: Double) -> some View {
        Circle()
            .trim(from: 0, to: 0.72)
            .stroke(Color.white.opacity(opacity), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }
}

// MARK: - Sheets

private struct SupportSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Supported builds") {
                    Text("iOS 27.0 – 27.2.1 (builds 24A437, 24A446, 24A94232, 24A94425, 24B119, 24B156, 24B91034)")
                }
                Section("Devices") {
                    Text("iPhone12,1 – iPhone19,4 and iPad14,5, iPad16,1, iPad17,1")
                }
                Section("Notes") {
                    Text("Stage 1 only proceeds for machine/build pairs listed in the Terminus offset table (sources/kaslr/offsets.c). Anything else fails early with \"unsupported machine/build\".")
                    Text("This build proves kernel read/write and stops at SPTM: no SPTM primitive exists for these devices yet, so the chain cannot continue past that point.")
                }
            }
            .navigationTitle("Device Support")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

private struct CreditsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("TerminusChain") {
                    Text("Kernel read/write research demo for iOS 27.0 – 27.2.1.")
                    Text("App by madcatteryt99-gif.")
                }
                Section("Components") {
                    Text("Kernel exploit, KASLR offsets and HWX templates: Terminus — Revealer-team contributors (GPL-3.0).")
                    Text("Kernelcache download: libgrabkernel2 — Alfie CG (MIT).")
                }
                Section("UI") {
                    Text("Interface derived from Dopamine — Lars Fröder (opa334), MIT License. Copyright (c) 2023-2024 Lars Fröder (opa334).")
                    Link("github.com/opa334/Dopamine", destination: URL(string: "https://github.com/opa334/Dopamine")!)
                }
            }
            .navigationTitle("Credits")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}