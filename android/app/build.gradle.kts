plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    // ЗАМЕНИТЕ на ваш реальный пакет из AndroidManifest.xml!
    namespace = "com.example.project_reminders" 
    
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    defaultConfig {
        // ЗАМЕНИТЕ на ваш реальный пакет из AndroidManifest.xml!
        applicationId = "com.example.project_reminders"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Пока используем debug-подпись для тестов CI. 
            // Для релиза в Google Play здесь настраивается signingConfig
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}