package com.rafaelfelipeac.repoexplorer.features.settings.data

import androidx.datastore.preferences.core.PreferenceDataStoreFactory
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class DataStoreSettingsRepositoryTest {
    @get:Rule
    val folder = TemporaryFolder()

    @Test
    fun defaultsToSystemAndPersistsEachThemeAfterReopening() = runBlocking {
        val file = File(folder.root, "settings.preferences_pb")
        var scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
        try {
            var store = PreferenceDataStoreFactory.create(scope = scope, produceFile = { file })
            assertEquals(AppTheme.System, DataStoreSettingsRepository(store).observeTheme().first())
            for (theme in listOf(AppTheme.Dark, AppTheme.Light, AppTheme.System)) {
                DataStoreSettingsRepository(store).setTheme(theme)
                scope.coroutineContext[kotlinx.coroutines.Job]!!.cancelAndJoin()
                scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
                store = PreferenceDataStoreFactory.create(scope = scope, produceFile = { file })
                assertEquals(theme, DataStoreSettingsRepository(store).observeTheme().first())
            }
        } finally {
            scope.coroutineContext[kotlinx.coroutines.Job]!!.cancelAndJoin()
        }
    }

    @Test
    fun unknownStoredValuesUseSystemWithoutRewritingThePreference() = runBlocking {
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
        val file = File(folder.root, "unknown.preferences_pb")
        val key = stringPreferencesKey("theme")
        try {
            val store = PreferenceDataStoreFactory.create(scope = scope, produceFile = { file })
            store.edit { it[key] = "FutureTheme" }
            assertEquals(AppTheme.System, DataStoreSettingsRepository(store).observeTheme().first())
            assertEquals("FutureTheme", store.data.first()[key])
        } finally {
            scope.coroutineContext[kotlinx.coroutines.Job]!!.cancelAndJoin()
        }
    }
}
