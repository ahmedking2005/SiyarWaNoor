import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is CONDITIONAL (checklist rule, FreeLLMAPI CI run #3):
// the signing config is only assigned when a real keystore is present —
// locally via key.properties, in CI via the decoded keystore file + env vars.
// Without it the build produces an unsigned APK instead of failing at packageRelease.
val keystorePropsFile = rootProject.file("key.properties")
val keystoreProps = Properties()
if (keystorePropsFile.exists()) {
    keystoreProps.load(FileInputStream(keystorePropsFile))
}
val ciKeystorePath = System.getenv("KEYSTORE_FILE")?.takeIf { it.isNotEmpty() }
val ciKeystore = ciKeystorePath?.let { file(it) }
val hasReleaseSigning = keystorePropsFile.exists() || (ciKeystore != null && ciKeystore.exists())

android {
    namespace = "com.ahmed.siyarwanoor"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    if (hasReleaseSigning) {
        signingConfigs {
            create("release") {
                if (keystorePropsFile.exists()) {
                    keyAlias = keystoreProps["keyAlias"] as String
                    keyPassword = keystoreProps["keyPassword"] as String
                    storeFile = file(keystoreProps["storeFile"] as String)
                    storePassword = keystoreProps["storePassword"] as String
                } else {
                    keyAlias = System.getenv("KEY_ALIAS")
                    keyPassword = System.getenv("KEY_PASSWORD")
                    storeFile = ciKeystore
                    storePassword = System.getenv("KEYSTORE_PASSWORD")
                }
            }
        }
    }

    defaultConfig {
        applicationId = "com.ahmed.siyarwanoor"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // arm64-v8a only (Ahmed's standing rule). NOTE: per checklist, abiFilters alone
        // may not strip plugin .so files — the CI workflow verifies the APK lib/ folder
        // after the build and fails if other ABIs are present.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = false
            isShrinkResources = false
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
