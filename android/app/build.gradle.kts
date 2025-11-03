plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:34.3.0"))
}

android {
    namespace = "com.example.vox_arcanum"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    // A CORREÇÃO ESTÁ AQUI DENTRO
    signingConfigs {
        getByName("debug") {
            // O Gradle já cria uma configuração de assinatura "debug" por padrão.
            // Aqui você pode adicionar configurações específicas se precisar,
            // como storeFile, storePassword, etc.
            // Para o build de debug padrão, deixá-lo vazio está correto.
        }
    }

    defaultConfig {
        applicationId = "com.example.vox_arcanum"
        minSdk = flutter.minSdkVersion
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        release {
            // Na linha abaixo, garantimos que o build de release use a
            // configuração de assinatura "debug".
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
