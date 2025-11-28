plugins {
    id("com.android.application")
    id("kotlin-android")
    id("com.google.gms.google-services") // Firebase
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.app_ouvrier_main"
    compileSdk = 36 // Or flutter.compileSdkVersion

    defaultConfig {
        applicationId = "com.example.app_ouvrier_main"
        minSdk = flutter.minSdkVersion // Or flutter.minSdkVersion
        targetSdk = 36 // Or flutter.targetSdkVersion
        versionCode = 1 // Or flutter.versionCode
        versionName = "1.0" // Or flutter.versionName
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true // Enables desugaring
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("androidx.core:core-ktx:1.12.0") // Recommended
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") // Needed for desugaring (updated per plugin requirements)
}
