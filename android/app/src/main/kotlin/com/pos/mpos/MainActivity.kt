package com.pos.mpos

import com.pos.mpos.bridge.PosHardwareChannelHandler
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private val hardwareChannelHandler = PosHardwareChannelHandler()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        hardwareChannelHandler.attach(flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        hardwareChannelHandler.detach()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
