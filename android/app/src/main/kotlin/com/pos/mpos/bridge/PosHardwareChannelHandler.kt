package com.pos.mpos.bridge

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class PosHardwareChannelHandler(
    private val edcBridge: EdcHardwareBridge = UnconfiguredEdcHardwareBridge(),
    private val printerBridge: ReceiptPrinterBridge = UnconfiguredReceiptPrinterBridge(),
) {
    private var edcMethodChannel: MethodChannel? = null
    private var edcTelemetryChannel: EventChannel? = null
    private var printerMethodChannel: MethodChannel? = null

    fun attach(messenger: BinaryMessenger) {
        edcMethodChannel = MethodChannel(messenger, EDC_METHOD_CHANNEL).also { channel ->
            channel.setMethodCallHandler(::handleEdcCall)
        }
        edcTelemetryChannel = EventChannel(messenger, EDC_TELEMETRY_CHANNEL).also { channel ->
            channel.setStreamHandler(
                object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                        val map = arguments as? Map<*, *>
                        val idempotencyKey = map?.get("idempotencyKey") as? String
                        edcBridge.attachTelemetrySink(idempotencyKey, events)
                    }

                    override fun onCancel(arguments: Any?) {
                        edcBridge.detachTelemetrySink()
                    }
                },
            )
        }
        printerMethodChannel = MethodChannel(messenger, PRINTER_METHOD_CHANNEL).also { channel ->
            channel.setMethodCallHandler(::handlePrinterCall)
        }
    }

    fun detach() {
        edcMethodChannel?.setMethodCallHandler(null)
        edcMethodChannel = null
        edcTelemetryChannel?.setStreamHandler(null)
        edcTelemetryChannel = null
        printerMethodChannel?.setMethodCallHandler(null)
        printerMethodChannel = null
        edcBridge.detachTelemetrySink()
    }

    private fun handleEdcCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startEmvPayment" -> {
                val idempotencyKey = call.argument<String>("idempotencyKey")?.trim().orEmpty()
                val amountMinor = (call.argument<Number>("amountMinor"))?.toLong() ?: 0L
                if (idempotencyKey.isEmpty()) {
                    result.error(ERROR_INVALID_PAYLOAD, "idempotencyKey must not be empty", null)
                    return
                }
                if (amountMinor <= 0L) {
                    result.error(ERROR_INVALID_PAYLOAD, "amountMinor must be strictly positive", null)
                    return
                }
                edcBridge.startEmvPayment(idempotencyKey, amountMinor, result)
            }
            "abortPayment" -> edcBridge.abortPayment(result)
            "queryBatchTotals" -> edcBridge.queryBatchTotals(result)
            "checkConnection" -> edcBridge.checkConnection(result)
            else -> result.notImplemented()
        }
    }

    private fun handlePrinterCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "discoverPrinters" -> printerBridge.discoverPrinters(result)
            "setActivePrinter" -> {
                val deviceId = call.argument<String>("deviceId")?.trim().orEmpty()
                if (deviceId.isEmpty()) {
                    result.error(ERROR_INVALID_PAYLOAD, "deviceId must not be empty", null)
                    return
                }
                printerBridge.setActivePrinter(deviceId, result)
            }
            "getStatus" -> printerBridge.getStatus(result)
            "printReceipt" -> {
                val orderId = call.argument<String>("orderId")?.trim().orEmpty()
                val receiptNumber = call.argument<String>("receiptNumber")?.trim().orEmpty()
                val printCount = call.argument<Int>("printCount") ?: 0
                val isDuplicate = call.argument<Boolean>("isDuplicate") ?: (printCount >= 1)
                val bytes = call.argument<ByteArray>("bytes")
                if (orderId.isEmpty() || bytes == null || bytes.isEmpty()) {
                    result.error(ERROR_INVALID_PAYLOAD, "orderId and bytes are required", null)
                    return
                }
                printerBridge.printReceipt(
                    orderId = orderId,
                    receiptNumber = receiptNumber,
                    printCount = printCount,
                    isDuplicate = isDuplicate,
                    bytes = bytes,
                    result = result,
                )
            }
            "sendRawBytes" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null || bytes.isEmpty()) {
                    result.error(ERROR_INVALID_PAYLOAD, "bytes must not be empty", null)
                    return
                }
                printerBridge.sendRawBytes(bytes, result)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        const val EDC_METHOD_CHANNEL = "com.pos/edc_hardware"
        const val EDC_TELEMETRY_CHANNEL = "com.pos/edc_telemetry"
        const val PRINTER_METHOD_CHANNEL = "com.pos/esc_pos_printer"
        const val ERROR_INVALID_PAYLOAD = "INVALID_PAYLOAD"
    }
}
