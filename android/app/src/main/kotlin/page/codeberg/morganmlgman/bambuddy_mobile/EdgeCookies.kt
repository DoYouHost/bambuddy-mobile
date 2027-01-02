package page.codeberg.morganmlgman.bambuddy_mobile

import android.os.Handler
import android.os.Looper
import android.util.Log
import android.webkit.CookieManager

/**
 * What the `edge_cookie` channel does with the sign-in WebView's cookie store (#72), apart from
 * the channel so an instrumented test can drive it against a real WebView.
 */
object EdgeCookies {
    /**
     * The `Cookie` header the WebView would send to [url], HttpOnly cookies included: a login
     * gateway's session is one, and no script in the page can see it.
     * Null when the store holds none.
     */
    fun header(url: String): String? = CookieManager.getInstance().getCookie(url)

    /**
     * The store writes to disk in batches: a process killed right after a sign-in would come
     * back without it (measured, session cookies included). It blocks on disk, so it runs off
     * the main thread, and [done] is posted back to it (a channel result is answered there).
     */
    fun flush(done: () -> Unit) {
        val main = Handler(Looper.getMainLooper())
        Thread {
            try {
                CookieManager.getInstance().flush()
            } catch (e: Exception) {
                // Uncaught on a thread of its own it would end the app, and the caller would wait
                // for ever: a WebView being updated or switched off throws here.
                Log.w("EdgeCookies", "cookies not flushed", e)
            }
            main.post(done)
        }.start()
    }

    /** Flushed before [done] runs, or a process killed now would bring the cookies back. */
    fun clear(done: () -> Unit) = CookieManager.getInstance().removeAllCookies { flush(done) }
}
