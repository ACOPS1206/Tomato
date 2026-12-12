package org.nsh07.pomodoro.data

import androidx.room3.RoomRawQuery
import io.github.vinceglb.filekit.*
import org.nsh07.pomodoro.BuildKonfig
import org.nsh07.pomodoro.host
import platform.Foundation.NSHomeDirectory

internal val databasePath get() = NSHomeDirectory() + "/Library/" + BuildKonfig.DATABASE_NAME

class IosBackup(private val dao: SystemDao) : BackupRestoreManager {
    override suspend fun performBackup(directory: PlatformFile) {
        dao.checkpoint(RoomRawQuery("PRAGMA wal_checkpoint(full)"))
        check(host.backup(databasePath, directory.path))
    }
    override suspend fun performRestore(file: PlatformFile?) {
        if (file != null) check(host.stageRestore(file.path))
    }
    override fun restartApp() = host.showRestartMessage()
}
