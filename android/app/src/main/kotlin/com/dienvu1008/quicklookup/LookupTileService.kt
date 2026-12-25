package com.dienvu1008.quicklookup

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.TileService

/**
 * Quick Settings tile: opens the app to look up the clipboard, for apps
 * without a "Quick Lookup" entry in their selection menu (Adobe Reader,
 * spike S6). The clipboard is read by [MainActivity] once it has the focus,
 * as Android 10 and later require.
 */
class LookupTileService : TileService() {
    override fun onClick() {
        super.onClick()
        // Through IntakeActivity, which finds the app's own task.
        val i = Intent(this, IntakeActivity::class.java)
            .setAction(IntakeActivity.ACTION_TILE)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= 34) {
            val pi = PendingIntent.getActivity(
                this, 0, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(i)
        }
    }
}
