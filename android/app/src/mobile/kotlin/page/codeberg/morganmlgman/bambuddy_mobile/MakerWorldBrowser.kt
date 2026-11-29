package page.codeberg.morganmlgman.bambuddy_mobile

import android.app.Activity
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews
import androidx.browser.customtabs.CustomTabColorSchemeParams
import androidx.browser.customtabs.CustomTabsClient
import androidx.browser.customtabs.CustomTabsIntent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

/**
 * MakerWorld in a Custom Tab with an import button under the page. The browser hands the
 * tab's current address back on a tap, through a [PendingIntent] that brings this app
 * forward and so closes the tab. The Dart half is
 * `lib/features/makerworld/makerworld_browser.dart`.
 */
private object MakerWorldBrowser {
    private const val CHANNEL = "page.codeberg.morganmlgman.bambuddy/makerworld_browser"
    private const val ACTION_PICK = "page.codeberg.morganmlgman.bambuddy_mobile.MAKERWORLD_PICK"
    private const val EXTRA_TOKEN = "makerworld_token"
    private const val PREFS = "makerworld_browser"
    private const val HOME = "https://makerworld.com/"

    /**
     * One per engine, as in [PrintAlarm]: an old activity may be cleaned up after a new
     * one is set up, and must not take the new one's handler with it.
     */
    private val channels = mutableMapOf<FlutterEngine, MethodChannel>()

    /** Kept until Dart asks: the tap may be what restarts the app, before Dart listens. */
    private var picked: String? = null

    fun serve(engine: FlutterEngine, activity: Activity) {
        channels[engine] = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> result.success(
                        open(
                            activity,
                            call.argument<String>("button")!!,
                            call.argument<Number>("accent")!!.toInt(),
                            call.argument<Number>("onAccent")!!.toInt(),
                            call.argument<Number>("bar")!!.toInt(),
                        )
                    )
                    "take" -> {
                        result.success(picked)
                        picked = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun release(engine: FlutterEngine) {
        channels.remove(engine)?.setMethodCallHandler(null)
    }

    /** [engine] is the receiving activity's, null before it has one. */
    fun capture(context: Context, intent: Intent, deliver: Boolean, engine: FlutterEngine?) {
        val shared = intent.action == Intent.ACTION_SEND
        if (!shared && intent.action != ACTION_PICK) return
        // A share is text with a link somewhere in it; Dart finds and checks the link.
        val text = if (shared) intent.getStringExtra(Intent.EXTRA_TEXT) else intent.dataString
        // Before Flutter sees the intent: its deep linking would route to the address.
        intent.data = null
        // The activity is exported, so anyone can send either action. The token is only
        // in what we build: the PendingIntent, whose holder cannot read it, and what
        // [MakerWorldShareActivity] forwards. A share sent straight here is ignored: it
        // would run the app inside the sender's task.
        if (intent.getStringExtra(EXTRA_TOKEN) != token(context)) return
        val replayed = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!deliver || replayed || text == null) return
        picked = text
        channels[engine]?.invokeMethod("picked", null)
    }

    /** The shared [text], and nothing else of the share, on its way to [MainActivity]. */
    fun forward(context: Context, text: String): Intent =
        Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_SEND)
            .putExtra(Intent.EXTRA_TEXT, text)
            .putExtra(EXTRA_TOKEN, token(context))
            .addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )

    /** Stored, not held in memory: the process may die while the tab is open. */
    private fun token(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return prefs.getString(EXTRA_TOKEN, null)
            ?: UUID.randomUUID().toString().also { prefs.edit().putString(EXTRA_TOKEN, it).apply() }
    }

    private fun open(activity: Activity, button: String, accent: Int, onAccent: Int, bar: Int): Boolean {
        val back = Intent(activity, activity.javaClass)
            .setAction(ACTION_PICK)
            .putExtra(EXTRA_TOKEN, token(activity))
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        // Mutable, because the browser fills the address in; explicit, so only we receive it.
        // Below Android 12 a PendingIntent is mutable without saying so.
        val mutable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val pending = PendingIntent.getActivity(activity, 0, back, PendingIntent.FLAG_UPDATE_CURRENT or mutable)

        val views = RemoteViews(activity.packageName, R.layout.makerworld_bar)
        views.setTextViewText(R.id.makerworld_import, button)
        views.setInt(R.id.makerworld_bar, "setBackgroundColor", bar)
        // A RemoteViews cannot tint a background before Android 12: the button then
        // keeps the brand colours of its drawable, text included.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(R.id.makerworld_import, "setBackgroundTintList", ColorStateList.valueOf(accent))
            views.setTextColor(R.id.makerworld_import, onAccent)
        }

        val tab = CustomTabsIntent.Builder()
            .setDefaultColorSchemeParams(CustomTabColorSchemeParams.Builder().setToolbarColor(bar).build())
            .setSecondaryToolbarViews(views, intArrayOf(R.id.makerworld_import), pending)
            .build()
        // A browser by name: an app that claims makerworld.com links would otherwise open
        // instead, without the button. None found leaves the choice to Android.
        CustomTabsClient.getPackageName(activity, null)?.let { tab.intent.setPackage(it) }
        return try {
            tab.launchUrl(activity, Uri.parse(HOME))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}

/**
 * "Share > Bambuddy". Android starts a share target inside the sharing app's task, where
 * [MainActivity] would be a second app with its own engine. So this one shows nothing and
 * hands the text to the app's own task.
 */
class MakerWorldShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
        if (intent.action == Intent.ACTION_SEND && !text.isNullOrEmpty()) {
            startActivity(MakerWorldBrowser.forward(this, text))
        }
        // Before onResume, as Theme.NoDisplay requires.
        finish()
    }
}

fun FlutterEngine.serveMakerWorld(activity: Activity) = MakerWorldBrowser.serve(this, activity)

fun FlutterEngine.releaseMakerWorld() = MakerWorldBrowser.release(this)

fun makerWorldCapture(context: Context, intent: Intent, deliver: Boolean, engine: FlutterEngine?) =
    MakerWorldBrowser.capture(context, intent, deliver, engine)
