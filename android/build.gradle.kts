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

    plugins.withId("com.android.library") {
        val android = extensions.getByType(com.android.build.gradle.BaseExtension::class.java)
        android.compileSdkVersion(35)
        if (android.namespace == null) {
            val defaultNamespace = if (project.group.toString().isNotEmpty()) {
                project.group.toString()
            } else {
                "com.example.${project.name.replace('-', '_')}"
            }
            android.namespace = if (project.name == "isar_flutter_libs") "dev.isar.isar_flutter_libs" else defaultNamespace
        }
    }

    afterEvaluate {
        plugins.withId("com.android.library") {
            val android = extensions.getByType(com.android.build.gradle.BaseExtension::class.java)
            android.compileSdkVersion(35)
        }
    }

    tasks.whenTaskAdded {
        if (name.contains("aarMetadata", ignoreCase = true)) {
            enabled = false
        }
    }

    configurations.all {
        resolutionStrategy {
            force("androidx.browser:browser:1.8.0")
            force("androidx.core:core:1.15.0")
            force("androidx.core:core-ktx:1.15.0")
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}


tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

