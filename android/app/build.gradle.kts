import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

val localProperties = Properties().apply {
    val propertiesFile = rootProject.file("local.properties")
    if (propertiesFile.exists()) {
        propertiesFile.inputStream().use { load(it) }
    }
}

val keystoreProperties = Properties().apply {
    val keystorePropertiesFile = rootProject.file("key.properties")
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}

// Scopes are independent: a test flag never enables Meta in a release.
val metaDartDefines = providers.gradleProperty("dart-defines").orNull.orEmpty().split(',')
    .filter { it.isNotBlank() }
    .mapNotNull { encoded ->
        val decoded = String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
        val separator = decoded.indexOf('=')
        if (separator > 0) decoded.substring(0, separator) to decoded.substring(separator + 1) else null
    }.toMap()
val includeMetaEventsTestSdk = metaDartDefines["META_APP_EVENTS_TEST"] == "true"
val includeMetaEventsProductionSdk = metaDartDefines["META_APP_EVENTS_PROD"] == "true"
val productionMetaAppId = "1478798180883312"
val metaClientToken = metaDartDefines["META_APP_CLIENT_TOKEN"].orEmpty().trim()
val validMetaClientToken = metaClientToken.matches(Regex("[A-Za-z0-9_-]+"))
if (includeMetaEventsProductionSdk) {
    require(validMetaClientToken) {
        "META_APP_EVENTS_PROD needs a valid META_APP_CLIENT_TOKEN in the local build configuration."
    }
}

android {
    namespace = "com.guiahn.automotriz"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.guiahn.automotriz"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_API_KEY"] =
            localProperties.getProperty("MAPS_API_KEY", "DEFAULT_API_KEY")
    }

    signingConfigs {
        create("release") {
            if (keystoreProperties.containsKey("storeFile")) {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        if (includeMetaEventsTestSdk) {
            getByName("debug") {
                val appId = metaDartDefines["META_APP_ID"]?.trim() ?: productionMetaAppId
                val configured = appId.matches(Regex("[0-9]+")) && validMetaClientToken
                manifestPlaceholders["META_EVENTS_ENABLED"] = configured
                manifestPlaceholders["META_EVENTS_PRODUCTION"] = false
                manifestPlaceholders["META_EVENTS_DIAGNOSTICS"] = configured &&
                    providers.gradleProperty("guiaMetaEventsDiagnostics").orNull == "true"
                manifestPlaceholders["META_EVENTS_APP_ID"] = if (configured) "fb$appId" else "fb"
                manifestPlaceholders["META_EVENTS_CLIENT_TOKEN"] = if (configured) "client-$metaClientToken" else "client-"
            }
        }
        release {
            signingConfig = if (keystoreProperties.containsKey("storeFile")) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            if (includeMetaEventsProductionSdk) {
                manifestPlaceholders["META_EVENTS_ENABLED"] = true
                manifestPlaceholders["META_EVENTS_PRODUCTION"] = true
                manifestPlaceholders["META_EVENTS_DIAGNOSTICS"] = false
                manifestPlaceholders["META_EVENTS_APP_ID"] = "fb$productionMetaAppId"
                manifestPlaceholders["META_EVENTS_CLIENT_TOKEN"] = "client-$metaClientToken"
            }
        }
    }

    if (includeMetaEventsTestSdk) {
        sourceSets.getByName("debug") {
            manifest.srcFile("src/metaAppEvents/AndroidManifest.xml")
            java.srcDir("src/metaAppEvents/kotlin")
        }
    }
    if (includeMetaEventsProductionSdk) {
        sourceSets.getByName("release") {
            manifest.srcFile("src/metaAppEvents/AndroidManifest.xml")
            java.srcDir("src/metaAppEvents/kotlin")
        }
    }
}

flutter {
    source = "../.."
}

// A stale Flutter plugin list can compile the Dart UI while silently omitting
// the Android receiver for its method channel. Never ship such a release.
val sharePluginInBuild = rootProject.findProject(":share_plus") != null
val shareRegistrant = layout.projectDirectory.file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")
val verifyAndroidShareRegistration by tasks.registering {
    inputs.property("sharePlusProjectIncluded", sharePluginInBuild)
    inputs.file(shareRegistrant).optional()
    doLast {
        check(sharePluginInBuild && shareRegistrant.asFile.isFile &&
            shareRegistrant.asFile.readText().contains("new dev.fluttercommunity.plus.share.SharePlusPlugin()")) {
            "Android share_plus registration is missing. Run flutter pub get --enforce-lockfile before rebuilding."
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(verifyAndroidShareRegistration)
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    if (includeMetaEventsTestSdk) {
        add("debugImplementation", "com.facebook.android:facebook-core:19.0.0")
    }
    if (includeMetaEventsProductionSdk) {
        add("releaseImplementation", "com.facebook.android:facebook-core:19.0.0")
    }
}
