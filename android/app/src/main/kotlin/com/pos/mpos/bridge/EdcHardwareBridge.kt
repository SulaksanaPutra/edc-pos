package com.pos.mpos.bridge

import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

interface EdcHardwareBridge {
    fun attachTelemetrySink(idempotencyKey: String?, sink: EventChannel.EventSink)
    fun detachTelemetrySink()
    fun startEmvPayment(idempotencyKey: String, amountMinor: Long, result: MethodChannel.Result)
    fun abortPayment(result: MethodChannel.Result)
    fun queryBatchTotals(result: MethodChannel.Result)
    fun checkConnection(result: MethodChannel.Result)
}

class UnconfiguredEdcHardwareBridge : EdcHardwareBridge {
    private var telemetrySink: EventChannel.EventSink? = null

    override fun attachTelemetrySink(idempotencyKey: String?, sink: EventChannel.EventSink) {
        telemetrySink = sink
    }

    override fun detachTelemetrySink() {
        telemetrySink = null
    }

    override fun startEmvPayment(
        idempotencyKey: String,
        amountMinor: Long,
        result: MethodChannel.Result,
    ) {
        telemetrySink?.success(
            mapOf(
                "phase" to "DISCONNECTED",
                "message" to "EDC vendor SDK is not configured on this build.",
                "errorCode" to ERROR_NOT_CONFIGURED,
            ),
        )
        result.error(
            ERROR_NOT_CONFIGURED,
            "No native EDC hardware SDK is bound for this flavor.",
            null,
        )
    }

    override fun abortPayment(result: MethodChannel.Result) {
        result.success(null)
    }

    override fun queryBatchTotals(result: MethodChannel.Result) {
        result.error(
            ERROR_NOT_CONFIGURED,
            "No native EDC hardware SDK is bound for this flavor.",
            null,
        )
    }

    override fun checkConnection(result: MethodChannel.Result) {
        result.success(false)
    }

    companion object {
        const val ERROR_NOT_CONFIGURED = "EDC_NOT_CONFIGURED"
    }
}
