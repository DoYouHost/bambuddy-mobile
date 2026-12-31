package page.codeberg.morganmlgman.bambuddy_mobile

import android.app.ActivityOptions
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews
import androidx.core.widget.RemoteViewsCompat
import androidx.core.widget.updateAppWidget
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * The home-screen widget of all printers: a list, where a row opens the printers screen.
 * The launcher knows placed widgets by this class name, so it cannot be renamed.
 */
class BambuddyMultiWidgetProvider : BambuddyWidget() {
    override fun draw(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
        painter: WidgetPainter,
        fleet: WidgetFleet,
    ) = manager.updateAppWidget(widgetId, painter.fleetSizes) { size ->
        painter.fleet(size, fleet).also {
            if (painter.hasRows(size) && fleet.printers.isNotEmpty()) {
                it.fill(context, widgetId, painter, fleet)
            }
        }
    }

    private fun RemoteViews.fill(
        context: Context,
        widgetId: Int,
        painter: WidgetPainter,
        fleet: WidgetFleet,
    ) {
        val rows = RemoteViewsCompat.RemoteCollectionItems.Builder()
            .setHasStableIds(true)
            .setViewTypeCount(1)
        fleet.printers.forEach { rows.addItem(it.id.toLong(), painter.row(it, fleet)) }
        RemoteViewsCompat.setRemoteAdapter(context, this, widgetId, R.id.widget_list, rows.build())
        setPendingIntentTemplate(R.id.widget_list, rowTemplate(context))
    }

    /**
     * What `HomeWidgetLaunchIntent` builds, but mutable: each row fills in its printer. Only
     * the data is open to that, as the activity and the action are named here.
     */
    private fun rowTemplate(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setAction(HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION)
        val mutable =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val options = ActivityOptions.makeBasic()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            options.setPendingIntentCreatorBackgroundActivityStartMode(
                ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
            )
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            options.pendingIntentBackgroundActivityStartMode =
                ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
        }
        return PendingIntent.getActivity(
            context,
            ROW_REQUEST,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or mutable,
            options.toBundle(),
        )
    }

    private companion object {
        /** Apart from the immutable intent of the header, which is otherwise equal. */
        const val ROW_REQUEST = 1
    }
}
