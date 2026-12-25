package eg.noorquran.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** أداة المسبحة على الشاشة الرئيسية: بتعرض العدّاد، وزر +1 بيزوّده من غير ما
 *  التطبيق يفتح، والضغط على الأداة نفسها بيفتح شاشة المسبحة. */
class TasbihWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_INCREMENT) {
            TasbihStore.increment(context)
            refresh(context)
            return
        }
        super.onReceive(context, intent)
    }

    companion object {
        const val ACTION_INCREMENT = "eg.noorquran.app.TASBIH_INCREMENT"

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TasbihWidgetProvider::class.java)
            )
            for (id in ids) {
                manager.updateAppWidget(id, buildViews(context))
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val state = TasbihStore.read(context)
            val views = RemoteViews(context.packageName, R.layout.tasbih_widget)
            views.setTextViewText(R.id.tasbih_phrase, state.phrase)
            views.setTextViewText(R.id.tasbih_count, state.count.toString())
            views.setTextViewText(R.id.tasbih_goal, "الهدف " + state.goal)

            val increment = Intent(context, TasbihWidgetProvider::class.java)
                .setAction(ACTION_INCREMENT)
            val incrementPending = PendingIntent.getBroadcast(
                context,
                1,
                increment,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.tasbih_add, incrementPending)

            val open = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("screen", "tasbih")
            }
            val openPending = PendingIntent.getActivity(
                context,
                2,
                open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.tasbih_root, openPending)
            return views
        }
    }
}
