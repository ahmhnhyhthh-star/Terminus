import SwiftUI
import UIKit

struct ContentView: View {
    private enum Phase: Int {
        case idle = 0
        case kaslr = 1
        case exploit = 2
        case find = 3
        case remote = 4        // remotecall'ing... (1/3)
        case done = 5
        case failed = 6
        case remote2 = 7       // remotecall'ing... (2/3)
        case remote3 = 8       // remotecall'ing... (3/3)
    }

    @State private var phase: Phase = .idle
    @State private var diagnosticLog = ""
    @AppStorage("overlayVisible") private var overlayVisible = false

    private var title: String {
        switch phase {
        case .idle: return "do it"
        case .failed: return "failed — reboot and try again"
        case .kaslr: return "defeating kASLR..."
        case .exploit: return "running exploit..."
        case .find: return "finding SpringBoard..."
        case .remote: return "remotecalling... (1/3)"
        case .remote2: return "remotecalling... (2/3)"
        case .remote3: return "remotecalling... (3/3)"
        case .done: return "done!"
        }
    }

    private var isEnabled: Bool {
        phase == .idle || phase == .done || phase == .failed
    }

    private var isBlue: Bool {
        phase == .idle || phase == .done
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Text(RCDemoTargetSummary())
                .font(.footnote)
                .foregroundColor(.secondary)
            Text(title)
                .foregroundColor(.secondary)
            Button(action: toggleOverlay) {
                Label(overlayVisible ? "إيقاف الصورة" : "تشغيل الصورة",
                      systemImage: "power")
                    .foregroundColor(isBlue ? .blue : .primary)
            }
            .buttonStyle(.plain)
            .disabled(!isEnabled)
            if !diagnosticLog.isEmpty {
                ScrollView {
                    Text(diagnosticLog)
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 260)
                .padding(.horizontal, 16)
            }
            Spacer()
        }
        .navigationTitle("Demo")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if CommandLine.arguments.contains("--auto-run") {
                // Give the first frame a moment to render before starting.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    run(showOverlay: true)
                }
            }
        }
    }

    private func toggleOverlay() {
        guard isEnabled else { return }
        run(showOverlay: !overlayVisible)
    }

    private func loadDiagnosticLog() {
        guard let directory = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = directory.appendingPathComponent("Demo.log")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            diagnosticLog = "Demo.log is unavailable"
            return
        }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        diagnosticLog = lines.suffix(40).joined(separator: "\n")
    }

    private func run(showOverlay: Bool) {
        guard isEnabled else { return }
        diagnosticLog = ""
        phase = .kaslr
        // Long exploit phases: keep the display from sleeping mid-run.
        UIApplication.shared.isIdleTimerDisabled = true
        RemoteCallRun(showOverlay) { newPhase in
            DispatchQueue.main.async {
                if let mapped = Phase(rawValue: Int(newPhase.rawValue)) {
                    phase = mapped
                    if mapped == .failed {
                        UIApplication.shared.isIdleTimerDisabled = false
                        loadDiagnosticLog()
                    } else if mapped == .done {
                        overlayVisible = showOverlay
                        UIApplication.shared.isIdleTimerDisabled = false
                    }
                }
            }
        }
    }
}
