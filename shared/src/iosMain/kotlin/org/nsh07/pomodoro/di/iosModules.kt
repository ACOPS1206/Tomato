/*
 * Copyright (c) 2026 Nishant Mishra
 *
 * This file is part of Tomato - a minimalist pomodoro timer for Android.
 *
 * Tomato is free software: you can redistribute it and/or modify it under the terms of the GNU
 * General Public License as published by the Free Software Foundation, either version 3 of the
 * License, or (at your option) any later version.
 *
 * Tomato is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even
 * the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General
 * Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with Tomato.
 * If not, see <https://www.gnu.org/licenses/>.
 */

package org.nsh07.pomodoro.di

import androidx.room3.Room
import kotlinx.coroutines.IO
import org.nsh07.pomodoro.data.*
import org.nsh07.pomodoro.service.*
import org.nsh07.pomodoro.host
import androidx.sqlite.driver.bundled.BundledSQLiteDriver
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import org.koin.dsl.bind
import org.koin.dsl.module
import org.koin.plugin.module.dsl.create
import org.koin.plugin.module.dsl.single
import org.koin.plugin.module.dsl.viewModel
import org.nsh07.pomodoro.BuildKonfig
import org.nsh07.pomodoro.billing.BillingManager
import org.nsh07.pomodoro.data.AppDatabase
import org.nsh07.pomodoro.data.AppPreferenceRepository
import org.nsh07.pomodoro.data.AppStatRepository
import org.nsh07.pomodoro.data.AppTopicRepository
import org.nsh07.pomodoro.data.BackupRestoreManager
import org.nsh07.pomodoro.data.MIGRATION_2_3
import org.nsh07.pomodoro.data.PreferenceRepository
import org.nsh07.pomodoro.data.SeedDefaultTopicCallback
import org.nsh07.pomodoro.data.StatRepository
import org.nsh07.pomodoro.data.StateRepository
import org.nsh07.pomodoro.data.TopicRepository
import org.nsh07.pomodoro.service.TimerHelper
import org.nsh07.pomodoro.service.TimerManager
import org.nsh07.pomodoro.ui.settingsScreen.screens.backupRestore.viewModel.BackupRestoreViewModel
import org.nsh07.pomodoro.ui.settingsScreen.viewModel.SettingsViewModel
import org.nsh07.pomodoro.ui.statsScreen.viewModel.StatsViewModel
import org.nsh07.pomodoro.ui.timerScreen.viewModel.TimerViewModel

val dbModule = module {
    single<AppDatabase> { create(::createDatabase) }
    single { get<AppDatabase>().preferenceDao() }
    single { get<AppDatabase>().statDao() }
    single { get<AppDatabase>().topicDao() }
    single { get<AppDatabase>().systemDao() }
}

val viewModels = module {
    viewModel<BackupRestoreViewModel>()
    viewModel<TimerViewModel>()
    viewModel<SettingsViewModel>()
    viewModel<StatsViewModel>()
}


val servicesModule = module {
    single<CoroutineDispatcher> { Dispatchers.IO }

    single<AppInfo> { create(::createAppInfo) }
    single<AppStatRepository>() bind StatRepository::class
    single<AppTopicRepository>() bind TopicRepository::class
    single<AppPreferenceRepository>() bind PreferenceRepository::class
    single<StateRepository>()
    single<IosBackup>() bind BackupRestoreManager::class
    single<IosTimer>() bind TimerHelper::class
    single<TimerManager> {
        val state = get<StateRepository>()
        TimerManager(state, get(), ::nowMillis, SessionStore) { deadline ->
            val seconds = deadline?.let { (it - nowMillis()) / 1000.0 } ?: 0.0
            host.schedule(seconds, state.settingsState.value.alarmEnabled)
        }
    }

    single<ActivityCallbacks>()
}

val flavorModule = module {
    single<BillingManager> { FossBillingManager() }
}

val flavorUiModule = module {
    single {
        FlavorUI(
            tomatoPlusPaywallDialog = ::TomatoPlusPaywallDialog,
            topButton = ::TopButton,
            bottomButton = ::BottomButton
        )
    }
}

private fun createDatabase(): AppDatabase {
    return Room
        .databaseBuilder<AppDatabase>(name = databasePath, factory = AppDatabaseConstructor::initialize)
        .setDriver(BundledSQLiteDriver())
        .setQueryCoroutineContext(Dispatchers.IO)
        .addMigrations(MIGRATION_2_3)
        .addCallback(SeedDefaultTopicCallback)
        .build()
}

private fun createAppInfo(): AppInfo {
    return AppInfo(false)
}
