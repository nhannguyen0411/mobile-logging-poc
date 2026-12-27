package com.example.mobilelogging.flutter_poc

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

import io.opentelemetry.api.logs.Severity

import java.time.Instant

class MainActivity : FlutterActivity() {

    private val channelName =
        "com.example.mobilelogging/logging"

    private val scopeName =
        "mobile-logging-poc.flutter.android"

    private val testMessage =
        "Mobile Logging PoC - Test Error"

    private var loggingChannel: MethodChannel? = null

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        loggingChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        )

        loggingChannel?.setMethodCallHandler { call, result ->

            if (call.method != "logError") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val message = call.argument<String>("message")

            if (message != testMessage) {
                result.error(
                    "INVALID_MESSAGE",
                    "Only synthetic PoC messages are allowed",
                    null
                )
                return@setMethodCallHandler
            }

            val agent = (application as? PocApplication)?.agent

            if (agent == null) {
                result.error(
                    "EDOT_DISABLED",
                    "EDOT Android is not initialized",
                    null
                )
                return@setMethodCallHandler
            }

            try {
                val logger =
                    agent.getOpenTelemetry().logsBridge[scopeName]

                logger.logRecordBuilder()
                    .setTimestamp(Instant.now())
                    .setSeverity(Severity.ERROR)
                    .setSeverityText("ERROR")
                    .setBody(message)
                    .setAttribute(
                        "event.name",
                        "flutter.android.test.error"
                    )
                    .setAttribute("poc.platform", "android")
                    .setAttribute("poc.framework", "flutter")
                    .setAttribute("poc.source", "method_channel")
                    .emit()

                result.success(true)

            } catch (error: Exception) {
                result.error(
                    "EDOT_ERROR",
                    error.message,
                    null
                )
            }
        }
    }

    override fun cleanUpFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        loggingChannel?.setMethodCallHandler(null)
        loggingChannel = null

        super.cleanUpFlutterEngine(flutterEngine)
    }
}