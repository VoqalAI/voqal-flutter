allprojects {
    repositories {
        // TEMPORARY (release/2.3.0 pre-publish testing only): resolves the unpublished
        // ai.voqal:voqal-sdk:2.3.0 from ~/.m2. REMOVE before tagging 2.3.0.
        mavenLocal()
        google()
        mavenCentral()
        // Voqal native Android SDK distribution (public, no auth). A Flutter
        // plugin cannot contribute repositories to the host app, so any app that
        // uses voqal_flutter must add this repo here (or in settings.gradle.kts
        // dependencyResolutionManagement).
        maven { url = uri("https://raw.githubusercontent.com/VoqalAI/voqal-android-maven/main") }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
