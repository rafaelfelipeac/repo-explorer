package com.rafaelfelipeac.repoexplorer.features.search.domain

internal data class SearchRequest(
    val keyword: String,
    val options: SearchOptions = SearchOptions(),
)

internal data class SearchOptions(
    val sort: SearchSort = SearchSort.BestMatch,
    val language: SearchLanguage? = null,
)

internal enum class SearchSort {
    BestMatch,
    Stars,
    Updated,
}

@JvmInline
internal value class SearchLanguage private constructor(val name: String) {
    companion object {
        fun parse(input: String): SearchLanguage? {
            val name = input.trim()
            if (name.isEmpty() || name.any { it == '"' || it == '\\' || it.isISOControl() }) return null
            return SearchLanguage(name)
        }
    }
}
