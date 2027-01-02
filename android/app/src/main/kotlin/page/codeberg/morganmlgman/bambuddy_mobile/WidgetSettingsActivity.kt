package page.codeberg.morganmlgman.bambuddy_mobile

import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

/**
 * The settings of one home-screen widget, which the launcher opens when it is placed and when it
 * is held. Drawn by Flutter from `widgetSettingsMain` in an engine of its own, which starts
 * nothing of the app but that screen.
 */
class WidgetSettingsActivity : FlutterActivity() {

    private val widgetId
        get() = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        )

    override fun getDartEntrypointFunctionName() = "widgetSettingsMain"

    /** `WidgetTarget.parse` in Dart reads it. */
    override fun getInitialRoute(): String {
        val provider = AppWidgetManager.getInstance(this).getAppWidgetInfo(widgetId)?.provider
        val single = provider?.className == BambuddyWidgetProvider::class.java.name
        return "/$widgetId/${if (single) "single" else "fleet"}"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Leaving without saving places no widget.
        setResult(RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        super.onCreate(savedInstanceState)
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) finish()
    }
}
