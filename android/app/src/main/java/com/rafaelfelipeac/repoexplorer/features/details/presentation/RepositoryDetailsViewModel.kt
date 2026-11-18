package com.rafaelfelipeac.repoexplorer.features.details.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.canRetry
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetailsOutcome
import com.rafaelfelipeac.repoexplorer.features.favorites.domain.FavoritesRepository
import java.time.Clock
import java.time.Instant
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

internal class RepositoryDetailsViewModel(
    private val repositoryId: Long,
    private val details: RepositoryDetails,
    private val favorites: FavoritesRepository,
    private val clock: Clock = Clock.systemUTC(),
) : ViewModel() {
    private val mutableState = MutableStateFlow<RepositoryDetailsUiState>(RepositoryDetailsUiState.Loading)
    val state = mutableState.asStateFlow()
    private var loading = false
    private var retryAt: Instant? = null

    init {
        load()
    }

    fun onAction(action: RepositoryDetailsAction) {
        when (action) {
            RepositoryDetailsAction.Retry -> {
                val error = state.value as? RepositoryDetailsUiState.Error
                val canRetry = error == null || error.failure is RepositoryFailure.RateLimited || error.failure.canRetry()
                if (canRetry) load()
            }
        }
    }

    private fun load() {
        if (loading || retryAt?.isAfter(clock.instant()) == true) return
        loading = true
        retryAt = null
        mutableState.value = RepositoryDetailsUiState.Loading
        viewModelScope.launch {
            try {
                val result = if (repositoryId > 0) {
                    details.load(repositoryId)
                } else {
                    RepositoryDetailsOutcome.Failed(RepositoryFailure.Http(404))
                }
                ensureActive()
                mutableState.value = when (result) {
                    is RepositoryDetailsOutcome.Found -> RepositoryDetailsUiState.Loaded(result.repository)
                    is RepositoryDetailsOutcome.Failed -> failedState(result.failure)
                }
            } finally {
                loading = false
            }
        }
    }

    private suspend fun failedState(failure: RepositoryFailure): RepositoryDetailsUiState {
        if (failure is RepositoryFailure.RateLimited) {
            retryAt = failure.retryAt ?: clock.instant().plusSeconds(60)
        }
        if (failure == RepositoryFailure.Connectivity || failure == RepositoryFailure.Timeout) {
            val snapshot = try {
                favorites.observeFavorites().first().firstOrNull { it.id == repositoryId }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                null
            }
            if (snapshot != null) return RepositoryDetailsUiState.Loaded(snapshot, offline = true)
        }
        return RepositoryDetailsUiState.Error(failure)
    }
}
