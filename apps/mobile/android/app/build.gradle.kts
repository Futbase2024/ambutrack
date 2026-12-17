import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin (Kotlin integrado en AGP 9).
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase (solo Cloud Messaging / notificaciones push).
// Se activa al copiar android/app/google-services.json; sin él, la app compila y el push queda desactivado.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Firma de release: lee android/key.properties (NO se sube a git).
// Si no existe, la release se firma con la clave debug (solo válido para pruebas locales).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.emertrack.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.emertrack.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // AGP 9 desactiva resValues por defecto; los flavors lo usan para app_name.
    buildFeatures {
        resValues = true
    }

    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "EmerTrack DEV")
        }
        create("prod") {
            dimension = "environment"
            resValue("string", "app_name", "EmerTrack")
        }
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

// Release solo para ARM (móviles y tablets reales): fuera las librerías x86_64 de emuladores
// (~6 MB del lector QR de ML Kit). abiFilters en buildTypes lo sobrescribe el plugin de Flutter.
// Con --target-platform de UNA sola arquitectura (APK de 64 o de 32 bits para la autoactualización),
// fuera también las librerías de plugins de la otra: si no, un APK de 32 bits con libs arm64 arrancaría
// en 64 bits sin libflutter.so y se cerraría al abrir.
val plataformasFlutter = (project.findProperty("target-platform") as String?)?.split(",").orEmpty()
val abisExcluidas = when (plataformasFlutter) {
    listOf("android-arm64") -> listOf("armeabi-v7a")
    listOf("android-arm") -> listOf("arm64-v8a")
    else -> emptyList()
}

androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        variant.packaging.jniLibs.excludes.add("lib/x86_64/**")
        variant.packaging.jniLibs.excludes.add("lib/x86/**")
        abisExcluidas.forEach { abi -> variant.packaging.jniLibs.excludes.add("lib/$abi/**") }
    }
}
