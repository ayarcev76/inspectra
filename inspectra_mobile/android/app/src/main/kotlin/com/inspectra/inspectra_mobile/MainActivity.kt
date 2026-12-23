package com.inspectra.inspectra_mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.spec.ECGenParameterSpec

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.inspectra.inspectra_mobile/biometric"
    private val keyAlias = "inspectra_biometric_key"
    private val pushChannelId = "inspectra_notifications"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createPushNotificationChannel()
    }

    // Канал уведомлений по умолчанию для FCM (Android 8+), чтобы push
    // приходили в канал «Уведомления Inspectra», а не в системный fallback.
    private fun createPushNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(pushChannelId) != null) return
        val channel = NotificationChannel(
            pushChannelId,
            "Уведомления Inspectra",
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "Push-уведомления об инспекциях и событиях"
        }
        manager.createNotificationChannel(channel)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "isSupported" -> result.success(
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M
                        )

                        "getOrCreateKey" -> {
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                                result.error(
                                    "UNSUPPORTED",
                                    "Android Keystore требует Android 6.0+",
                                    null
                                )
                                return@setMethodCallHandler
                            }
                            val keyStore = loadKeyStore()
                            if (!keyStore.containsAlias(keyAlias)) {
                                generateKeyPair()
                            }
                            val certificate = keyStore.getCertificate(keyAlias)
                                ?: throw IllegalStateException("Ключ устройства не создан")
                            result.success(
                                Base64.encodeToString(
                                    certificate.publicKey.encoded,
                                    Base64.NO_WRAP
                                )
                            )
                        }

                        "sign" -> {
                            val payload = call.argument<String>("payload")
                                ?: throw IllegalArgumentException("Не передан payload")
                            val keyStore = loadKeyStore()
                            val privateKey = keyStore.getKey(keyAlias, null) as? PrivateKey
                                ?: throw IllegalStateException("Ключ устройства не найден")
                            val signer = Signature.getInstance("SHA256withECDSA")
                            signer.initSign(privateKey)
                            signer.update(payload.toByteArray(Charsets.UTF_8))
                            result.success(
                                Base64.encodeToString(signer.sign(), Base64.NO_WRAP)
                            )
                        }

                        "deleteKey" -> {
                            val keyStore = loadKeyStore()
                            if (keyStore.containsAlias(keyAlias)) {
                                keyStore.deleteEntry(keyAlias)
                            }
                            result.success(null)
                        }

                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("BIOMETRIC_KEY_ERROR", e.message, null)
                }
            }
    }

    private fun loadKeyStore(): KeyStore {
        val keyStore = KeyStore.getInstance("AndroidKeyStore")
        keyStore.load(null)
        return keyStore
    }

    private fun generateKeyPair() {
        val generator = KeyPairGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_EC,
            "AndroidKeyStore"
        )
        val builder = KeyGenParameterSpec.Builder(
            keyAlias,
            KeyProperties.PURPOSE_SIGN
        )
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setUserAuthenticationRequired(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setUserAuthenticationParameters(
                30,
                KeyProperties.AUTH_BIOMETRIC_STRONG
            )
        } else {
            @Suppress("DEPRECATION")
            builder.setUserAuthenticationValidityDurationSeconds(30)
        }
        generator.initialize(builder.build())
        generator.generateKeyPair()
    }
}
