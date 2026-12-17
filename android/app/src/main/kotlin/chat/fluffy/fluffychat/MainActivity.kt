package chat.fluffy.fluffychat

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import com.hiennv.flutter_callkit_incoming.CallkitIncomingBroadcastReceiver
import com.hiennv.flutter_callkit_incoming.Data
import com.hiennv.flutter_callkit_incoming.getDataActiveCalls
import com.hiennv.flutter_callkit_incoming.getDataActiveCallsForFlutter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine? {
        return provideEngine(this)
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
    }

    // Back at the root. The default finishes the activity, but the static
    // engine below lives on without one, and plugins that need an activity
    // (callkit, webrtc permissions) then silently fail on the next call.
    // Moving the task to the back is also what Android 12+ does on Back.
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Plugin registration is handled in provideEngine (automaticallyRegisterPlugins = true).
        // The vibrator channel is registered in provideEngine so it works in the
        // FCM background isolate too. Activity-only channels stay here.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "chat.fluffy.fluffychat/permissions",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canUseFullScreenIntent" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                        result.success(nm.canUseFullScreenIntent())
                    } else {
                        result.success(true)
                    }
                }
                "openFullScreenIntentSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        try {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                                    Uri.parse("package:$packageName"),
                                ),
                            )
                        } catch (_: Exception) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.parse("package:$packageName"),
                                ),
                            )
                        }
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        var engine: FlutterEngine? = null

        fun provideEngine(context: Context): FlutterEngine {
            val eng = engine ?: FlutterEngine(context, emptyArray(), true, false)
            engine = eng
            registerRingerVibrationChannel(context.applicationContext, eng)
            registerCallkitChannel(context.applicationContext, eng)
            return eng
        }

        // The callkit plugin forgets its context when the activity is
        // destroyed ("Don't keep activities", low memory), although the engine
        // and the FCM service keep running: showing a call then does nothing
        // and ending or listing calls throws. These are the plugin's own
        // implementations of the three methods with the application context.
        private fun registerCallkitChannel(
            appContext: Context,
            engine: FlutterEngine,
        ) {
            MethodChannel(
                engine.dartExecutor.binaryMessenger,
                "chat.fluffy.fluffychat/callkit",
            ).setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        val data = Data(call.arguments() ?: emptyMap())
                        data.from = "notification"
                        shownCalls.add(data.id)
                        appContext.sendBroadcast(
                            CallkitIncomingBroadcastReceiver.getIntentIncoming(
                                appContext,
                                data.toBundle(),
                            ),
                        )
                        result.success(null)
                    }
                    "end" -> {
                        call.arguments<String>()?.let { endCall(appContext, it) }
                        result.success(null)
                    }
                    "activeCalls" ->
                        result.success(getDataActiveCallsForFlutter(appContext))
                    else -> result.notImplemented()
                }
            }
        }

        private val shownCalls = mutableSetOf<String>()

        private fun endCall(
            appContext: Context,
            id: String,
            attempts: Int = 10,
        ) {
            val data = getDataActiveCalls(appContext).firstOrNull { it.id == id }
            if (data == null) {
                // "show" is a broadcast as well. If the plugin hasn't received
                // it yet, the call would start to ring after its end.
                if (id in shownCalls && attempts > 0) {
                    Handler(Looper.getMainLooper()).postDelayed(
                        { endCall(appContext, id, attempts - 1) },
                        200,
                    )
                }
                return
            }
            shownCalls.remove(id)
            appContext.sendBroadcast(
                if (data.isAccepted) {
                    CallkitIncomingBroadcastReceiver.getIntentEnded(
                        appContext,
                        data.toBundle(),
                    )
                } else {
                    CallkitIncomingBroadcastReceiver.getIntentDecline(
                        appContext,
                        data.toBundle(),
                    )
                },
            )
        }

        // Repeating ringtone-class vibration. Owned by the engine so it works in
        // both the foreground activity and the FCM background isolate.
        private var vibrator: Vibrator? = null

        private fun registerRingerVibrationChannel(
            appContext: Context,
            engine: FlutterEngine,
        ) {
            MethodChannel(
                engine.dartExecutor.binaryMessenger,
                "chat.fluffy.fluffychat/ringer_vibration",
            ).setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        startRingerVibration(appContext)
                        result.success(true)
                    }
                    "stop" -> {
                        stopRingerVibration()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        private fun ensureVibrator(context: Context): Vibrator? {
            val cached = vibrator
            if (cached != null) return cached
            val v = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                    as VibratorManager
                vm.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            vibrator = v
            return v
        }

        private fun startRingerVibration(context: Context) {
            val v = ensureVibrator(context) ?: return
            if (!v.hasVibrator()) return
            v.cancel()
            // wait 0ms, vibrate 1000ms, pause 1000ms — repeat from index 0.
            val timings = longArrayOf(0L, 1000L, 1000L)
            val attrs = AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                .build()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                v.vibrate(VibrationEffect.createWaveform(timings, 0), attrs)
            } else {
                @Suppress("DEPRECATION")
                v.vibrate(timings, 0, attrs)
            }
        }

        private fun stopRingerVibration() {
            vibrator?.cancel()
        }
    }
}
