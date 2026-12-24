plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

android {
    namespace = "tech.debuggingmadejoyful.davening"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "tech.debuggingmadejoyful.davening"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val storeFilePath = project.findProperty("DAVENING_UPLOAD_STORE_FILE")?.toString()?.takeIf { it.isNotBlank() }
            if (storeFilePath != null) {
                storeFile = file(storeFilePath)
                storePassword = project.findProperty("DAVENING_UPLOAD_STORE_PASSWORD")?.toString()
                keyAlias = project.findProperty("DAVENING_UPLOAD_KEY_ALIAS")?.toString()
                keyPassword = project.findProperty("DAVENING_UPLOAD_KEY_PASSWORD")?.toString()
            }
        }
    }

    buildTypes {
        release {
            val hasUploadKeystore = !project.findProperty("DAVENING_UPLOAD_STORE_FILE")?.toString().isNullOrBlank()
            signingConfig = if (hasUploadKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
