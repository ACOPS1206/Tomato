package org.nsh07.pomodoro.utils

actual val currentOS = OS.IOS
actual fun androidSdkVersionAtLeast(version: Int) = false
actual fun androidDeviceManufacturerIs(manufacturer: String) = false
actual fun getDefaultAlarmTone(): String? = "default"
actual fun logError(tag: String, message: String): Int {
    println("$tag: $message")
    return 0
}
