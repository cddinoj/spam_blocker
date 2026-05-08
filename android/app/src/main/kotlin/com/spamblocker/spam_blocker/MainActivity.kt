package com.spamblocker.spam_blocker

import android.database.Cursor
import android.provider.CallLog
import android.provider.Telephony
import android.telephony.SmsManager
import android.util.Log
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.*

class MainActivity : FlutterActivity() {
    private val SMS_CHANNEL = "com.spamblocker.app/sms"
    private val CALL_LOG_CHANNEL = "com.spamblocker.app/call_log"
    private val SMS_SEND_CHANNEL = "com.spamblocker.app/sms_send"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Channel for reading SMS
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getRecentMessages" -> {
                        val limit = call.argument<Int>("limit") ?: 50
                        val messages = getRecentSmsMessages(limit)
                        result.success(messages)
                    }
                    else -> result.notImplemented()
                }
            }

        // Channel for reading Call Log
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CALL_LOG_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getRecentCalls" -> {
                        val limit = call.argument<Int>("limit") ?: 50
                        val calls = getRecentCallLog(limit)
                        result.success(calls)
                    }
                    else -> result.notImplemented()
                }
            }

        // Channel for sending SMS
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_SEND_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sendSms" -> {
                        val phoneNumber = call.argument<String>("phoneNumber") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        val success = sendSms(phoneNumber, message)
                        result.success(success)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getRecentSmsMessages(limit: Int): List<Map<String, Any?>> {
        val messages = mutableListOf<Map<String, Any?>>()
        val contentResolver = contentResolver
        val cursor: Cursor? = contentResolver.query(
            Telephony.Sms.CONTENT_URI,
            null,
            null,
            null,
            "${Telephony.Sms.DATE} DESC LIMIT $limit"
        )

        cursor?.use { c ->
            val idIndex = c.getColumnIndex(Telephony.Sms._ID)
            val addressIndex = c.getColumnIndex(Telephony.Sms.ADDRESS)
            val bodyIndex = c.getColumnIndex(Telephony.Sms.BODY)
            val dateIndex = c.getColumnIndex(Telephony.Sms.DATE)
            val readIndex = c.getColumnIndex(Telephony.Sms.READ)
            val threadIdIndex = c.getColumnIndex(Telephony.Sms.THREAD_ID)

            while (c.moveToNext()) {
                try {
                    val msgMap = HashMap<String, Any?>()
                    msgMap["id"] = if (idIndex >= 0) c.getString(idIndex) else ""
                    msgMap["address"] = if (addressIndex >= 0) c.getString(addressIndex) ?: "" else ""
                    msgMap["body"] = if (bodyIndex >= 0) c.getString(bodyIndex) ?: "" else ""
                    msgMap["date"] = if (dateIndex >= 0) c.getLong(dateIndex) else 0L
                    msgMap["isRead"] = if (readIndex >= 0) c.getInt(readIndex) else 0
                    msgMap["threadId"] = if (threadIdIndex >= 0) c.getInt(threadIdIndex) else 0
                    if (msgMap["body"] != "") {
                        messages.add(msgMap)
                    }
                } catch (e: Exception) {
                    Log.e("SmsService", "Error reading SMS: ${e.message}")
                }
            }
        }
        return messages
    }

    private fun getRecentCallLog(limit: Int): List<Map<String, Any?>> {
        val calls = mutableListOf<Map<String, Any?>>()
        val contentResolver = contentResolver
        val cursor: Cursor? = contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            null,
            null,
            null,
            "${CallLog.Calls.DATE} DESC LIMIT $limit"
        )

        cursor?.use { c ->
            val idIndex = c.getColumnIndex(CallLog.Calls._ID)
            val numberIndex = c.getColumnIndex(CallLog.Calls.NUMBER)
            val nameIndex = c.getColumnIndex(CallLog.Calls.CACHED_NAME)
            val typeIndex = c.getColumnIndex(CallLog.Calls.TYPE)
            val dateIndex = c.getColumnIndex(CallLog.Calls.DATE)
            val durationIndex = c.getColumnIndex(CallLog.Calls.DURATION)

            while (c.moveToNext()) {
                try {
                    val callMap = HashMap<String, Any?>()
                    callMap["id"] = if (idIndex >= 0) c.getString(idIndex) else ""
                    callMap["number"] = if (numberIndex >= 0) c.getString(numberIndex) ?: "" else ""
                    callMap["name"] = if (nameIndex >= 0) c.getString(nameIndex) ?: "" else ""
                    callMap["type"] = if (typeIndex >= 0) c.getInt(typeIndex) else 0
                    callMap["date"] = if (dateIndex >= 0) c.getLong(dateIndex) else 0L
                    callMap["duration"] = if (durationIndex >= 0) c.getLong(durationIndex) else 0L
                    calls.add(callMap)
                } catch (e: Exception) {
                    Log.e("CallLogService", "Error reading call log: ${e.message}")
                }
            }
        }
        return calls
    }

    private fun sendSms(phoneNumber: String, message: String): Boolean {
        return try {
            val smsManager = SmsManager.getDefault()
            smsManager.sendTextMessage(phoneNumber, null, message, null, null)
            Log.i("SmsSend", "SMS sent to $phoneNumber: $message")
            true
        } catch (e: Exception) {
            Log.e("SmsSend", "Failed to send SMS: ${e.message}")
            false
        }
    }
}