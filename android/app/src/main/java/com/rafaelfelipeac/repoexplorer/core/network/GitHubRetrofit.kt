package com.rafaelfelipeac.repoexplorer.core.network

import kotlinx.serialization.json.Json
import okhttp3.HttpUrl
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.converter.kotlinx.serialization.asConverterFactory

internal val githubJson = Json { ignoreUnknownKeys = true }

internal fun githubRetrofit(baseUrl: HttpUrl, client: OkHttpClient): Retrofit =
    Retrofit.Builder()
        .baseUrl(baseUrl)
        .client(client)
        .addConverterFactory(githubJson.asConverterFactory("application/json".toMediaType()))
        .build()
