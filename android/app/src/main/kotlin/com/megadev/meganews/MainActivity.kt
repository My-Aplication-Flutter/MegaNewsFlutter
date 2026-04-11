package com.megadev.meganews

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {

    private val CHANNEL = "com.example.newsapp/google_translate"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->

                if (call.method == "openGoogleTranslate") {

                    val text = call.argument<String>("text")

                    if (text.isNullOrBlank()) {
                        result.error("EMPTY_TEXT", "Texte vide", null)
                        return@setMethodCallHandler
                    }

                    try {
                        ////////////////////////////////////////////////////////////
                        /// 🔥 TRY GOOGLE TRANSLATE APP
                        ////////////////////////////////////////////////////////////
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                            setPackage("com.google.android.apps.translate")
                        }

                        startActivity(intent)
                        result.success("OPENED_APP")

                    } catch (e: Exception) {

                        ////////////////////////////////////////////////////////////
                        /// 🔥 FALLBACK WEB
                        ////////////////////////////////////////////////////////////
                        try {
                            val uri = Uri.parse(
                                "https://translate.google.com/?sl=auto&tl=fr&text=${Uri.encode(text)}"
                            )

                            val webIntent = Intent(Intent.ACTION_VIEW, uri)
                            startActivity(webIntent)

                            result.success("OPENED_WEB")

                        } catch (ex: Exception) {
                            result.error("ERROR", ex.message, null)
                        }
                    }

                } else {
                    result.notImplemented()
                }
            }
    }
}