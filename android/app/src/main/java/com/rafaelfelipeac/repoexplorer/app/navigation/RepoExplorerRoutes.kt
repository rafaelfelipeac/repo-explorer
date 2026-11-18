package com.rafaelfelipeac.repoexplorer.app.navigation

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

// Keep route serial names stable across package moves.
@Serializable
@SerialName("com.rafaelfelipeac.repoexplorer.presentation.SearchRoute")
internal data object SearchRoute

@Serializable
@SerialName("com.rafaelfelipeac.repoexplorer.presentation.FavoritesRoute")
internal data object FavoritesRoute

@Serializable
@SerialName("com.rafaelfelipeac.repoexplorer.presentation.RepositoryDetailsRoute")
internal data class RepositoryDetailsRoute(val repositoryId: Long)

@Serializable
internal data object SettingsRoute
