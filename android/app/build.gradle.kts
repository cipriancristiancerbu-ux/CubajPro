import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Cheia de încărcare pentru Google Play: android/key.properties (local)
// sau variabilele de mediu din GitHub Actions (vezi README → Semnare).
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) load(FileInputStream(f))
}
fun signingValue(key: String, env: String): String? =
    (keystoreProperties.getProperty(key) ?: System.getenv(env))?.takeIf { it.isNotBlank() }

val releaseStoreFile = signingValue("storeFile", "CUBAJPRO_KEYSTORE_PATH")

android {
    namespace = "ro.cubajpro.cubajpro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "ro.cubajpro.cubajpro"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // AdMob și Google Play Billing cer cel puțin Android 7 (API 24) în versiunile actuale
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseStoreFile != null) {
            create("release") {
                storeFile = file(releaseStoreFile)
                storePassword = signingValue("storePassword", "CUBAJPRO_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "CUBAJPRO_KEY_ALIAS") ?: "upload"
                keyPassword = signingValue("keyPassword", "CUBAJPRO_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Cu cheie: build semnat pentru Google Play. Fără cheie: semnat cu cheia de test
            // (bun doar pentru instalare directă pe telefon, NU se poate încărca în Play Console).
            signingConfig = if (releaseStoreFile != null) signingConfigs.getByName("release")
                            else signingConfigs.getByName("debug")
            // Reguli suplimentare R8 (vezi proguard-rules.pro): fără ele aplicația se închide la pornire.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
