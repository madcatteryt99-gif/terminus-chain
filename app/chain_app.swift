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
//
// Layout constants mirror Dopamine: UI_PADDING 30, header wordmark ~40pt
// with 14pt subtitles (medium white / regular 60% white), action-menu rows
// with 14pt-medium icons and chevrons on Settings/Credits, 60pt-tall run
// button, translucent menu cards, blurred theme background.

@main
struct TerminusChainApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

// MARK: - Dopamine default theme (Themes.plist, key "default")
// Plist colours are AARRGGBB. The menu card is rendered translucent so the
// theme background shows through, like the reference UI.
private let doCardColor = Color(red: 0.12, green: 0.13, blue: 0.13).opacity(0.52)
private let doSeparator = Color(white: 0.6).opacity(0.3)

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
    @State private var proofDetail = ""
    @State private var showBadge = false
    @State private var showSettings = false
    @State private var showCredits = false
    @State private var showRespringAlert = false
    @State private var showRebootAlert = false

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
            if showBadge {
                completionBadge
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) { SettingsSheet(statusText: statusText) }
        .sheet(isPresented: $showCredits) { CreditsSheet() }
        .alert("Not available", isPresented: $showRespringAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This build proves kernel read/write and halts at SPTM — it does not install a jailbreak, so there is no SpringBoard to restart.")
        }
        .alert("Not available", isPresented: $showRebootAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This build proves kernel read/write and halts at SPTM — it does not patch the userspace, so there is nothing to reboot.")
        }
        .onAppear {
            if CommandLine.arguments.contains("--auto-run") { run() }
        }
    }

    // MARK: Background — theme image, blurred, over a teal base so it can
    // never render as flat grey if the image is slow to appear.

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.42, blue: 0.40),
                         Color(red: 0.01, green: 0.22, blue: 0.26)],
                startPoint: .top, endPoint: .bottom)
            Image("Background_Green")
                .resizable()
                .scaledToFill()
                .scaleEffect(1.2) // keep the blur from bleeding at the edges
                .blur(radius: 18)
            LinearGradient(
                colors: [Color.black.opacity(0.05), Color.black.opacity(0.28)],
                startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }

    // MARK: Main screen

    private var mainScreen: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)
            header
            if statusText != "READY" {
                Text(statusText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(statusColor)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 10)
            }
            Spacer(minLength: 16)
            menu
            Spacer(minLength: 16)
            runButton
                .padding(.bottom, 10)
        }
        .padding(.horizontal, 30)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("TerminusChain")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.3), radius: 15)
                .padding(.bottom, 4)
            Text("iOS 27.0 – 27.2.1")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
            Text("by madcatteryt99-gif, Terminus by Revealer-team")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 5)
    }

    private var menu: some View {
        VStack(spacing: 0) {
            menuRow(icon: "gearshape", title: "Settings", chevron: true) {
                showSettings = true
            }
            separator
            menuRow(icon: "arrow.clockwise", title: "Restart SpringBoard", chevron: false) {
                showRespringAlert = true
            }
            separator
            menuRow(icon: "arrow.clockwise.circle", title: "Reboot Userspace", chevron: false) {
                showRebootAlert = true
            }
            separator
            menuRow(icon: "info.circle", title: "Credits", chevron: true) {
                showCredits = true
            }
        }
        .background(doCardColor)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func menuRow(icon: String, title: String, chevron: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                if chevron {
                    HStack {
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.6))
                            .padding(.trailing, 14)
                    }
                }
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 20)
                    Text(title)
                        .font(.system(size: 16, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var separator: some View {
        Rectangle()
            .fill(doSeparator)
            .frame(height: 1)
            .padding(.leading, 24)
            .padding(.trailing, 24)
    }

    private var runButton: some View {
        Button(action: run) {
            HStack(spacing: 10) {
                Image(systemName: "lock.open")
                    .font(.system(size: 14, weight: .medium))
                Text(running ? "Running…" : "Run Chain")
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(doCardColor)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(running)
    }

    // MARK: Expanded log screen

    private var logScreen: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 0) {
                VStack(spacing: 6) {
                    Text("TerminusChain")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    if running {
                        Text("Running…")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.7))
                    } else {
                        Text(statusText)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(statusColor)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.top, 14)
                .padding(.horizontal, 25)

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(entries) { entry in
                                logRow(entry).id(entry.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 25)
                        .padding(.vertical, 14)
                    }
                    .onChange(of: entries.count) { _, _ in
                        if let last = entries.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }

                if running {
                    DoubleHelixIndicator()
                        .padding(.vertical, 24)
                } else {
                    Text("Tap anywhere to close")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.bottom, 18)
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
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
    }

    // MARK: Floating completion badge (Revealer-team emblem)

    private var completionBadge: some View {
        BadgeView(proofDetail: proofDetail, onDismiss: {
            withAnimation(.easeInOut(duration: 0.3)) { showBadge = false }
        })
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
        proofDetail = ""
        showBadge = false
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
                    if stage == 1 { proofDetail = detail } // KRW init: keep slide/base for the badge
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
                    showBadge = true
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

// MARK: - Completion badge

private struct BadgeView: View {
    let proofDetail: String
    let onDismiss: () -> Void

    @State private var appear = false
    @State private var bob = false

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Color.white.opacity(0.12))
                Circle().stroke(Color.white.opacity(0.35), lineWidth: 1.5)
                Image(systemName: "eye")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(width: 92, height: 92)

            Text("REVEALER TEAM")
                .font(.system(size: 19, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text("Kernel R/W proven")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.green.opacity(0.95))

            if !proofDetail.isEmpty {
                Text(proofDetail)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
            }

            Text("Tap to dismiss")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 26)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.black.opacity(0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
        .scaleEffect(appear ? 1 : 0.5)
        .opacity(appear ? 1 : 0)
        .offset(y: bob ? -7 : 7)
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .onTapGesture(perform: onDismiss)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { appear = true }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { bob = true }
        }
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

private struct SettingsSheet: View {
    let statusText: String
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("About") {
                    Text("TerminusChain \(version)")
                    Text("Kernel read/write research demo for iOS 27.0 – 27.2.1. Runs the public Terminus chain and proves kernel read/write, then halts at SPTM.")
                }
                Section("Last run") {
                    Text(statusText)
                }
                Section("Supported builds") {
                    Text("iOS 27.0 – 27.2.1 (builds 24A437, 24A446, 24A94232, 24A94425, 24B119, 24B156, 24B91034)")
                    Text("iPhone12,1 – iPhone19,4 and iPad14,5, iPad16,1, iPad17,1")
                }
                Section("Notes") {
                    Text("Stage 1 only proceeds for machine/build pairs listed in the Terminus offset table (sources/kaslr/offsets.c). Anything else fails early with \"unsupported machine/build\".")
                    Text("Restart SpringBoard and Reboot Userspace require a full userland jailbreak, which this build does not install — it stops at kernel R/W by design.")
                }
            }
            .navigationTitle("Settings")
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