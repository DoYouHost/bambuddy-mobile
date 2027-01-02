package page.codeberg.morganmlgman.bambuddy_mobile

import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Shader
import android.net.Uri
import android.os.Build
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import androidx.core.util.SizeFCompat
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import page.codeberg.morganmlgman.bambuddy_mobile.WidgetRole.*
import kotlin.math.max
import kotlin.math.roundToInt

/** Draws one placed widget: the shared pieces of `res/layout/widget_*.xml` and their colours. */
internal class WidgetPainter(
    private val context: Context,
    private val palette: WidgetPalette,
    private val config: WidgetConfig,
) {
    private val fontScale = context.resources.configuration.fontScale

    /** Text so large that only the essentials fit: the name, the progress and what comes next. */
    private val big = fontScale > 1.5f

    private val phoneIsDark = context.resources.configuration.uiMode and
        Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES

    // --- One printer -----------------------------------------------------------------------

    /**
     * The sizes the single widget has a drawing for. The launcher takes the closest one that
     * fits, so each height is what its layout needs at this font size.
     */
    val singleSizes = listOfNotNull(
        SizeFCompat(40f, 40f),
        SizeFCompat(WIDE, 40f),
        SizeFCompat(40f, barHeight),
        SizeFCompat(WIDE, barHeight),
        SizeFCompat(110f, 50 + 58 * fontScale),
        SizeFCompat(110f, tileHeight).takeIf { !big },
        SizeFCompat(WIDE, 48 + 38 * fontScale + max(48f, 20 * fontScale)),
        SizeFCompat(WIDE, cardHeight).takeIf { !big },
        SizeFCompat(WIDE, tallHeight).takeIf { !big },
        SizeFCompat(WIDE, tallHeight + 18 * fontScale).takeIf { !big },
        SizeFCompat(ROOMY, tallHeight + 18 * fontScale).takeIf { !big },
        SizeFCompat(ROOMY, tallHeight + 18 * fontScale + 40).takeIf { !big },
    ).distinct()

    /** The name over the progress bar, and two lines beside them. */
    private val barHeight get() = max(40f, if (big) 16 + 19 * fontScale else 34 * fontScale)
    private val tileHeight get() = 56 + max(40f, 39 * fontScale) + 40 * fontScale
    private val cardHeight get() = 48 + max(48f, 35 * fontScale) + 50 * fontScale

    /** What a tall card holds above its cover: paddings, the header and a gap. */
    private val tallTop get() = 36 + max(48f, 35 * fontScale)

    /** The same with what stands under the cover, but for the file: two gaps and the bar. */
    private val tallFrame get() = tallTop + 26

    /** The card stacked, with one line for the file. */
    private val tallHeight get() = tallFrame + max(84f, 77 * fontScale) + 18 * fontScale

    fun single(size: SizeFCompat, fleet: WidgetFleet): RemoteViews {
        val printer = fleet.shownBy(config) ?: return message(fleet.title, fleet.noPrinter)
        val views = when {
            size.height <= barHeight -> layout(R.layout.widget_bar).apply {
                line(
                    printer,
                    fleet.stale,
                    narrow = size.width < WIDE,
                    tight = size.height < barHeight,
                )
            }
            size.width >= WIDE -> card(printer, fleet.stale, size)
            else -> tile(printer, fleet.stale, full = !big && size.height >= tileHeight)
        }
        return views.apply {
            ground()
            setContentDescription(R.id.widget_root, label(printer, fleet.stale))
            setOnClickPendingIntent(R.id.widget_root, open(printerUri(printer)))
        }
    }

    private fun card(printer: WidgetPrinter, stale: String?, size: SizeFCompat): RemoteViews {
        val full = !big && size.height >= cardHeight
        val tall = !big && size.height >= tallHeight
        val fileLines = if (size.height >= tallHeight + 18 * fontScale) 2 else 1
        return layout(if (tall) R.layout.widget_card_tall else R.layout.widget_card).apply {
            val look = Look.of(printer, stale)
            val job = printer.active && stale == null
            glyph(look)
            text(R.id.widget_name, printer.name, TEXT)
            text(
                R.id.widget_sub,
                if (full) stale ?: printer.word else "",
                if (stale != null || printer.state == "idle") MUTED else look.ink,
            )
            tint(R.id.widget_scan_ground, ROW)
            tint(R.id.widget_scan_border, ROW_BORDER)
            tint(R.id.widget_scan_icon, ACCENT)
            setOnClickPendingIntent(R.id.widget_scan, open(SCAN_URI))

            // Beside the cover: the paddings, and a column for the job or the file's name.
            val coverSide = when {
                !tall -> COVER_DP
                job -> minOf(
                    size.height - tallFrame - fileLines * 18 * fontScale,
                    size.width - 40 - 66 * fontScale,
                )
                else -> max(COVER_DP, size.width - 40 - 90 * fontScale)
            }
            val cover = if (full && stale == null) cover(printer.cover, coverSide) else null
            show(R.id.widget_cover, cover != null)
            if (cover != null) setImageViewBitmap(R.id.widget_cover, cover)

            show(R.id.widget_job, job)
            show(R.id.widget_text, !job)
            if (tall) show(R.id.widget_job_foot, job)
            if (job) {
                val fault = printer.error.isNotEmpty()
                text(
                    R.id.widget_file,
                    if (!full) "" else printer.error.ifEmpty { printer.file },
                    if (fault) DANGER else TEXT,
                )
                if (tall) setInt(R.id.widget_file, "setMaxLines", fileLines)
                progress(printer, look)
                text(R.id.widget_percent, printer.percent, TEXT)
                // Without the line above, the fault takes this one.
                if (fault && !full) {
                    text(R.id.widget_time, printer.error, DANGER)
                } else {
                    text(R.id.widget_time, if (big) printer.end else printer.time, MUTED)
                }
                pauseNote(printer)
                text(R.id.widget_layers, if (big || printer.pause.isNotEmpty()) "" else printer.layers, MUTED)
            } else {
                val words = when {
                    stale != null -> if (full) printer.last else stale
                    printer.error.isNotEmpty() -> printer.error
                    !full -> printer.word
                    printer.state == "finished" -> printer.file
                    else -> quip()
                }
                text(R.id.widget_text, words, TEXT)
                if (tall) {
                    // Alone on the card, the words are what there is to see.
                    val textSize = if (cover == null) 18f else 13f
                    setTextViewTextSize(R.id.widget_text, TypedValue.COMPLEX_UNIT_SP, textSize)
                    val fits = (size.height - tallTop) / (textSize * LINE * fontScale)
                    setInt(R.id.widget_text, "setMaxLines", fits.toInt())
                } else {
                    setInt(R.id.widget_text, "setMaxLines", if (full) 3 else 2)
                }
            }
        }
    }

    private fun tile(printer: WidgetPrinter, stale: String?, full: Boolean) =
        layout(R.layout.widget_tile).apply {
            val look = Look.of(printer, stale)
            val job = printer.active && stale == null
            show(R.id.widget_glyph_box, full || !job)
            glyph(look)
            show(R.id.widget_job, job)
            show(R.id.widget_state, !job)
            // The name stands beside the glyph over a bar, and at the bottom without one.
            text(R.id.widget_name, if (job) printer.name else "", TEXT)
            setInt(R.id.widget_name, "setMaxLines", if (full) 2 else 1)
            if (job) {
                text(R.id.widget_percent, printer.percent, TEXT)
                progress(printer, look)
                text(R.id.widget_time, printer.end, MUTED)
                pauseNote(printer, shown = !big)
            } else {
                text(R.id.widget_state_name, printer.name, TEXT)
                setInt(R.id.widget_state_name, "setMaxLines", if (full) 2 else 1)
                text(R.id.widget_sub, stale ?: printer.word, if (look == Look.ERROR) DANGER else MUTED)
                setInt(R.id.widget_sub, "setMaxLines", if (stale == null) 1 else 2)
            }
        }

    /** One printer in one line: the bar widget and a row of the fleet. */
    private fun RemoteViews.line(
        printer: WidgetPrinter,
        stale: String?,
        narrow: Boolean = false,
        tight: Boolean = false,
    ) {
        val look = Look.of(printer, stale)
        val job = printer.active && stale == null
        val short = big || narrow
        // The bar has the state's colour too, so a narrow one leaves its room to the name.
        show(R.id.widget_glyph_box, !(narrow && job))
        glyph(look)
        text(R.id.widget_name, printer.name, TEXT)
        pauseNote(printer, shown = job && !short)
        show(R.id.widget_bar, job && !tight)
        show(R.id.widget_numbers, job)
        if (job) {
            progress(printer, look)
            text(R.id.widget_percent, printer.percent, TEXT)
            text(R.id.widget_time, if (short || tight) "" else printer.end, MUTED)
        }
        text(
            R.id.widget_sub,
            if (job || big || tight) "" else stale ?: printer.error.ifEmpty { printer.word },
            if (look == Look.ERROR) DANGER else MUTED,
        )
    }

    // --- The fleet -------------------------------------------------------------------------

    /**
     * Every height in both widths: a tall narrow drawing with no wide twin is the closer one
     * to a tall wide widget, which would lose its list.
     */
    val fleetSizes = listOf(40f, WIDE).flatMap { width ->
        listOf(40f, countHeight, summaryHeight).map { SizeFCompat(width, it) }
    }

    /** The title and two lines of what prints. */
    private val countHeight get() = 28 + 54 * fontScale

    /** The same, with the idle and offline counts. */
    private val summaryHeight get() = 36 + 81 * fontScale

    fun hasRows(size: SizeFCompat) = size.width >= WIDE

    fun fleet(size: SizeFCompat, fleet: WidgetFleet): RemoteViews {
        if (fleet.printers.isEmpty()) return message(fleet.title, fleet.noPrinter)
        val rows = hasRows(size)
        return layout(if (rows) R.layout.widget_fleet else R.layout.widget_summary).apply {
            ground()
            text(R.id.widget_title, fleet.title, TEXT)
            text(R.id.widget_count, fleet.stale ?: fleet.count, if (rows) MUTED else TEXT)
            if (!rows) {
                val counts = size.height >= summaryHeight && fleet.stale == null
                setInt(R.id.widget_count, "setMaxLines", if (size.height >= countHeight) 2 else 1)
                text(R.id.widget_idle, if (counts) fleet.idle else "", MUTED)
                text(R.id.widget_offline, if (counts) fleet.offline else "", MUTED)
            }
            setOnClickPendingIntent(R.id.widget_root, open(PRINTERS_URI))
        }
    }

    fun row(printer: WidgetPrinter, fleet: WidgetFleet) = layout(R.layout.widget_fleet_row).apply {
        tint(R.id.widget_row_ground, ROW)
        tint(R.id.widget_row_border, ROW_BORDER)
        // The header says how old all of it is; the row keeps its last word.
        line(printer, fleet.stale?.let { printer.word })
        setContentDescription(R.id.widget_row, label(printer, fleet.stale))
        setOnClickFillInIntent(R.id.widget_row, Intent().setData(printerUri(printer)))
    }

    /** A widget that has no printer to show. */
    fun message(title: String, body: String) = layout(R.layout.widget_message).apply {
        ground()
        text(R.id.widget_title, title, TEXT)
        text(R.id.widget_text, body, MUTED)
        setOnClickPendingIntent(R.id.widget_root, open(PRINTERS_URI))
    }

    // --- Pieces ----------------------------------------------------------------------------

    private enum class Look(val icon: Int, val ink: WidgetRole, val wash: WidgetRole) {
        PRINTER(R.drawable.widget_ic_printer, ACCENT, ACCENT_WASH),
        PAUSED(R.drawable.widget_ic_pause, WARNING, WARNING_WASH),
        ERROR(R.drawable.widget_ic_error, DANGER, DANGER_WASH),
        OFFLINE(R.drawable.widget_ic_printer_off, MUTED, OFFLINE_WASH);

        companion object {
            fun of(printer: WidgetPrinter, stale: String?) = when {
                stale != null || printer.state == "offline" -> OFFLINE
                printer.state == "paused" -> PAUSED
                printer.state == "error" -> ERROR
                else -> PRINTER
            }
        }
    }

    private fun layout(id: Int) = RemoteViews(context.packageName, id)

    private fun label(printer: WidgetPrinter, stale: String?) =
        if (stale == null) printer.label else "${printer.name}, $stale. ${printer.last}"

    private fun RemoteViews.ground() {
        tint(R.id.widget_card, CARD)
        tint(R.id.widget_card_lit, CARD_LIT)
        tint(R.id.widget_card_border, CARD_BORDER)
    }

    private fun RemoteViews.glyph(look: Look) {
        tint(R.id.widget_glyph_wash, look.wash)
        setImageViewResource(R.id.widget_glyph, look.icon)
        tint(R.id.widget_glyph, look.ink)
    }

    private fun RemoteViews.progress(printer: WidgetPrinter, look: Look) {
        tint(R.id.widget_track, TRACK)
        // The layout holds a sample for the launcher's list of widgets.
        setImageViewResource(R.id.widget_fill, R.drawable.widget_fill)
        setInt(R.id.widget_fill, "setImageLevel", printer.progress * 100)
        tint(R.id.widget_fill, look.ink)
        val marked = printer.pauseAt > 0f && printer.pauseAt < 1f
        show(R.id.widget_tick_row, marked)
        if (marked) {
            setFloat(R.id.widget_tick_row, "setWeightSum", 1 / printer.pauseAt)
            tint(R.id.widget_tick, PAUSE)
        }
    }

    private fun RemoteViews.pauseNote(printer: WidgetPrinter, shown: Boolean = true) {
        show(R.id.widget_pause_note, shown && printer.pause.isNotEmpty())
        text(R.id.widget_pause, printer.pause, PAUSE_INK)
        tint(R.id.widget_pause_icon, PAUSE_INK)
    }

    private fun RemoteViews.show(view: Int, shown: Boolean) =
        setViewVisibility(view, if (shown) View.VISIBLE else View.GONE)

    private fun RemoteViews.text(view: Int, text: String, role: WidgetRole) {
        show(view, text.isNotEmpty())
        setTextViewText(view, text)
        paint(view, "setTextColor", role)
    }

    private fun RemoteViews.tint(view: Int, role: WidgetRole) = paint(view, "setColorFilter", role)

    private fun RemoteViews.paint(view: Int, method: String, role: WidgetRole) {
        val night = config.night
        if (night == null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Both, so the launcher switches by itself when the phone does.
            setColorInt(view, method, palette.color(role, false), palette.color(role, true))
        } else {
            setInt(view, method, palette.color(role, night ?: phoneIsDark))
        }
    }

    private fun open(uri: Uri) =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)

    private fun printerUri(printer: WidgetPrinter) =
        Uri.parse("bambuddy://widget?printer=${printer.id}")

    /** Stable across redraws, another one every quarter of an hour. */
    private fun quip(): String {
        val quips = context.resources.getStringArray(R.array.widget_idle_quips)
        return quips[(System.currentTimeMillis() / QUIP_MS % quips.size).toInt()]
    }

    /**
     * The print's cover with round corners: below Android 12 a widget cannot clip a view.
     * Its middle only, as the server's render leaves a wide margin around the model.
     */
    private fun cover(path: String, sideDp: Float): Bitmap? {
        if (path.isEmpty()) return null
        val side = (sideDp * context.resources.displayMetrics.density).roundToInt()
        return covers.getOrPut(path to side) { drawCover(path, side) }
    }

    /** Several sizes of one widget share a cover, and `RemoteViews` sends a shared bitmap once. */
    private val covers = mutableMapOf<Pair<String, Int>, Bitmap?>()

    private fun drawCover(path: String, side: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        var sample = 1
        while (minOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= side * COVER_ZOOM) sample *= 2
        val source = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
            ?: return null
        val scale = side * COVER_ZOOM / minOf(source.width, source.height)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        val rounded = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        val radius = COVER_RADIUS_DP * context.resources.displayMetrics.density
        val canvas = Canvas(rounded)
        paint.color = COVER_GROUND
        canvas.drawRoundRect(0f, 0f, side.toFloat(), side.toFloat(), radius, radius, paint)
        paint.shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
            setLocalMatrix(Matrix().apply {
                setScale(scale, scale)
                postTranslate((side - source.width * scale) / 2, (side - source.height * scale) / 2)
            })
        }
        canvas.drawRoundRect(0f, 0f, side.toFloat(), side.toFloat(), radius, radius, paint)
        return rounded
    }

    private companion object {
        /** From here a widget is three cells wide or more. */
        const val WIDE = 190f

        /** From here a tall card has room for a larger cover. */
        const val ROOMY = 250f

        const val QUIP_MS = 15 * 60 * 1000L

        /** Manrope's line, in text sizes. */
        const val LINE = 1.37f

        const val COVER_DP = 72f
        const val COVER_RADIUS_DP = 12f
        const val COVER_ZOOM = 1.2f

        /** Light in both themes: covers are drawn for a light page. */
        const val COVER_GROUND = 0xFFDDE3DE.toInt()

        val SCAN_URI: Uri = Uri.parse("bambuddy://widget?action=scan")
        val PRINTERS_URI: Uri = Uri.parse("bambuddy://widget")
    }
}
