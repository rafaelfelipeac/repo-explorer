package com.rafaelfelipeac.repoexplorer.app.navigation

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class RepoExplorerRoutesTest {
    @Test
    fun keepsTheSerializedRoutesUsedBeforeThePackageMove() {
        assertEquals(
            "com.rafaelfelipeac.repoexplorer.presentation.SearchRoute",
            SearchRoute.serializer().descriptor.serialName,
        )
        assertEquals(
            "com.rafaelfelipeac.repoexplorer.presentation.FavoritesRoute",
            FavoritesRoute.serializer().descriptor.serialName,
        )

        val details = RepositoryDetailsRoute.serializer().descriptor
        assertEquals("com.rafaelfelipeac.repoexplorer.presentation.RepositoryDetailsRoute", details.serialName)
        assertEquals(listOf("repositoryId", "fromFavorites"), (0 until details.elementsCount).map(details::getElementName))
        assertTrue(details.isElementOptional(1))
        assertEquals(false, RepositoryDetailsRoute(repositoryId = 1).fromFavorites)
    }
}
