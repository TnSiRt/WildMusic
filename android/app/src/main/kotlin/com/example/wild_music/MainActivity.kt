
package com.example.wild_music

import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings

import com.ryanheise.audioservice.AudioServiceActivity

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {

    private val channelName = "wild_music/media"
    private val deleteRequestCode = 7011

    private var pendingDelete: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                // ===== DELETE SONG =====
                "deleteSong" -> {
                    val id = call.argument<Number>("id")?.toLong()

                    if (id == null) {
                        result.error(
                            "INVALID_ID",
                            "Song ID is missing",
                            null
                        )
                    } else {
                        deleteSong(id, result)
                    }
                }

                // ===== CHECK PERMISSION =====
                "canManageMedia" -> {
                    val granted =
                        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        MediaStore.canManageMedia(this)

                    result.success(granted)
                }

                // ===== REQUEST PERMISSION =====
                "requestManageMedia" -> {
                    requestManageMedia(result)
                }

                else -> result.notImplemented()
            }
        }
    }

    // ==================== DELETE ====================

    private fun deleteSong(
        id: Long,
        result: MethodChannel.Result
    ) {
        if (pendingDelete != null) {
            result.error(
                "BUSY",
                "Deletion already in progress",
                null
            )
            return
        }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.error(
                "UNSUPPORTED",
                "Android 11 or newer is required",
                null
            )
            return
        }

        try {
            val collection = MediaStore.Audio.Media.getContentUri(
                MediaStore.VOLUME_EXTERNAL
            )

            val uri = ContentUris.withAppendedId(
                collection,
                id
            )

            val request = MediaStore.createDeleteRequest(
                contentResolver,
                listOf(uri)
            )

            pendingDelete = result

            startIntentSenderForResult(
                request.intentSender,
                deleteRequestCode,
                null,
                0,
                0,
                0
            )
        } catch (error: Exception) {
            pendingDelete = null

            result.error(
                "DELETE_ERROR",
                error.message,
                null
            )
        }
    }

    // ==================== PERMISSION ====================

    private fun requestManageMedia(
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.error(
                "UNSUPPORTED",
                "Android 12 or newer is required",
                null
            )
            return
        }

        try {
            if (MediaStore.canManageMedia(this)) {
                result.success(true)
                return
            }

            val intent = Intent(
                Settings.ACTION_REQUEST_MANAGE_MEDIA
            ).apply {
                data = Uri.parse("package:$packageName")
            }

            startActivity(intent)

            // Открыли настройки, но пользователь
            // ещё не обязательно выдал разрешение.
            result.success(false)

        } catch (error: Exception) {
            result.error(
                "PERMISSION_ERROR",
                error.message,
                null
            )
        }
    }

    // ==================== ACTIVITY RESULT ====================

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {
        super.onActivityResult(
            requestCode,
            resultCode,
            data
        )

        if (requestCode == deleteRequestCode) {
            val result = pendingDelete
            pendingDelete = null

            result?.success(
                resultCode == Activity.RESULT_OK
            )
        }
    }
}
