package com.rafaelfelipeac.repoexplorer.app.navigation

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

// Keep the original serial names so Navigation can restore existing destination IDs.
@Serializable
@SerialName("com.rafaelfelipeac.repoexplorer.presentation.SearchRoute")
internal data object SearchRoute

@Serializable
@SerialName("com.rafaelfelipeac.repoexplorer.presentation.FavoritesRoute")
internal data object FavoritesRoute

@Serializable
@SerialName("com.rafaelfelipeac.repoexplorer.presentation.RepositoryDetailsRoute")
internal data class RepositoryDetailsRoute(val repositoryId: Long, val fromFavorites: Boolean = false)
