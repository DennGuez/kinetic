import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()

if (hasReleaseSigning) {
    keystorePropertiesFile.inputStream().use { stream ->
        keystoreProperties.load(stream)
    }
}

android {
    namespace = "com.kinetic.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.kinetic.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            if (!hasReleaseSigning) {
                throw GradleException(
                    "Missing android/key.properties. Copy android/key.properties.example " +
                        "to android/key.properties, point storeFile to your local keystore, " +
                        "and then rerun the release build.",
                )
            }
            signingConfig = signingConfigs.create("release") {
                val storeFilePath =
                    keystoreProperties.getProperty("storeFile")
                        ?: throw GradleException("Missing `storeFile` in android/key.properties")
                val storePasswordValue =
                    keystoreProperties.getProperty("storePassword")
                        ?: throw GradleException("Missing `storePassword` in android/key.properties")
                val keyAliasValue =
                    keystoreProperties.getProperty("keyAlias")
                        ?: throw GradleException("Missing `keyAlias` in android/key.properties")
                val keyPasswordValue =
                    keystoreProperties.getProperty("keyPassword")
                        ?: throw GradleException("Missing `keyPassword` in android/key.properties")

                storeFile = file(storeFilePath)
                storePassword = storePasswordValue
                keyAlias = keyAliasValue
                keyPassword = keyPasswordValue
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
