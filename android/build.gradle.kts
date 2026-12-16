allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir = file("C:/temp/medialert_senior_build")
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val subName = project.name
    project.layout.buildDirectory.set(file("C:/temp/medialert_senior_build/$subName"))
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
