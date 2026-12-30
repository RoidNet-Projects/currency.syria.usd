import java.util.Properties
import java.io.File

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    id("com.huawei.agconnect")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.roidnet.currency.syria.usd"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.roidnet.currency.syria.usd"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            val storeFilePath = keystoreProperties.getProperty("storeFile")
            if (storeFilePath != null) {
                var keystoreFile = file(storeFilePath)
                if (!keystoreFile.exists()) {
                    keystoreFile = rootProject.file(storeFilePath)
                }
                if (!keystoreFile.exists()) {
                    keystoreFile = rootProject.file("app/$storeFilePath")
                }
                storeFile = keystoreFile
            }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    lint {
        // AGP 9 lintVital crashes inside plugin modules (NoSuchMethodError
        // in JavaDocParser, run 52829920740); release lint is not a gate.
        checkReleaseBuilds = false
        abortOnError = false
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // NOTE: Do NOT add unity-ads or gma-mediation-unity here manually.
    // The Flutter plugin 'gma_mediation_unity' (v1.8.0) already pulls:
    //   - com.unity3d.ads:unity-ads:4.17.0
    //   - com.google.ads.mediation:unity:4.18.0.0
    //   - com.google.android.gms:play-services-ads:25.1.0
    // Adding older versions here causes Gradle to downgrade the adapter
    // which breaks Unity initialization in AdInspector.
}
