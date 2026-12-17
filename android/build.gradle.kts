import com.android.build.api.variant.LibraryAndroidComponentsExtension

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

// Pastikan seluruh plugin Android (seperti file_picker & flutter_local_notifications)
// memakai compileSdk minimal 36 via AGP Variant API (finalizeDsl) agar kompatibel dengan Flutter 3.50.
subprojects {
    if (name != "app") {
        plugins.withId("com.android.library") {
            extensions.findByType(LibraryAndroidComponentsExtension::class.java)
                ?.finalizeDsl { ext ->
                    if ((ext.compileSdk ?: 0) < 36) {
                        ext.compileSdk = 36
                    }
                }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
