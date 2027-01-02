plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val nativeOutput = layout.buildDirectory.dir("generated/transfer/jniLibs")
val transferModule = rootProject.file("../native/transferengine")

android {
    sourceSets.getByName("main").jniLibs.srcDir(nativeOutput.get().asFile)
    namespace = "ch.regelmaessig.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "ch.regelmaessig.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val uploadKeystore = System.getenv("CM_KEYSTORE_PATH")
    signingConfigs {
        if (!uploadKeystore.isNullOrBlank()) {
            create("upload") {
                storeFile = file(uploadKeystore)
                storePassword = System.getenv("CM_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("CM_KEY_ALIAS")
                keyPassword = System.getenv("CM_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload") ?: signingConfigs.getByName("debug")
        }
    }
}

val buildTransferLibrary by tasks.registering(Exec::class) {
    inputs.dir(transferModule)
    inputs.property("goToolchain", "go1.27.3")
    inputs.property("ndkVersion", android.ndkVersion)
    outputs.dir(nativeOutput)
    environment("GOTOOLCHAIN", "go1.27.3")
    environment("ANDROID_NDK_HOME", androidComponents.sdkComponents.sdkDirectory.get().asFile.resolve("ndk/${android.ndkVersion}"))
    commandLine("bash", transferModule.resolve("scripts/build_native.sh"), "android", nativeOutput.get().asFile)
}

tasks.matching { it.name.startsWith("merge") && it.name.endsWith("JniLibFolders") }.configureEach {
    dependsOn(buildTransferLibrary)
}

val uploadSigningVariables = listOf(
    "CM_KEYSTORE_PATH", "CM_KEYSTORE_PASSWORD", "CM_KEY_ALIAS", "CM_KEY_PASSWORD",
)
val requireUploadSigning by tasks.registering {
    doFirst {
        for (name in uploadSigningVariables) {
            require(!System.getenv(name).isNullOrBlank()) { "Release signing requires $name" }
        }
    }
}

// Local release APKs can use the developer key. Play bundles require the upload key.
val uploadSigningRequested = uploadSigningVariables.any { System.getenv(it) != null }
tasks.matching {
    it.name == "packageReleaseBundle" || it.name == "signReleaseBundle" ||
        (uploadSigningRequested && it.name == "preReleaseBuild")
}.configureEach {
    dependsOn(requireUploadSigning)
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
