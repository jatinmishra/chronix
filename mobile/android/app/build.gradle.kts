plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("org.jetbrains.kotlin.plugin.serialization")
}

android {
    namespace = "com.jatin.chronix"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.jatin.chronix"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        debug {
            // 10.0.2.2 is the emulator's name for the computer it runs on.
            val url = providers.gradleProperty("chronix.apiBaseUrl").getOrElse("http://10.0.2.2:8080/api")
            buildConfigField("String", "API_BASE_URL", "\"$url\"")
        }
        release {
            // Release builds only talk HTTPS. Pass -Pchronix.apiBaseUrl=https://your.host/api
            val url = providers.gradleProperty("chronix.apiBaseUrl").getOrElse("https://chronix.invalid/api")
            buildConfigField("String", "API_BASE_URL", "\"$url\"")
            isMinifyEnabled = false
        }
    }

    // The language is switched inside the app, so every language has to be installed.
    bundle { language { enableSplit = false } }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2025.06.01")
    implementation(composeBom)
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.activity:activity-compose:1.10.1")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.9.1")
    implementation("androidx.core:core-ktx:1.16.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")

    testImplementation("junit:junit:4.13.2")
}
