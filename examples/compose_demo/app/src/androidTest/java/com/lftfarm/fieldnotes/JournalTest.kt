package com.lftfarm.fieldnotes

import android.content.Intent
import android.graphics.Rect
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class JournalTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val automation get() = instrumentation.uiAutomation

    @Before
    fun launchJournal() {
        val context = instrumentation.targetContext
        context.startActivity(
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
        )
        awaitBounds("open-lake")
    }

    @Test
    fun overlappingPhotoTouchesOpenOneDestination() {
        val first = Contact(0, awaitBounds("open-lake"))
        val second = Contact(1, awaitBounds("open-hills"))
        val start = SystemClock.uptimeMillis()
        touch(start, MotionEvent.ACTION_DOWN, first)
        touch(start, MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), first, second)
        touch(start, MotionEvent.ACTION_POINTER_UP, first, second)
        touch(start, MotionEvent.ACTION_UP, second)

        awaitBounds("detail-lake")
        pressSystemBack()
        awaitBounds("open-lake")

        tap(awaitBounds("open-hills"))
        awaitBounds("detail-hills")
    }

    @Test
    fun systemBackReturnsToJournalFromDetail() {
        tap(awaitBounds("open-hills"))
        awaitBounds("detail-hills")

        pressSystemBack()

        awaitBounds("open-hills")
    }

    @Test
    fun predictiveBackCanCancelAndThenCommit() {
        assumeTrue("Needs Android 15+ in gesture navigation mode", Build.VERSION.SDK_INT >= 35 &&
            Settings.Secure.getInt(instrumentation.targetContext.contentResolver, "navigation_mode", 0) == 2,
        )
        tap(awaitBounds("open-hills"))
        val detail = awaitBounds("detail-hills")

        edgeGesture(detail, commit = false)
        awaitBounds("detail-hills")
        assertTrue("Cancelled gesture kept the detail visible",
            automation.rootInActiveWindow?.findAccessibilityNodeInfosByViewId("open-hills")
                .orEmpty().none { it.isVisibleToUser },
        )

        edgeGesture(detail, commit = true)
        awaitBounds("open-hills")
    }

    private fun pressSystemBack() {
        for (action in listOf(KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP)) {
            assertTrue(automation.injectInputEvent(KeyEvent(action, KeyEvent.KEYCODE_BACK), true))
        }
    }

    private fun tap(bounds: Rect) {
        val start = SystemClock.uptimeMillis()
        val finger = Contact(0, bounds)
        touch(start, MotionEvent.ACTION_DOWN, finger)
        touch(start, MotionEvent.ACTION_UP, finger)
    }

    private fun edgeGesture(bounds: Rect, commit: Boolean) {
        val start = SystemClock.uptimeMillis()
        val edge = Contact(0, 1f, bounds.exactCenterY())
        val distance = bounds.width() * if (commit) 0.58f else 0.22f
        touch(start, MotionEvent.ACTION_DOWN, edge)
        for (step in 1..14) {
            SystemClock.sleep(16)
            touch(start, MotionEvent.ACTION_MOVE, edge.copy(x = edge.x + distance * step / 14))
        }
        if (!commit) {
            for (step in 13 downTo 0) {
                SystemClock.sleep(16)
                touch(start, MotionEvent.ACTION_MOVE, edge.copy(x = edge.x + distance * step / 14))
            }
        }
        val end = if (commit) edge.copy(x = edge.x + distance) else edge
        touch(start, MotionEvent.ACTION_UP, end)
        automation.waitForIdle(400, 3000)
    }

    private fun touch(start: Long, action: Int, vararg contacts: Contact) {
        val pointers = contacts.map {
            MotionEvent.PointerProperties().apply {
                id = it.id
                toolType = MotionEvent.TOOL_TYPE_FINGER
            }
        }.toTypedArray()
        val coordinates = contacts.map {
            MotionEvent.PointerCoords().apply {
                x = it.x
                y = it.y
                pressure = 1f
                size = 1f
            }
        }.toTypedArray()
        val event = MotionEvent.obtain(
            start, SystemClock.uptimeMillis(), action, contacts.size, pointers, coordinates,
            0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0,
        )
        try {
            assertTrue("Android accepted input event $action", automation.injectInputEvent(event, true))
        } finally {
            event.recycle()
        }
    }

    private fun awaitBounds(tag: String): Rect {
        val deadline = SystemClock.uptimeMillis() + 5_000
        do {
            val element = automation.rootInActiveWindow?.findAccessibilityNodeInfosByViewId(tag)
                .orEmpty().firstOrNull { it.isVisibleToUser }
            if (element != null) return Rect().also { element.getBoundsInScreen(it) }
            SystemClock.sleep(50)
        } while (SystemClock.uptimeMillis() < deadline)
        error("Expected visible element: $tag")
    }

    private data class Contact(val id: Int, val x: Float, val y: Float) {
        constructor(id: Int, bounds: Rect) : this(id, bounds.exactCenterX(), bounds.exactCenterY())
    }
}
