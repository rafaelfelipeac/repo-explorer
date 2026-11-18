package com.rafaelfelipeac.repoexplorer.features.favorites.di

import androidx.room.Room
import com.rafaelfelipeac.repoexplorer.features.favorites.data.RoomFavoritesRepository
import com.rafaelfelipeac.repoexplorer.features.favorites.data.local.FavoritesDatabase
import com.rafaelfelipeac.repoexplorer.features.favorites.domain.FavoritesRepository
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesViewModel
import org.koin.android.ext.koin.androidContext
import org.koin.core.module.dsl.viewModel
import org.koin.dsl.module

internal val favoritesModule = module {
    single { Room.databaseBuilder(androidContext(), FavoritesDatabase::class.java, "favorites.db").build() }
    single<FavoritesRepository> { RoomFavoritesRepository(get<FavoritesDatabase>().favoritesDao()) }
    viewModel { FavoritesViewModel(get()) }
}
