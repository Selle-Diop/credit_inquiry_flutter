package com.example.credit_inquiry_flutter

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.telephony.TelephonyManager
import android.telephony.SubscriptionManager
import android.telephony.SubscriptionInfo
import androidx.core.app.ActivityCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class SimInfoPlugin: FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "sim_info")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getOperatorName" -> {
                result.success(getOperatorName())
            }
            "getPhoneNumber" -> {
                result.success(getPhoneNumber())
            }
            "getSimOperator" -> {
                result.success(getSimOperator())
            }
            "getNetworkOperator" -> {
                result.success(getNetworkOperator())
            }
            "getSimBalance" -> {
                result.success(getSimBalance())
            }
            "getSimValidity" -> {
                result.success(getSimValidity())
            }
            "getLastRecharge" -> {
                result.success(getLastRecharge())
            }
            "sendUssdCode" -> {
                val code = call.argument<String>("code")
                if (code != null) {
                    sendUssdCode(code, result)
                } else {
                    result.error("INVALID_ARGUMENT", "Code USSD requis", null)
                }
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun hasPermission(permission: String): Boolean {
        return ActivityCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED
    }

    private fun getOperatorName(): String? {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) {
            return null
        }

        return try {
            val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val operatorName = telephonyManager.networkOperatorName
            
            // Vérifier si c'est Orange
            when {
                operatorName?.contains("Orange", ignoreCase = true) == true -> operatorName
                operatorName?.contains("Sonatel", ignoreCase = true) == true -> "Orange Sénégal"
                else -> operatorName ?: "Opérateur inconnu"
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun getPhoneNumber(): String? {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) {
            return null
        }

        return try {
            val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val phoneNumber = telephonyManager.line1Number
            
            // Formater le numéro pour le Sénégal si nécessaire
            if (phoneNumber?.isNotEmpty() == true) {
                when {
                    phoneNumber.startsWith("+221") -> phoneNumber
                    phoneNumber.startsWith("221") -> "+$phoneNumber"
                    phoneNumber.startsWith("7") && phoneNumber.length == 9 -> "+221$phoneNumber"
                    else -> phoneNumber
                }
            } else {
                null
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun getSimOperator(): String? {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) {
            return null
        }

        return try {
            val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val simOperator = telephonyManager.simOperatorName
            
            when {
                simOperator?.contains("Orange", ignoreCase = true) == true -> simOperator
                simOperator?.contains("Sonatel", ignoreCase = true) == true -> "Orange Sénégal"
                else -> simOperator ?: "Opérateur SIM inconnu"
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun getNetworkOperator(): String? {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) {
            return null
        }

        return try {
            val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            telephonyManager.networkOperatorName
        } catch (e: Exception) {
            null
        }
    }

    private fun getSimBalance(): String? {
        // Note: La récupération du solde SIM nécessite des APIs spécifiques à l'opérateur
        // Pour Orange Sénégal, nous devons utiliser des méthodes spécifiques
        return try {
            // Essayer de récupérer les informations de subscription
            if (hasPermission(Manifest.permission.READ_PHONE_STATE)) {
                val subscriptionManager = context.getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
                val activeSubscriptions = subscriptionManager?.activeSubscriptionInfoList
                
                activeSubscriptions?.forEach { subscription ->
                    if (subscription.displayName?.contains("Orange", ignoreCase = true) == true ||
                        subscription.carrierName?.contains("Orange", ignoreCase = true) == true) {
                        // Pour Orange, le solde n'est pas directement accessible via l'API Android
                        // Il faut utiliser des codes USSD ou des APIs spécifiques
                        return "Solde non disponible via API - Utilisez *123#"
                    }
                }
            }
            null
        } catch (e: Exception) {
            null
        }
    }

    private fun getSimValidity(): String? {
        // La validité du crédit n'est généralement pas accessible via les APIs Android standard
        // Elle doit être récupérée via USSD ou APIs spécifiques à l'opérateur
        return null
    }

    private fun getLastRecharge(): String? {
        // Les informations de dernière recharge ne sont pas accessibles via les APIs Android standard
        // Elles doivent être récupérées via USSD ou APIs spécifiques à l'opérateur
        return null
    }

    private fun sendUssdCode(code: String, result: Result) {
        // L'envoi de codes USSD nécessite des permissions système spéciales
        // et n'est pas possible avec les APIs publiques Android pour des raisons de sécurité
        
        if (!hasPermission(Manifest.permission.CALL_PHONE)) {
            result.error("PERMISSION_DENIED", "Permission CALL_PHONE requise", null)
            return
        }

        try {
            // Note: L'envoi automatique de codes USSD n'est pas possible avec les APIs publiques
            // pour des raisons de sécurité. L'utilisateur doit manuellement composer le code.
            
            when (code) {
                "*123#", "#123#" -> {
                    // Pour Orange Sénégal, nous pouvons fournir des informations sur le code
                    val response = """
                        Code USSD Orange détecté: $code
                        
                        Pour obtenir votre solde réel:
                        1. Composez manuellement *123# sur votre téléphone
                        2. Ou utilisez l'application Orange Money
                        3. Ou consultez votre dernière recharge
                        
                        Note: L'envoi automatique de codes USSD n'est pas autorisé par Android pour des raisons de sécurité.
                    """.trimIndent()
                    
                    result.success(response)
                }
                else -> {
                    result.success("Code USSD non reconnu: $code")
                }
            }
        } catch (e: Exception) {
            result.error("USSD_ERROR", "Erreur lors de l'envoi du code USSD: ${e.message}", null)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
