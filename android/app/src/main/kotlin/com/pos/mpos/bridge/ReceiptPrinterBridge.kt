package com.pos.mpos.bridge

import io.flutter.plugin.common.MethodChannel

interface ReceiptPrinterBridge {
    fun discoverPrinters(result: MethodChannel.Result)
    fun setActivePrinter(deviceId: String, result: MethodChannel.Result)
    fun getStatus(result: MethodChannel.Result)
    fun printReceipt(
        orderId: String,
        receiptNumber: String,
        printCount: Int,
        isDuplicate: Boolean,
        bytes: ByteArray,
        result: MethodChannel.Result,
    )
    fun sendRawBytes(bytes: ByteArray, result: MethodChannel.Result)
}

class UnconfiguredReceiptPrinterBridge : ReceiptPrinterBridge {
    override fun discoverPrinters(result: MethodChannel.Result) {
        result.success(emptyList<Map<String, Any>>())
    }

    override fun setActivePrinter(deviceId: String, result: MethodChannel.Result) {
        result.error(
            ERROR_NOT_CONFIGURED,
            "No native receipt printer SDK is bound for this flavor.",
            null,
        )
    }

    override fun getStatus(result: MethodChannel.Result) {
        result.success("BLUETOOTH_TIMEOUT")
    }

    override fun printReceipt(
        orderId: String,
        receiptNumber: String,
        printCount: Int,
        isDuplicate: Boolean,
        bytes: ByteArray,
        result: MethodChannel.Result,
    ) {
        result.error(
            ERROR_NOT_CONFIGURED,
            "No native receipt printer SDK is bound for this flavor.",
            null,
        )
    }

    override fun sendRawBytes(bytes: ByteArray, result: MethodChannel.Result) {
        result.error(
            ERROR_NOT_CONFIGURED,
            "No native receipt printer SDK is bound for this flavor.",
            null,
        )
    }

    companion object {
        const val ERROR_NOT_CONFIGURED = "PRINTER_NOT_CONFIGURED"
    }
}
