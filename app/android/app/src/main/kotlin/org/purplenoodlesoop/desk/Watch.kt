package org.purplenoodlesoop.desk

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/// Watches the machines while nobody looks at desk. It runs Dart of its own,
/// `watch` in main.dart, which holds the connections and notifies; so it goes on
/// when the window is closed, and starts again without one.
class Watch : Service() {
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == STOP) {
            kept(this).edit().putBoolean(ON, false).apply()
            stopSelf()
            return START_NOT_STICKY
        }
        try {
            startForeground(RUNNING, notification())
        } catch (refused: IllegalStateException) {
            // Android lets a service start only at certain moments. desk starts it
            // again when it is opened.
            Log.w(TAG, "may not run now: $refused")
            stopSelf()
            return START_NOT_STICKY
        }
        val isOpened = intent?.action == OPENED
        if (engine == null) {
            begin(isOpened)
        } else if (isOpened) {
            channel?.invokeMethod("opened", null)
        }
        return START_STICKY
    }

    private fun begin(isOpened: Boolean) {
        kept(this).edit().putBoolean(ON, true).apply()
        val engine = FlutterEngine(applicationContext)
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "desk/phone")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "files" -> result.success(filesDir.path)
                "begun" -> result.success(mapOf("opened" to isOpened, "held" to Held.now))
                else -> result.notImplemented()
            }
        }
        Held.changed = { channel.invokeMethod("held", it) }
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(FlutterInjector.instance().flutterLoader().findAppBundlePath(), "watch"),
        )
        this.engine = engine
        this.channel = channel
    }

    override fun onDestroy() {
        Held.changed = null
        channel = null
        engine?.destroy()
        engine = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun notification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL, "desk running", NotificationManager.IMPORTANCE_MIN)
            channel.description = "Keeps desk connected to your machines."
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_MIN)
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)
        val stop = Intent(this, Watch::class.java).setAction(STOP)
        @Suppress("DEPRECATION")
        return builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("desk")
            .setContentText("Connected to your machines")
            .setContentIntent(open?.let { PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE) })
            .addAction(0, "Stop", PendingIntent.getService(this, 0, stop, PendingIntent.FLAG_IMMUTABLE))
            .setOngoing(true)
            .setShowWhen(false)
            .build()
    }

    companion object {
        private const val TAG = "desk"
        private const val CHANNEL = "desk-running"
        private const val RUNNING = 1
        private const val OPENED = "opened"
        private const val STOP = "stop"
        private const val ON = "on"

        private fun kept(context: Context) = context.getSharedPreferences("watch", Context.MODE_PRIVATE)

        /// The owner has desk in front of them.
        fun opened(context: Context) = start(context, Intent(context, Watch::class.java).setAction(OPENED))

        /// Android has ended desk, with an update or as it restarted.
        fun again(context: Context) = start(context, Intent(context, Watch::class.java))

        private fun start(context: Context, service: Intent) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(service)
            } else {
                context.startService(service)
            }
        }

        /// Whether the owner had it on. A desk from before there was a Stop always did.
        fun isOn(context: Context) = kept(context).getBoolean(ON, true)
    }
}

/// Whether something goes on in desk's window that an update must not cut off, as
/// its Dart says. The service, which may be the one that installs, cannot see it.
internal object Held {
    var changed: ((Boolean) -> Unit)? = null
    var now = false
        set(value) {
            if (field == value) return
            field = value
            changed?.invoke(value)
        }
}

/// An update ends desk and all that ran in it, and so does a restart of the phone.
/// Android tells it afterwards and lets the service start, though nobody opened desk.
class Returned : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED && intent.action != Intent.ACTION_BOOT_COMPLETED) return
        if (Watch.isOn(context)) Watch.again(context)
    }
}
