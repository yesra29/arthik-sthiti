import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val registeredSigning = mutableSetOf<String>()
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) FileInputStream(f).use { load(it) }
}
val signingProps = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")

android {
    namespace = "dev.arthiq.arthiq"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures { buildConfig = true }

    // Release signing keys come from android/key.properties (never committed;
    // see key.properties.example). `play` is the Play upload key for `store`,
    // `personal` is the key for direct-install `full` APKs.
    fun registerSigning(name: String) {
        // A config is registered only when every property is present, so a
        // half-filled key.properties never reaches the signing step.
        if (signingProps.any { keyProps.getProperty("$name.$it").isNullOrBlank() }) return
        registeredSigning += name
        signingConfigs.create(name) {
            storeFile = rootProject.file(keyProps.getProperty("$name.storeFile"))
            storePassword = keyProps.getProperty("$name.storePassword")
            keyAlias = keyProps.getProperty("$name.keyAlias")
            keyPassword = keyProps.getProperty("$name.keyPassword")
        }
    }
    registerSigning("play")
    registerSigning("personal")

    flavorDimensions += "distribution"
    // Both flavours contain the same code, manifest and capabilities (notification
    // capture, SMS capture, SMS backfill). They differ only in packaging: the
    // application ID, the version name and which key signs the release.
    productFlavors {
        // Google Play release.
        create("store") { dimension = "distribution" }
        // Direct-install release; installs alongside the Play app.
        create("full") {
            dimension = "distribution"
            applicationIdSuffix = ".full"
            versionNameSuffix = "-full"
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.arthiq.arthiq"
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

    buildTypes {
        release {
            // Signing is attached per flavour below, once the flavours exist.
            // R8 stays on. The rules file keeps one constructor WorkManager needs.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    productFlavors.getByName("store").signingConfig = signingConfigs.findByName("play")
    productFlavors.getByName("full").signingConfig = signingConfigs.findByName("personal")
}

// Release keys are required only for the release variants that were actually
// asked for, decided from the Gradle task names (Flutter runs e.g.
// `assembleFullRelease` or `bundleStoreRelease`). A task that names no flavour
// (`assembleRelease`, `bundleRelease`) covers every release variant, so every
// key is required. Debug builds never need a key.
val flavourSigning = mapOf("store" to "play", "full" to "personal")

fun requestedReleaseFlavours(taskNames: List<String>): Set<String> {
    val out = mutableSetOf<String>()
    for (raw in taskNames) {
        val task = raw.substringAfterLast(':')
        if (!task.contains("Release") && !task.equals("release", ignoreCase = true)) continue
        val named = flavourSigning.keys.filter { task.contains(it.replaceFirstChar(Char::uppercase)) }
        out += if (named.isEmpty()) flavourSigning.keys else named
    }
    return out
}

val releaseFlavoursRequested = requestedReleaseFlavours(gradle.startParameter.taskNames)

androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        val flavour = variant.flavorName ?: return@onVariants
        if (flavour !in releaseFlavoursRequested) return@onVariants
        val signingName = flavourSigning.getValue(flavour)
        if (signingName !in registeredSigning) {
            throw GradleException(
                "Release signing for '$flavour' needs android/key.properties with " +
                    signingProps.joinToString(", ") { "$signingName.$it" } +
                    ". See android/key.properties.example."
            )
        }
        if (!rootProject.file(keyProps.getProperty("$signingName.storeFile")).exists()) {
            throw GradleException(
                "The keystore named by $signingName.storeFile in android/key.properties does not exist."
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

dependencies {
    // Background drain worker, and the coroutines used by Pigeon's Kotlin output.
    implementation("androidx.work:work-runtime:2.10.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.appcompat:appcompat:1.7.0") // local_auth needs an AppCompat theme

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
