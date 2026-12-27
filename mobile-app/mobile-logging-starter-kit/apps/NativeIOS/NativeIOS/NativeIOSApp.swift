import SwiftUI
import UIKit
import Foundation
import ElasticApm

final class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions:
            [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {

        #if (DEBUG || EDOT_POC) && targetEnvironment(simulator)

        let agentConfig = AgentConfigBuilder()
            .withExportUrl(URL(string: "http://127.0.0.1:4318")!)
            .useConnectionType(.http)
            .withRemoteManagement(false)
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

        return true
    }
}

@main
struct NativeIOSApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self)
    private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
