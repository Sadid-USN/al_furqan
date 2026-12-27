plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val uploadDirectory = file(System.getProperty("user.home") + "/.android/alfurqan-upload")
val uploadStore = uploadDirectory.resolve("upload.p12")
val uploadPassword = uploadDirectory.resolve("upload.password")

android {
    namespace = "app.alfurqan.reader"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.alfurqan.reader"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("upload") {
            storeFile = uploadStore
            storeType = "PKCS12"
            keyAlias = "upload"
            // Debug builds must also work on machines without signing material.
            if (uploadPassword.isFile) {
                val password = uploadPassword.readText().trim()
                storePassword = password
                keyPassword = password
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("upload")
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        check(uploadStore.isFile && uploadPassword.isFile && uploadPassword.length() > 0) {
            "Missing Android upload key or password. See docs/release/README.md."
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
