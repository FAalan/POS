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
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// BLOQUE INTELIGENTE DE COMPILACIÓN (V2)
subprojects {
    // 1. Corregimos el namespace si falta
    plugins.withType<com.android.build.gradle.BasePlugin> {
        val android = extensions.getByType<com.android.build.gradle.BaseExtension>()
        if (android.namespace == null) {
            android.namespace = project.group.toString()
        }
    }

    // 2. Asignamos la versión de Kotlin dinámicamente
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        // Ponemos aquí los nombres de todos los plugins que lloren por la versión 1.8
        val pluginsViejos = listOf("usb_printer", "thermal_printer", "blue_thermal_printer", "mobile_scanner", "network_info_plus")
        
        // Si el nombre del proyecto está en la lista de arriba, usa 1.8
        if (pluginsViejos.any { project.name.contains(it) }) {
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_1_8)
            }
        } else {
            // Para los modernos (como shared_preferences), usa 17
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }
}