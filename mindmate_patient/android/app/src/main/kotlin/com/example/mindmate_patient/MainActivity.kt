package com.example.mindmate_patient

import android.telephony.SmsManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "sms_channel"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "sendSms") {
                val phone = call.argument<String>("phone")
                val msg = call.argument<String>("msg")
                if (phone != null && msg != null) {
                    try {
                        val smsManager = SmsManager.getDefault()
                        smsManager.sendTextMessage(phone, null, msg, null, null)
                        result.success("SMS Sent Successfully")
                    } catch (e: Exception) {
                        result.error("FAILED", "Failed to send SMS", e.message)
                    }
                } else {
                    result.error("INVALID", "Phone or msg cannot be null", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
