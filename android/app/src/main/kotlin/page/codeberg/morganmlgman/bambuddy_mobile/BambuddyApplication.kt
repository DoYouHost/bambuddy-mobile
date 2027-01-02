package page.codeberg.morganmlgman.bambuddy_mobile

import android.app.Application
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import com.pravera.flutter_foreground_task.FlutterForegroundTaskPlugin

/**
 * Registers [OngoingNotificationHost] before anything else runs.
 *
 * It has to be here rather than in [MainActivity]. The foreground service is `START_STICKY`,
 * so Android restarts it on its own without ever starting an activity — and after such a
 * restart the service's Dart isolate would be calling a method channel nobody serves.
 * `Application.onCreate` is the only callback that runs in both cases.
 *
 * Extends `android.app.Application`, which is also what the `${applicationName}` placeholder
 * this replaces expands to. Not `io.flutter.app.FlutterApplication`: that class is deprecated
 * and its body is empty, kept only so projects on the v1 embedding still build.
 *
 * The watch flavor puts `${applicationName}` back (see its manifest) — it strips the
 * foreground service, so there is no task lifecycle to listen to.
 */
class BambuddyApplication : Application() {
    private lateinit var seen: Configuration

    override fun onCreate() {
        super.onCreate()
        seen = Configuration(resources.configuration)
        FlutterForegroundTaskPlugin.addTaskLifecycleListener(OngoingNotificationHost(this))
    }

    /** The widgets choose their layout by the font size, and below Android 12 the theme too. */
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        val changed = seen.updateFrom(newConfig)
        if (changed and (ActivityInfo.CONFIG_FONT_SCALE or ActivityInfo.CONFIG_UI_MODE) != 0) {
            BambuddyWidget.redrawAll(this)
        }
    }
}
