package com.example.mobilelogging.flutter_poc

import android.app.Application
import android.content.pm.ApplicationInfo
import android.util.Log

import co.elastic.otel.android.ElasticApmAgent
import co.elastic.otel.android.exporters.configuration.ExportProtocol
import co.elastic.otel.android.processors.ProcessorFactory

import io.opentelemetry.sdk.logs.LogRecordProcessor
import io.opentelemetry.sdk.logs.export.BatchLogRecordProcessor
import io.opentelemetry.sdk.logs.export.LogRecordExporter
import io.opentelemetry.sdk.metrics.export.MetricExporter
import io.opentelemetry.sdk.metrics.export.MetricReader
import io.opentelemetry.sdk.trace.SpanProcessor
import io.opentelemetry.sdk.trace.export.SpanExporter

class PocApplication : Application() {

    var agent: ElasticApmAgent? = null
        private set

    override fun onCreate() {
        super.onCreate()

        val isDebuggable =
            (applicationInfo.flags and
                ApplicationInfo.FLAG_DEBUGGABLE) != 0

        if (!isDebuggable) {
            return
        }

        try {
            agent = ElasticApmAgent.builder(this)
                .setServiceName("FlutterPoC-Android")
                .setDeploymentEnvironment("poc")
                .setExportUrl("http://10.0.2.2:4318")
                .setExportProtocol(ExportProtocol.HTTP)
                .setProcessorFactory(
                    object : ProcessorFactory {

                        override fun createSpanProcessor(
                            exporter: SpanExporter?
                        ): SpanProcessor? {
                            return null
                        }

                        override fun createLogRecordProcessor(
                            exporter: LogRecordExporter?
                        ): LogRecordProcessor? {
                            return exporter?.let {
                                BatchLogRecordProcessor
                                    .builder(it)
                                    .build()
                            }
                        }

                        override fun createMetricReader(
                            exporter: MetricExporter?
                        ): MetricReader? {
                            return null
                        }
                    }
                )
                .build()

            Log.i("MobileLoggingPoC", "EDOT Android initialized")

        } catch (error: Exception) {
            Log.e(
                "MobileLoggingPoC",
                "EDOT initialization failed",
                error
            )
        }
    }
}