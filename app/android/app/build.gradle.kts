import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The signing key for the store. android/key.properties is never committed;
// see app/README.md for how to make it.
val keyFile = rootProject.file("key.properties")
val key = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

// The values given with --dart-define or --dart-define-from-file.
val dartDefines: Map<String, String> =
    (findProperty("dart-defines") as String? ?: "")
        .split(",")
        .filter { it.isNotEmpty() }
        .associate {
            val line = String(Base64.getDecoder().decode(it))
            line.substringBefore("=") to line.substringAfter("=", "")
        }

android {
    namespace = "com.kulmis.englisom"
    // 37: needed by flutter_local_notifications (daily reminders).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications for scheduled reminders.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The id in the Play Store. It can never change after the first upload.
        applicationId = "com.kulmis.englisom"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26 // Android 8.0
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // The same names the Google services plugin makes, so Android can show
        // a message while the app is closed. Left out without Firebase values.
        mapOf(
            "google_api_key" to "FIREBASE_API_KEY",
            "google_app_id" to "FIREBASE_APP_ID",
            "gcm_defaultSenderId" to "FIREBASE_SENDER_ID",
            "project_id" to "FIREBASE_PROJECT_ID",
        ).forEach { (name, define) ->
            dartDefines[define]?.takeIf { it.isNotEmpty() }?.let { resValue("string", name, it) }
        }
    }

    buildFeatures {
        resValues = true
    }

    signingConfigs {
        if (keyFile.exists()) {
            create("store") {
                storeFile = rootProject.file(key.getProperty("storeFile"))
                storePassword = key.getProperty("storePassword")
                keyAlias = key.getProperty("keyAlias")
                keyPassword = key.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties the debug key is used. That build runs on
            // your own phone, but the Play Store does not accept it.
            signingConfig = signingConfigs.findByName("store") ?: signingConfigs.getByName("debug")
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

if (!keyFile.exists()) {
    logger.warn("android/key.properties is missing: release builds use the debug key and cannot go to the Play Store.")
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
