package media.cadmore.cadmore_player

import android.app.Activity
import android.app.Application
import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.util.Rational
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Picture in picture for the Player. Android's web view has none, so the whole
 * app floats in a small window. The app has nothing to add to its activity
 * beyond android:supportsPictureInPicture="true" in its manifest.
 */
class CadmorePlayerPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.UserLeaveHintListener,
    Application.ActivityLifecycleCallbacks {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private var binding: ActivityPluginBinding? = null
    private val activity: Activity? get() = binding?.activity
    private var playing = false
    private var floated = false

    // The floating window's play/pause button reaches the app as a broadcast.
    private val playPauseAction get() = context.packageName + ".cadmore.PLAY_PAUSE"
    private val playPause = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            channel.invokeMethod(if (playing) "pause" else "play", null)
        }
    }

    override fun onAttachedToEngine(flutter: FlutterPlugin.FlutterPluginBinding) {
        context = flutter.applicationContext
        channel = MethodChannel(flutter.binaryMessenger, "media.cadmore/player_pip")
        channel.setMethodCallHandler(this)
        val filter = IntentFilter(playPauseAction)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(playPause, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(playPause, filter)
        }
    }

    override fun onDetachedFromEngine(flutter: FlutterPlugin.FlutterPluginBinding) {
        context.unregisterReceiver(playPause)
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(activityBinding: ActivityPluginBinding) {
        binding = activityBinding
        activityBinding.addOnUserLeaveHintListener(this)
        activityBinding.activity.application.registerActivityLifecycleCallbacks(this)
    }

    override fun onDetachedFromActivity() {
        binding?.removeOnUserLeaveHintListener(this)
        activity?.application?.unregisterActivityLifecycleCallbacks(this)
        binding = null
    }

    override fun onReattachedToActivityForConfigChanges(activityBinding: ActivityPluginBinding) =
        onAttachedToActivity(activityBinding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(update())
            "setPlaying" -> {
                playing = call.arguments as Boolean
                update()
                result.success(null)
            }
            "enter" -> result.success(enter())
            "isFloating" -> {
                val now = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                    activity?.isInPictureInPictureMode == true
                if (now) floated = true
                result.success(now)
            }
            else -> result.notImplemented()
        }
    }

    private fun hasFeature() =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            context.packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    /** Gives Android the window's shape and button. False if the app cannot float. */
    private fun update(): Boolean {
        val current = activity ?: return false
        if (!hasFeature()) return false
        return try {
            current.setPictureInPictureParams(params(current))
            true
        } catch (undeclared: IllegalStateException) {
            false // the manifest does not say supportsPictureInPicture
        }
    }

    private fun params(current: Activity): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) builder.setAutoEnterEnabled(playing)
        val label = if (playing) "Pause" else "Play"
        val icon = if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        val press = PendingIntent.getBroadcast(
            current,
            0,
            Intent(playPauseAction).setPackage(current.packageName),
            PendingIntent.FLAG_IMMUTABLE,
        )
        builder.setActions(
            listOf(RemoteAction(Icon.createWithResource(current, icon), label, label, press)),
        )
        return builder.build()
    }

    private fun enter(): Boolean {
        val current = activity ?: return false
        if (!hasFeature()) return false
        return try {
            current.enterPictureInPictureMode(params(current))
        } catch (undeclared: IllegalStateException) {
            false
        }
    }

    // Android 8 to 11 have no automatic way.
    override fun onUserLeaveHint() {
        if (playing && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) enter()
    }

    override fun onActivityResumed(resumed: Activity) {
        if (resumed === activity) floated = false
    }

    // Stopped after floating means the small window was closed (or the screen
    // turned off): without this the video would carry on, unseen.
    override fun onActivityStopped(stopped: Activity) {
        if (stopped === activity && floated) channel.invokeMethod("pause", null)
    }

    override fun onActivityCreated(created: Activity, state: Bundle?) {}
    override fun onActivityStarted(started: Activity) {}
    override fun onActivityPaused(paused: Activity) {}
    override fun onActivitySaveInstanceState(saved: Activity, state: Bundle) {}
    override fun onActivityDestroyed(destroyed: Activity) {}
}
