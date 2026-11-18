package com.rafaelfelipeac.repoexplorer.core.di

import com.rafaelfelipeac.repoexplorer.core.network.githubRetrofit
import java.util.concurrent.TimeUnit
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.OkHttpClient
import org.koin.dsl.module

internal val networkModule = module {
    single {
        OkHttpClient.Builder()
            .callTimeout(20, TimeUnit.SECONDS)
            .retryOnConnectionFailure(false)
            .build()
    }
    single { githubRetrofit("https://api.github.com/".toHttpUrl(), get()) }
}
