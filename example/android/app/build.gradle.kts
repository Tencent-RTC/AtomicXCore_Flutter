plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "io.trtc.liveexample.atomic_api_example"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "io.trtc.liveexample.atomic_api_example"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        // AtomicXCore 5.4 ships libatomicengine.so only for ARM.
        configureEach {
            ndk.abiFilters.remove("x86_64")
            // Flutter's default ABI filters also package 32-bit native dependencies.
            if (project.findProperty("target-platform") == "android-arm64") {
                ndk.abiFilters.remove("armeabi-v7a")
            }
        }
        release {
            // The Flutter Gradle plugin picks up app/proguard-rules.pro.
            // This example supports local flutter run --release only.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// Resolve the same release as the standalone Android sample.
dependencies {
    implementation("io.trtc.uikit:atomicx-core") {
        version { strictly("5.4.0.108") }
    }
    // The Flutter plugin accepts 13.6.+. Keep new builds on the tested binaries.
    constraints {
        implementation("com.tencent.liteav:LiteAVSDK_Professional") {
            version { strictly("13.6.0.20760") }
        }
        implementation("com.tencent.imsdk:imsdk-plus") {
            version { strictly("9.1.7834") }
        }
    }
}
