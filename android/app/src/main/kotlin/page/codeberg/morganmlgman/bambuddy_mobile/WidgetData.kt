package page.codeberg.morganmlgman.bambuddy_mobile

import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONException
import org.json.JSONObject

/** One printer of the snapshot `widget_snapshot.dart` writes. All texts come localized. */
internal class WidgetPrinter(json: JSONObject) {
    val id = json.optInt("id")
    val name = json.text("name")
    val state = json.text("state")
    val word = json.text("word")
    val error = json.text("error")
    val active = json.optBoolean("active")
    val last = json.text("last")
    val label = json.text("label")
    val progress = json.optInt("progress").coerceIn(0, 100)
    val percent = json.text("percent")
    val file = json.text("file")
    val time = json.text("time")
    val end = json.text("end")
    val layers = json.text("layers")
    val pause = json.text("pause")
    val pauseAt = json.optDouble("pauseAt", 0.0).toFloat()
    val cover = json.text("cover")
}

/** The fleet as the app last saw it. */
internal class WidgetFleet(json: JSONObject, seenAt: Long, now: Long) {
    val server = serverIdFromStored(json.text("server"))
    val title = json.text("title")
    val count = json.text("count")
    val idle = json.text("idle")
    val offline = json.text("offline")
    val noPrinter = json.text("noPrinter")
    val printers = json.optJSONArray("printers")
        ?.let { all -> (0 until all.length()).mapNotNull { all.optJSONObject(it) }.map(::WidgetPrinter) }
        ?: emptyList()
    private val auto = json.optInt("auto")

    /** "Data from 3 h ago", or null while the server has answered within the hour. */
    val stale: String? = ((now - seenAt) / HOUR_MS).takeIf { it >= 1 }
        ?.let { json.text("stale").replace("%d", it.toString()) }

    /** The printer [config] names, or the one printing when it names none that is here. */
    fun shownBy(config: WidgetConfig): WidgetPrinter? =
        printers.find { config.server == server && it.id == config.printer }
            ?: printers.find { it.id == auto }
            ?: printers.firstOrNull()

    private companion object {
        const val HOUR_MS = 60 * 60 * 1000L
    }
}

/** What a placed widget was set to (`widget_config.dart`). */
internal class WidgetConfig(json: JSONObject?) {
    val printer = json?.optInt("printer")
    val server = json?.text("server")?.let(::serverIdFromStored)

    /** Null follows the phone. */
    val night = when (json?.text("theme")) {
        "light" -> false
        "dark" -> true
        else -> null
    }
}

/** The app's colours by role (`widgetPalette` in Dart), light and dark. */
internal class WidgetPalette(private val context: Context, private val json: JSONObject?) {
    /** Until the app has written its own: the brand's, which the resources hold. */
    private val defaults = mutableMapOf<Boolean, Context>()

    fun color(role: WidgetRole, night: Boolean): Int {
        val own = json?.optJSONObject(if (night) "dark" else "light")
        if (own != null && own.has(role.key)) return own.getLong(role.key).toInt()
        val themed = defaults.getOrPut(night) {
            context.createConfigurationContext(
                Configuration(context.resources.configuration).apply {
                    uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
                        if (night) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
                }
            )
        }
        return ContextCompat.getColor(themed, role.fallback)
    }
}

internal enum class WidgetRole(val key: String, val fallback: Int) {
    CARD("card", R.color.widget_card),
    CARD_LIT("cardLit", R.color.widget_card_lit),
    CARD_BORDER("cardBorder", R.color.widget_card_border),
    ROW("row", R.color.widget_row),
    ROW_BORDER("rowBorder", R.color.widget_row_border),
    TEXT("text", R.color.widget_text),
    MUTED("muted", R.color.widget_muted),
    TRACK("track", R.color.widget_track),
    ACCENT("accent", R.color.widget_accent),
    ACCENT_WASH("accentWash", R.color.widget_accent_wash),
    WARNING("warning", R.color.widget_warning),
    WARNING_WASH("warningWash", R.color.widget_warning_wash),
    DANGER("danger", R.color.widget_danger),
    DANGER_WASH("dangerWash", R.color.widget_danger_wash),
    OFFLINE_WASH("offlineWash", R.color.widget_offline_wash),
    PAUSE("pause", R.color.widget_pause),
    PAUSE_INK("pauseInk", R.color.widget_pause_ink),
}

/** Reads what `widget_store.dart` writes; the keys are its keys. */
internal class WidgetStore(private val context: Context) {
    private val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)

    fun fleet(now: Long = System.currentTimeMillis()): WidgetFleet? {
        val seenAt = prefs.getString("fleet_seen_at", null)?.toLongOrNull() ?: return null
        return json("fleet")?.let { WidgetFleet(it, seenAt, now) }
    }

    fun palette() = WidgetPalette(context, json("palette"))

    fun config(widgetId: Int) = WidgetConfig(json(configKey(widgetId)))

    fun forget(widgetIds: IntArray) =
        prefs.edit().apply { widgetIds.forEach { remove(configKey(it)) } }.apply()

    private fun configKey(widgetId: Int) = "widget_config_$widgetId"

    private fun json(key: String): JSONObject? = try {
        prefs.getString(key, null)?.let(::JSONObject)
    } catch (_: JSONException) {
        null
    }
}

/**
 * `serverIdFromStored` in Dart: before servers had ids, a widget was saved with the server's
 * address, and its id is the FNV-1a digest of that.
 */
internal fun serverIdFromStored(stored: String): String {
    if (!stored.contains("://")) return stored
    var hash = 0x811c9dc5.toInt()
    for (unit in stored) hash = (hash xor unit.code) * 0x01000193
    return Integer.toHexString(hash)
}

/** `optString` answers "null" for a JSON null. */
private fun JSONObject.text(key: String) = if (isNull(key)) "" else optString(key)
