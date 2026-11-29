package page.codeberg.morganmlgman.bambuddy_mobile

import android.app.Activity
import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine

// No-op twin: the watch has no model sources. See the same file in `src/mobile`.
fun FlutterEngine.serveMakerWorld(activity: Activity) = Unit

fun FlutterEngine.releaseMakerWorld() = Unit

fun makerWorldCapture(context: Context, intent: Intent, deliver: Boolean, engine: FlutterEngine?) = Unit
