allprojects {
    repositories {
        google()
        mavenCentral()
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

// amap_flutter_location 3.0.0 predates AGP 8 and declares no `namespace`;
// inject one as soon as the android-library plugin is applied.
subprojects {
    plugins.withId("com.android.library") {
        val androidExt =
            extensions.findByName("android") as? com.android.build.gradle.LibraryExtension
        if (androidExt != null && androidExt.namespace == null) {
            androidExt.namespace = "com.amap.flutter.location"
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
