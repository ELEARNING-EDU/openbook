package com.elearning.openbook.reader

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import android.view.View

/** Zoom/pan is isolated from curl. Returning to 1x closes this overlay. */
class FixedPageView(context: Context) : View(context) {
    var image: Bitmap? = null
    var onClose: () -> Unit = {}
    var onScaleChanged: (Float) -> Unit = {}
    var onPageTap: () -> Unit = {}
    var scale = 1f
        set(value) { field = value.coerceIn(1f, 4f); invalidate() }
    private var dx = 0f
    private var dy = 0f
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG)
    private val pinch = ScaleGestureDetector(context, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
        override fun onScale(detector: ScaleGestureDetector): Boolean {
            scale = (scale * detector.scaleFactor).coerceIn(1f, 4f)
            onScaleChanged(scale)
            invalidate(); return true
        }
        override fun onScaleEnd(detector: ScaleGestureDetector) { if (scale <= 1.01f) onClose() }
    })
    private val gestures = GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
        override fun onDown(e: MotionEvent) = true
        override fun onDoubleTap(e: MotionEvent): Boolean { onClose(); return true }
        override fun onSingleTapConfirmed(e: MotionEvent): Boolean { onPageTap(); return true }
        override fun onScroll(first: MotionEvent?, current: MotionEvent, distanceX: Float, distanceY: Float): Boolean {
            dx -= distanceX; dy -= distanceY; invalidate(); return true
        }
    })
    override fun onTouchEvent(event: MotionEvent): Boolean {
        pinch.onTouchEvent(event)
        if (!pinch.isInProgress) gestures.onTouchEvent(event)
        if (event.actionMasked == MotionEvent.ACTION_UP) performClick()
        return true
    }
    override fun performClick(): Boolean { super.performClick(); return true }
    override fun onDraw(canvas: Canvas) {
        canvas.drawColor(android.graphics.Color.WHITE)
        val bitmap = image ?: return
        val fit = minOf(width.toFloat() / bitmap.width, height.toFloat() / bitmap.height)
        val w = bitmap.width * fit * scale; val h = bitmap.height * fit * scale
        dx = dx.coerceIn(-maxOf(0f, (w - width) / 2), maxOf(0f, (w - width) / 2))
        dy = dy.coerceIn(-maxOf(0f, (h - height) / 2), maxOf(0f, (h - height) / 2))
        canvas.drawBitmap(bitmap, null, android.graphics.RectF((width-w)/2+dx,(height-h)/2+dy,(width+w)/2+dx,(height+h)/2+dy),paint)
    }
}
