import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties()
if (keyPropertiesFile.isFile) {
    keyPropertiesFile.inputStream().use { keyProperties.load(it) }
}

android {
    namespace = "com.example.job_hub"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.smny.job_hub"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "env"
    buildFeatures {
        resValues = true
    }
    productFlavors {
        create("development") {
            dimension = "env"
            applicationId = "com.smny.job_hub.dev"
            resValue("string", "app_name", "JobHub Dev")
        }
        create("production") {
            dimension = "env"
            applicationId = "com.smny.job_hub"
            resValue("string", "app_name", "JobHub")
        }
    }

    if (keyPropertiesFile.isFile) {
        signingConfigs {
            create("release") {
                val storeFilePath = keyProperties.getProperty("storeFile")
                    ?: throw GradleException("android/key.properties must define storeFile.")
                keyAlias = keyProperties.getProperty("keyAlias")
                    ?: throw GradleException("android/key.properties must define keyAlias.")
                keyPassword = keyProperties.getProperty("keyPassword")
                    ?: throw GradleException("android/key.properties must define keyPassword.")
                storePassword = keyProperties.getProperty("storePassword")
                    ?: throw GradleException("android/key.properties must define storePassword.")
                val releaseStoreFile = rootProject.file(storeFilePath)
                storeFile = releaseStoreFile
                if (!releaseStoreFile.isFile) {
                    throw GradleException("The keystore specified in android/key.properties does not exist.")
                }
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keyPropertiesFile.isFile) {
                signingConfigs.getByName("release")
            } else {
                null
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
