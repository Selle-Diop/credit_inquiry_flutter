package com.example.credit_inquiry_flutter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Enregistrer le plugin SIM Info
        flutterEngine.plugins.add(SimInfoPlugin())
    }
}
