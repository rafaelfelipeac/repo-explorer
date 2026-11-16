package com.rafaelfelipeac.repoexplorer.data.favorites

import com.rafaelfelipeac.repoexplorer.data.validatedRepositoryUrl
import com.rafaelfelipeac.repoexplorer.domain.FavoritesRepository
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import java.time.Clock
import java.time.Instant
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

internal class RoomFavoritesRepository(
    private val dao: FavoritesDao,
    private val clock: Clock = Clock.systemUTC(),
) : FavoritesRepository {
    override fun observeFavorites(): Flow<List<RepositorySummary>> =
        dao.observeFavorites().map { favorites -> favorites.map(FavoriteEntity::toRepository) }

    override suspend fun save(repository: RepositorySummary) {
        dao.insert(
            FavoriteEntity(
                id = repository.id,
                name = repository.name,
                owner = repository.owner,
                description = repository.description,
                language = repository.language,
                stars = repository.stars,
                forks = repository.forks,
                gitHubUrl = repository.gitHubUrl,
                updatedAt = repository.updatedAt?.toString(),
                savedAtMillis = clock.millis(),
            ),
        )
    }

    override suspend fun remove(repositoryId: Long) {
        dao.remove(repositoryId)
    }
}

private fun FavoriteEntity.toRepository() = RepositorySummary(
    id = id,
    name = name,
    owner = owner,
    description = description,
    language = language,
    stars = stars,
    forks = forks,
    gitHubUrl = gitHubUrl?.let { validatedRepositoryUrl(it, owner, name) },
    updatedAt = updatedAt?.let(Instant::parse),
)
