import Flutter
import UIKit
import Foundation
import ElasticApm
import OpenTelemetryApi

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

    private let channelName = "com.example.mobilelogging/logging"

    private var loggingChannel: FlutterMethodChannel?

    // MARK: - Application Lifecycle

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions:
            [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        initializeEDOT()

        return super.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )
    }

    // MARK: - Initialize EDOT

    private func initializeEDOT() {

        #if DEBUG && targetEnvironment(simulator)

        let agentConfig = AgentConfigBuilder()
            .withExportUrl(
                URL(string: "http://127.0.0.1:4318")!
            )
            .useConnectionType(.http)
            .addSpanFilter { _ in false }
            .build()

        let instrumentationConfig = InstrumentationConfigBuilder()
            .withCrashReporting(false)
            .withURLSessionInstrumentation(false)
            .withViewControllerInstrumentation(false)
            .withSystemMetrics(false)
            .withLifecycleEvents(false)
            .build()

        ElasticApmAgent.start(
            with: agentConfig,
            instrumentationConfig
        )

        #endif
    }

    // MARK: - Initialize Flutter Engine

    func didInitializeImplicitFlutterEngine(
        _ engineBridge: FlutterImplicitEngineBridge
    ) {

        GeneratedPluginRegistrant.register(
            with: engineBridge.pluginRegistry
        )

        let channel = FlutterMethodChannel(
            name: channelName,
            binaryMessenger:
                engineBridge.applicationRegistrar.messenger()
        )

        loggingChannel = channel

        channel.setMethodCallHandler { [weak self] call, result in

            guard let self = self else {
                result(
                    FlutterError(
                        code: "UNAVAILABLE",
                        message: "Logging service is unavailable",
                        details: nil
                    )
                )
                return
            }

            switch call.method {

            case "logError":
                self.handleLogError(
                    call: call,
                    result: result
                )

            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    // MARK: - Handle Error From Flutter

    private func handleLogError(
        call: FlutterMethodCall,
        result: FlutterResult
    ) {

        #if DEBUG && targetEnvironment(simulator)

        guard let arguments = call.arguments as? [String: Any],
              let message = arguments["message"] as? String,
              message == "Mobile Logging PoC - Test Error"
        else {

            result(
                FlutterError(
                    code: "INVALID_ARGUMENT",
                    message: "Only the synthetic test message is allowed",
                    details: nil
                )
            )

            return
        }

        emitErrorLog(message: message)

        result(true)

        #else

        result(
            FlutterError(
                code: "EDOT_DISABLED",
                message: "EDOT is enabled only on Debug Simulator builds",
                details: nil
            )
        )

        #endif
    }

    // MARK: - Emit OpenTelemetry Log

    private func emitErrorLog(message: String) {

        let logger = OpenTelemetry.instance.loggerProvider
            .loggerBuilder(
                instrumentationScopeName: "mobile-logging-poc.flutter.ios"
            )
            .build()

        logger.logRecordBuilder()
            .setSeverity(.error)
            .setBody(.string(message))
            .setAttributes([
                "event.name": .string("flutter.ios.test.error"),
                "poc.platform": .string("ios"),
                "poc.framework": .string("flutter"),
                "poc.source": .string("method_channel")
            ])
            .emit()
    }
}
