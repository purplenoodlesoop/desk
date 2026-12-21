plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key lives outside the repository, with whoever builds a
// release (CI, from its secrets): these four variables name it. Where any is
// missing the release is signed with the debug key, so a local build still
// installs.
val releaseKey =
    listOf("DESK_KEYSTORE", "DESK_KEYSTORE_PASSWORD", "DESK_KEY_ALIAS", "DESK_KEY_PASSWORD")
        .associateWith { System.getenv(it) }
        .takeIf { named -> named.values.all { !it.isNullOrEmpty() } }

android {
    namespace = "org.purplenoodlesoop.desk"
    // flutter_local_notifications asks its app to compile against 37,
    // above Flutter's default.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications uses java.time on every Android version.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "org.purplenoodlesoop.desk"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // The build number is the commit time, so a newer build is larger.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                storeFile = file(releaseKey.getValue("DESK_KEYSTORE"))
                storePassword = releaseKey.getValue("DESK_KEYSTORE_PASSWORD")
                keyAlias = releaseKey.getValue("DESK_KEY_ALIAS")
                keyPassword = releaseKey.getValue("DESK_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (releaseKey != null) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
