package com.rafaelfelipeac.repoexplorer.presentation.favorites

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.domain.FavoritesRepository
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

internal data class FavoritesUiState(
    val content: FavoritesContent = FavoritesContent.Loading,
    val pendingIds: Set<Long> = emptySet(),
    val failedIds: Set<Long> = emptySet(),
    val selected: RepositorySummary? = null,
)

internal sealed interface FavoritesContent {
    data object Loading : FavoritesContent
    data object ReadFailed : FavoritesContent
    data class Ready(val repositories: List<RepositorySummary>) : FavoritesContent {
        fun contains(id: Long): Boolean = repositories.any { it.id == id }
    }
}

internal sealed interface FavoritesAction {
    data object RetryLoad : FavoritesAction
    data class Select(val repository: RepositorySummary) : FavoritesAction
    data class SetSaved(val repository: RepositorySummary, val saved: Boolean) : FavoritesAction
}

internal class FavoritesViewModel(private val repository: FavoritesRepository) : ViewModel() {
    private val mutableState = MutableStateFlow(FavoritesUiState())
    val state = mutableState.asStateFlow()

    init {
        observeFavorites()
    }

    fun onAction(action: FavoritesAction) {
        when (action) {
            FavoritesAction.RetryLoad -> {
                if (state.value.content == FavoritesContent.ReadFailed) observeFavorites()
            }
            is FavoritesAction.Select -> mutableState.update { it.copy(selected = action.repository) }
            is FavoritesAction.SetSaved -> setSaved(action.repository, action.saved)
        }
    }

    private fun observeFavorites() {
        mutableState.update { it.copy(content = FavoritesContent.Loading) }
        viewModelScope.launch {
            try {
                repository.observeFavorites().collect { favorites ->
                    mutableState.update { it.copy(content = FavoritesContent.Ready(favorites)) }
                }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                mutableState.update { it.copy(content = FavoritesContent.ReadFailed) }
            }
        }
    }

    private fun setSaved(snapshot: RepositorySummary, saved: Boolean) {
        val current = state.value
        val content = current.content as? FavoritesContent.Ready ?: return
        val id = snapshot.id
        if (id in current.pendingIds || content.contains(id) == saved) return

        mutableState.update {
            it.copy(pendingIds = it.pendingIds + id, failedIds = it.failedIds - id)
        }
        viewModelScope.launch {
            try {
                if (saved) repository.save(snapshot) else repository.remove(id)
                // The observable database state decides when the toggle can be used again.
                state.first {
                    when (val confirmed = it.content) {
                        is FavoritesContent.Ready -> confirmed.contains(id) == saved
                        FavoritesContent.ReadFailed -> true
                        FavoritesContent.Loading -> false
                    }
                }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                mutableState.update { it.copy(failedIds = it.failedIds + id) }
            } finally {
                mutableState.update { it.copy(pendingIds = it.pendingIds - id) }
            }
        }
    }
}
