package com.example.lockate

import android.os.Build
import androidx.core.view.WindowInsetsCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private val SHAPE_CHANNEL = "com.example.lockate/shape"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    setShapeMethodChannel(flutterEngine)
  }

  private fun setShapeMethodChannel(flutterEngine: FlutterEngine) {
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHAPE_CHANNEL)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "getShape" -> {
            // Detect if the device is round using WindowInsets
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
              val windowInsets = this.window?.decorView?.rootWindowInsets
              if (windowInsets != null) {
                val compatInsets = WindowInsetsCompat.toWindowInsetsCompat(
                  windowInsets,
                  this.window?.decorView
                )
                val isRound = compatInsets?.isRound == true
                result.success(if (isRound) 0 else 1) // 0=round, 1=square
              } else {
                result.success(1) // Default to square if can't determine
              }
            } else {
              // Fallback for older API levels
              result.success(1) // Default to square
            }
          }
          else -> result.notImplemented()
        }
      }
  }
}
