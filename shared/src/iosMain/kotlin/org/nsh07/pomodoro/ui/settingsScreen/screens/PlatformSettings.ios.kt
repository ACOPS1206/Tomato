package org.nsh07.pomodoro.ui.settingsScreen.screens

import androidx.compose.material3.Icon
import androidx.compose.material3.SegmentedListItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.painterResource
import org.jetbrains.compose.resources.stringResource
import org.nsh07.pomodoro.host
import org.nsh07.pomodoro.ui.theme.CustomColors.listItemColors
import org.nsh07.pomodoro.ui.theme.TomatoShapeDefaults.segmentedListItemShapes
import tomato.shared.generated.resources.Res
import tomato.shared.generated.resources.settings
import tomato.shared.generated.resources.open_in_browser
import tomato.shared.generated.resources.ios_system_settings
import tomato.shared.generated.resources.ios_system_settings_desc

@Composable
actual fun PlatformSettings() {
    SegmentedListItem(
        onClick = { host.openSettings() },
        leadingContent = { Icon(painterResource(Res.drawable.settings), null) },
        supportingContent = { Text(stringResource(Res.string.ios_system_settings_desc)) },
        trailingContent = { Icon(painterResource(Res.drawable.open_in_browser), null) },
        shapes = segmentedListItemShapes(0, 1),
        colors = listItemColors
    ) { Text(stringResource(Res.string.ios_system_settings)) }
}
