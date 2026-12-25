package eg.noorquran.app

import android.content.Context
import android.content.SharedPreferences
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * مكان واحد لحالة المسبحة، بيقرأ ويكتب فيه التطبيق وأداة الشاشة الرئيسية،
 * فالعدّاد بيبقى واحد مهما كان مين اللي زوّده.
 */
object TasbihStore {
    private const val FILE = "noor_tasbih"
    private const val KEY_COUNT = "count"
    private const val KEY_GOAL = "goal"
    private const val KEY_PHRASE = "phrase"
    private const val KEY_DAY = "day"
    private const val KEY_LIFETIME = "lifetime"
    private const val KEY_PENDING_OPEN = "pending_open"

    const val DEFAULT_PHRASE = "سُبْحَانَ اللَّهِ"
    const val DEFAULT_GOAL = 33

    data class State(
        val count: Int,
        val goal: Int,
        val phrase: String,
        val lifetime: Int
    )

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun today(): String = SimpleDateFormat("yyyy-M-d", Locale.US).format(Date())

    /** عدّاد اليوم بيرجع صفر لو اليوم اتغيّر، من غير ما نمسح الإجمالي الكلي. */
    fun read(context: Context): State {
        val p = prefs(context)
        val storedDay = p.getString(KEY_DAY, "") ?: ""
        val rawCount = p.getInt(KEY_COUNT, 0)
        val count = if (storedDay == today()) rawCount else 0
        val storedGoal = p.getInt(KEY_GOAL, DEFAULT_GOAL)
        val goal = if (storedGoal > 0) storedGoal else DEFAULT_GOAL
        val storedPhrase = p.getString(KEY_PHRASE, "") ?: ""
        val phrase = if (storedPhrase.isEmpty()) DEFAULT_PHRASE else storedPhrase
        return State(count, goal, phrase, p.getInt(KEY_LIFETIME, 0))
    }

    fun write(context: Context, count: Int, goal: Int, phrase: String, lifetime: Int) {
        prefs(context).edit()
            .putInt(KEY_COUNT, if (count < 0) 0 else count)
            .putInt(KEY_GOAL, if (goal > 0) goal else DEFAULT_GOAL)
            .putString(KEY_PHRASE, phrase)
            .putInt(KEY_LIFETIME, if (lifetime < 0) 0 else lifetime)
            .putString(KEY_DAY, today())
            .apply()
    }

    /** زيادة واحدة من الأداة نفسها، من غير ما التطبيق يكون شغال. */
    fun increment(context: Context) {
        val state = read(context)
        prefs(context).edit()
            .putInt(KEY_COUNT, state.count + 1)
            .putInt(KEY_LIFETIME, state.lifetime + 1)
            .putString(KEY_DAY, today())
            .apply()
    }

    fun markPendingOpen(context: Context) {
        prefs(context).edit().putBoolean(KEY_PENDING_OPEN, true).apply()
    }

    fun consumePendingOpen(context: Context): Boolean {
        val p = prefs(context)
        val pending = p.getBoolean(KEY_PENDING_OPEN, false)
        if (pending) p.edit().putBoolean(KEY_PENDING_OPEN, false).apply()
        return pending
    }
}
