package media.cadmore.cadmore_player_test

import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Picture in picture. Android's web view has none, so the whole app floats in a
// small window and the Dart side shows only the Player meanwhile.
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var playing = false
    private var floated = false

    // The floating window's play/pause button reaches the app as a broadcast.
    private val playPauseAction = "media.cadmore.pip.PLAY_PAUSE"
    private val playPause = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            channel?.invokeMethod(if (playing) "pause" else "play", null)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val filter = IntentFilter(playPauseAction)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(playPause, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(playPause, filter)
        }
    }

    override fun onDestroy() {
        unregisterReceiver(playPause)
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "media.cadmore/pip").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(supported())
                    "setPlaying" -> {
                        playing = call.arguments as Boolean
                        // Android 12 and later float by themselves when the user
                        // leaves, if told beforehand that they should.
                        if (supported()) setPictureInPictureParams(params())
                        result.success(null)
                    }
                    "enter" -> result.success(enter())
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun supported() =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun params(): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) builder.setAutoEnterEnabled(playing)
        builder.setActions(listOf(playPauseButton()))
        return builder.build()
    }

    private fun playPauseButton(): RemoteAction {
        val label = if (playing) "Pause" else "Play"
        val icon = if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        val press = PendingIntent.getBroadcast(
            this,
            0,
            Intent(playPauseAction).setPackage(packageName),
            PendingIntent.FLAG_IMMUTABLE,
        )
        return RemoteAction(Icon.createWithResource(this, icon), label, label, press)
    }

    private fun enter() = supported() && enterPictureInPictureMode(params())

    // Android 8 to 11 have no automatic way.
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (playing && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) enter()
    }

    override fun onPictureInPictureModeChanged(inPip: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(inPip, newConfig)
        if (inPip) floated = true
        channel?.invokeMethod("floating", inPip)
    }

    override fun onResume() {
        super.onResume()
        floated = false
    }

    // Stopped after floating means the small window was closed (or the screen
    // turned off): without this the video would carry on, unseen.
    override fun onStop() {
        super.onStop()
        if (floated) channel?.invokeMethod("pause", null)
    }
}
