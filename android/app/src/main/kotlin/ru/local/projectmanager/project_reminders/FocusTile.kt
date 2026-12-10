package ru.local.projectmanager.project_reminders

import android.content.Intent
import android.service.quicksettings.TileService

class FocusTile : TileService() {
    override fun onClick() {
        super.onClick()
        startActivityAndCollapse(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}