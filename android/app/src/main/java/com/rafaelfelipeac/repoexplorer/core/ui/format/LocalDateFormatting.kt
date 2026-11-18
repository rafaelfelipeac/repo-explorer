package com.rafaelfelipeac.repoexplorer.core.ui.format

import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalConfiguration
import java.time.DateTimeException
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

@Composable
internal fun Instant.formatLocalOrNull(formatter: DateTimeFormatter): String? {
    val locale = LocalConfiguration.current.locales[0]
    return try {
        formatter.withLocale(locale).withZone(ZoneId.systemDefault()).format(this)
    } catch (_: DateTimeException) {
        null
    }
}
