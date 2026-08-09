import java.util.Properties
import java.io.FileInputStream

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

plugins {
    id("com.android.application")

    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")

    id("com.google.gms.google-services")
}

android {
    namespace = "com.flowerstudiobypushpraj.app"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")

                val storeFilePath = keystoreProperties.getProperty("storeFile")

                storeFile = if (storeFilePath != null) {
                    val directFile = file(storeFilePath)
                    val rootFile = rootProject.file(storeFilePath)
                    val appFile = file("upload-keystore.jks")
                    val appSubFile = rootProject.file("app/upload-keystore.jks")
                    when {
                        rootFile.exists() -> rootFile
                        directFile.exists() -> directFile
                        appFile.exists() -> appFile
                        appSubFile.exists() -> appSubFile
                        else -> rootFile
                    }
                } else {
                    null
                }

                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    defaultConfig {
        applicationId = "com.flowerstudiobypushpraj.app"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // IMPORTANT:
            // Production release builds MUST use the release keystore.
            // There is intentionally NO debug-signing fallback.
            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = false
            isShrinkResources = false

            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Import the BoM for the Firebase platform
    implementation(platform("com.google.firebase:firebase-bom:34.16.0"))

    // Firebase Cloud Firestore
    implementation("com.google.firebase:firebase-firestore")
}

flutter {
    source = "../.."
}
