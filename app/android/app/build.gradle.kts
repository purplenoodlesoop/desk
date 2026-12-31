plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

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
        manifestPlaceholders["moltListen"] = rootProject.file("molt-listen").takeIf { it.exists() }?.readText()?.trim().orEmpty()
        applicationId = "org.purplenoodlesoop.desk"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // The build number is the commit time, so a newer build is larger.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // So that a build by hand installs. What is published is signed by `nix run .#android`.
            signingConfig = signingConfigs.getByName("debug")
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
