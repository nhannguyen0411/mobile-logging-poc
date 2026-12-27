import SwiftUI
import Foundation
import OSLog

struct ContentView: View {
    @State private var errorCount = 0
    @State private var lastMessage = "No error generated yet."
    private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.example.mobilelogging.ios",
        category: "MobileLoggingPoC"
    )
    private let testMessage = "Mobile Logging PoC - Test Error"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Mobile Logging PoC")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Native iOS · SwiftUI")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                GroupBox("Local baseline") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Errors generated")
                            .foregroundStyle(.secondary)
                        Text("\(errorCount)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                        Divider()
                        Text("Last event")
                            .foregroundStyle(.secondary)
                        Text(lastMessage)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: generateTestError) {
                    Text("Generate test error")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.accentColor)
                .accessibilityIdentifier("generate_test_error")

                Button("Reset", action: reset)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("reset")

                Text("Synthetic data only. Local console output; no SDK or network connection.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: 600, alignment: .center)
            .frame(maxWidth: .infinity)
        }
    }

    private func generateTestError() {
        do {
            throw DemoError.synthetic
        } catch {
            // Baseline hook: replace/augment with the EDOT Logs API in the next phase.
            logger.error("\(testMessage, privacy: .public)")
            errorCount += 1
            lastMessage = testMessage
        }
    }

    private func reset() {
        errorCount = 0
        lastMessage = "No error generated yet."
    }
}

private enum DemoError: Error {
    case synthetic
}
