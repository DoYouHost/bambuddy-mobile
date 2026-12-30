package page.codeberg.morganmlgman.bambuddy_mobile

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import androidx.core.widget.updateAppWidget
import es.antonborri.home_widget.HomeWidgetProvider

/** What both home-screen widgets share: when they are drawn, and what they forget. */
abstract class BambuddyWidget : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) = appWidgetIds.forEach { draw(context, appWidgetManager, it) }

    // Below Android 12 the sizes are read once, when drawing.
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = draw(context, appWidgetManager, appWidgetId)

    override fun onDeleted(context: Context, appWidgetIds: IntArray) =
        WidgetStore(context).forget(appWidgetIds)

    private fun draw(context: Context, manager: AppWidgetManager, widgetId: Int) {
        // Removed since the id was handed out; the size lookup throws on one.
        if (manager.getAppWidgetInfo(widgetId) == null) return
        val store = WidgetStore(context)
        val painter = WidgetPainter(context, store.palette(), store.config(widgetId))
        val fleet = store.fleet()
        if (fleet == null) {
            manager.updateAppWidget(
                widgetId,
                painter.message(
                    context.getString(R.string.widget_name),
                    context.getString(R.string.widget_open_app),
                ),
            )
        } else {
            draw(context, manager, widgetId, painter, fleet)
        }
    }

    internal abstract fun draw(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
        painter: WidgetPainter,
        fleet: WidgetFleet,
    )

    companion object {
        /** For a change only this process hears of, such as the phone's font size. */
        fun redrawAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            for (widget in listOf(BambuddyWidgetProvider(), BambuddyMultiWidgetProvider())) {
                manager.getAppWidgetIds(ComponentName(context, widget.javaClass))
                    .forEach { widget.draw(context, manager, it) }
            }
        }
    }
}

/**
 * The home-screen widget of one printer: the one printing, or the one picked in its settings.
 * The launcher knows placed widgets by this class name, so it cannot be renamed.
 */
class BambuddyWidgetProvider : BambuddyWidget() {
    override fun draw(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
        painter: WidgetPainter,
        fleet: WidgetFleet,
    ) = manager.updateAppWidget(widgetId, painter.singleSizes) { painter.single(it, fleet) }
}
