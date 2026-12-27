import SwiftUI
import Foundation
import os
import OpenTelemetryApi

struct ContentView: View {
    @State private var errorCount = 0
    @State private var lastMessage = "No error generated yet."

    // MARK: - Local Console Logger

    private let logger = os.Logger(
        subsystem: Bundle.main.bundleIdentifier
            ?? "com.example.mobilelogging.ios",
        category: "MobileLoggingPoC"
    )

    private let testMessage = "Mobile Logging PoC - Test Error"

    // MARK: - UI

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Mobile Logging PoC")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)

                Text("Native iOS · SwiftUI · EDOT")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                GroupBox("EDOT iOS PoC") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Errors generated")
                            .foregroundStyle(.secondary)

                        Text("\(errorCount)")
                            .font(
                                .system(
                                    size: 36,
                                    weight: .bold,
                                    design: .rounded
                                )
                            )

                        Divider()

                        Text("Last event")
                            .foregroundStyle(.secondary)

                        Text(lastMessage)
                            .frame(
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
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

                Text("Synthetic data only. Manual error logging via EDOT iOS in Debug Simulator builds.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: 600, alignment: .center)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Generate Test Error

    private func generateTestError() {
        do {
            throw DemoError.synthetic
        } catch {
            // 1. Write error to local iOS console
            logger.error("\(testMessage, privacy: .public)")

            // 2. Send error log through EDOT SDK
            sendErrorLog(testMessage)

            // 3. Update UI
            errorCount += 1
            lastMessage = testMessage
        }
    }

    // MARK: - EDOT Error Logging

    private func sendErrorLog(_ message: String) {
        #if (DEBUG || EDOT_POC) && targetEnvironment(simulator)

        let otelLogger = OpenTelemetry.instance.loggerProvider
            .loggerBuilder(
                instrumentationScopeName: "mobile-logging-poc.ios"
            )
            .build()

        otelLogger.logRecordBuilder()
            .setSeverity(.error)
            .setBody(.string(message))
            .setAttributes([
                "event.name": .string("ios.test.error"),
                "poc.platform": .string("ios"),
                "poc.source": .string("manual")
            ])
            .emit()

        #endif
    }

    // MARK: - Reset

    private func reset() {
        errorCount = 0
        lastMessage = "No error generated yet."
    }
}

// MARK: - Synthetic Error

private enum DemoError: Error {
    case synthetic
}
