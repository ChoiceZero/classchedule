package com.choicezero.classchedule

import android.app.backup.BackupDataInput
import android.app.backup.BackupDataOutput
import android.app.backup.FullBackupDataOutput
import android.os.Build
import android.os.ParcelFileDescriptor
import java.io.File
import android.app.backup.BackupAgent as AndroidBackupAgent

/** Android's normal backup, unless the user turned the cloud copy off. */
class BackupAgent : AndroidBackupAgent() {
    override fun onFullBackup(data: FullBackupDataOutput) {
        // Written by lib/store/settings_store.dart.
        val off = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            .getString("flutter.classchedule.cloudBackup", null) == "off"
        val toNewPhone = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
            data.transportFlags and FLAG_DEVICE_TO_DEVICE_TRANSFER != 0
        if (!off || toNewPhone) {
            super.onFullBackup(data)
            return
        }
        // An empty backup would leave the last copy in the cloud, so this file
        // takes its place.
        val marker = File(filesDir, "backup_off")
        marker.writeText("off")
        fullBackupFile(marker, data)
    }

    // Only for key-value backup, which android:fullBackupOnly turns off.
    override fun onBackup(
        oldState: ParcelFileDescriptor?,
        data: BackupDataOutput?,
        newState: ParcelFileDescriptor?,
    ) = Unit

    override fun onRestore(
        data: BackupDataInput?,
        appVersionCode: Int,
        newState: ParcelFileDescriptor?,
    ) = Unit
}
