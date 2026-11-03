package com.budgy.budgy

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        const val ACTION_ADD_EXPENSE = "com.budgy.budgy.ADD_EXPENSE"
        const val EXTRA_ROUTE = "route"
        const val QUICK_EXPENSE_ROUTE = "/add-expense"
        private const val CHANNEL = "budgy/quick_actions"
        private const val FILE_CHANNEL = "budgy/files"
        private const val CREATE_FILE_REQUEST = 7101
        private const val OPEN_FILE_REQUEST = 7102
    }

    private var pendingFileResult: MethodChannel.Result? = null
    private var pendingText: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveTextFile" -> {
                        if (pendingFileResult != null) {
                            result.error("busy", "Another file operation is open.", null)
                            return@setMethodCallHandler
                        }
                        pendingFileResult = result
                        pendingText = call.argument<String>("text") ?: ""
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = call.argument<String>("mime") ?: "text/plain"
                            putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "Budgy-backup.json")
                        }
                        startActivityForResult(intent, CREATE_FILE_REQUEST)
                    }
                    "openTextFile" -> {
                        if (pendingFileResult != null) {
                            result.error("busy", "Another file operation is open.", null)
                            return@setMethodCallHandler
                        }
                        pendingFileResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                        }
                        startActivityForResult(intent, OPEN_FILE_REQUEST)
                    }
                    "saveAutomaticBackup" -> {
                        val text = call.arguments as? String ?: ""
                        File(filesDir, "budgy-auto-backup.json").writeText(text)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val result = pendingFileResult ?: return
        if (resultCode != RESULT_OK || data?.data == null) {
            result.success(null)
            pendingFileResult = null
            pendingText = null
            return
        }
        try {
            if (requestCode == CREATE_FILE_REQUEST) {
                contentResolver.openOutputStream(data.data!!, "wt")!!.bufferedWriter().use {
                    it.write(pendingText ?: "")
                }
                result.success(true)
            } else if (requestCode == OPEN_FILE_REQUEST) {
                val text = contentResolver.openInputStream(data.data!!)!!.bufferedReader().use {
                    it.readText()
                }
                result.success(text)
            }
        } catch (error: Exception) {
            result.error("file_error", error.message, null)
        } finally {
            pendingFileResult = null
            pendingText = null
        }
    }

    override fun getInitialRoute(): String? {
        return routeFromIntent(intent) ?: super.getInitialRoute()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        routeFromIntent(intent)?.let { route ->
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, CHANNEL).invokeMethod("openRoute", route)
            }
        }
    }

    private fun routeFromIntent(intent: Intent?): String? {
        if (intent == null) return null
        if (intent.action == ACTION_ADD_EXPENSE) return QUICK_EXPENSE_ROUTE
        return intent.getStringExtra(EXTRA_ROUTE)?.takeIf { it == QUICK_EXPENSE_ROUTE }
    }
}
