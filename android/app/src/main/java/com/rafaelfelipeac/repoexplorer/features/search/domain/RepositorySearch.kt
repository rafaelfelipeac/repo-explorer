package com.rafaelfelipeac.repoexplorer.features.search.domain

internal interface RepositorySearch {
    suspend fun search(request: SearchRequest, page: Int = 1): SearchOutcome
}
