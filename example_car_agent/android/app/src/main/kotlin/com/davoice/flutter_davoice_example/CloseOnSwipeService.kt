package com.davoice.flutter_davoice_example

import android.app.Service
import android.content.Intent
import android.os.IBinder

/**
 * Background listening, closing (as the React Native car agent's KeepAliveService.onTaskRemoved): swiping the app away from
 * Recents closes it for real (microphone, wake word, notification) instead of leaving the detector running in the process. The
 * wake word library's microphone foreground service keeps the process alive off screen and stops with the task (manifest
 * stopWithTask). Started by MainActivity while the app is on screen; it does nothing else.
 */
class CloseOnSwipeService : Service() {
  override fun onBind(intent: Intent?): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_NOT_STICKY

  override fun onTaskRemoved(rootIntent: Intent?) {
    super.onTaskRemoved(rootIntent)
    // stopped first: a service still started when its process ends is restarted by Android as a crashed one (2026-12-09 S20: the
    // process came back 1 s later)
    stopSelf()
    android.os.Process.killProcess(android.os.Process.myPid())
  }
}
