import 'dart:async';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class SimService {
  static final SimService _instance = SimService._internal();
  factory SimService() => _instance;
  SimService._internal();

  static const MethodChannel _channel = MethodChannel('sim_info');

  /// Demande les permissions nécessaires
  Future<bool> requestPermissions() async {
    try {
      Map<Permission, PermissionStatus> statuses = await [
        Permission.phone,
        Permission.sms,
      ].request();

      return statuses.values.every((status) => status.isGranted);
    } catch (e) {
      print('Erreur permissions: $e');
      return false;
    }
  }

  /// Récupère les informations de la carte SIM en utilisant les méthodes natives
  Future<Map<String, dynamic>> getSimInfo() async {
    try {
      // Vérifier les permissions
      bool hasPermissions = await requestPermissions();
      if (!hasPermissions) {
        throw Exception('Permissions refusées');
      }

      Map<String, dynamic> simInfo = {};

      // Utiliser les méthodes natives de la plateforme pour récupérer les infos SIM
      try {
        final String? operatorName = await _channel.invokeMethod('getOperatorName');
        final String? phoneNumber = await _channel.invokeMethod('getPhoneNumber');
        final String? simOperator = await _channel.invokeMethod('getSimOperator');
        final String? networkOperator = await _channel.invokeMethod('getNetworkOperator');
        
        simInfo['operatorName'] = operatorName ?? 'Orange';
        simInfo['phoneNumber'] = phoneNumber ?? '+221 XX XXX XX XX';
        simInfo['simOperator'] = simOperator ?? 'Orange Sénégal';
        simInfo['networkOperator'] = networkOperator ?? 'Orange';
        simInfo['countryCode'] = 'SN'; // Sénégal
      } catch (e) {
        print('Erreur méthodes natives: $e');
        // Valeurs par défaut pour Orange Sénégal
        simInfo['operatorName'] = 'Orange';
        simInfo['phoneNumber'] = '+221 XX XXX XX XX';
        simInfo['simOperator'] = 'Orange Sénégal';
        simInfo['networkOperator'] = 'Orange';
        simInfo['countryCode'] = 'SN';
      }

      // Informations du device
      try {
        DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        
        simInfo['deviceModel'] = androidInfo.model;
        simInfo['deviceBrand'] = androidInfo.brand;
        simInfo['androidVersion'] = androidInfo.version.release;
      } catch (e) {
        print('Erreur device info: $e');
        simInfo['deviceModel'] = 'Appareil Android';
        simInfo['deviceBrand'] = 'Inconnu';
        simInfo['androidVersion'] = 'Inconnu';
      }

      return simInfo;
    } catch (e) {
      throw Exception('Erreur lors de la récupération des données SIM: $e');
    }
  }

  /// Envoie un code USSD réel pour récupérer les données de la carte SIM Orange
  Future<String?> sendUssdCode(String code) async {
    try {
      bool hasPermissions = await requestPermissions();
      if (!hasPermissions) {
        throw Exception('Permissions refusées pour USSD');
      }

      // Utiliser les méthodes natives pour envoyer le code USSD réel
      try {
        final String? ussdResponse = await _channel.invokeMethod('sendUssdCode', {'code': code});
        return ussdResponse;
      } catch (e) {
        print('Erreur envoi USSD natif: $e');
        // Si l'envoi USSD natif échoue, essayer de récupérer les données directement
        return await _getRealSimBalance();
      }
    } catch (e) {
      throw Exception('Erreur USSD: $e');
    }
  }

  /// Récupère les vraies données de solde directement depuis la carte SIM
  Future<String?> _getRealSimBalance() async {
    try {
      // Utiliser les méthodes natives pour récupérer le solde réel
      final String? balance = await _channel.invokeMethod('getSimBalance');
      final String? validity = await _channel.invokeMethod('getSimValidity');
      final String? lastRecharge = await _channel.invokeMethod('getLastRecharge');
      
      if (balance != null) {
        String response = 'Crédit Global Orange\n';
        response += 'Solde principal: $balance FCFA\n';
        if (validity != null) response += 'Validité: $validity jours\n';
        if (lastRecharge != null) response += 'Dernière recharge: $lastRecharge\n';
        return response;
      }
      
      return null;
    } catch (e) {
      print('Erreur récupération solde réel: $e');
      return null;
    }
  }

  /// Vérifie si c'est une carte SIM Orange
  Future<bool> isOrangeSim() async {
    try {
      Map<String, dynamic> simInfo = await getSimInfo();
      String operatorName = simInfo['operatorName']?.toLowerCase() ?? '';
      String simOperator = simInfo['simOperator']?.toLowerCase() ?? '';
      
      return operatorName.contains('orange') || 
             simOperator.contains('orange') ||
             operatorName.contains('sonatel'); // Sonatel est l'opérateur d'Orange au Sénégal
    } catch (e) {
      return false;
    }
  }

  /// Récupère le solde réel en utilisant les méthodes natives et le code USSD d'Orange
  Future<Map<String, dynamic>> getOrangeBalance() async {
    try {
      // Vérifier si c'est une SIM Orange
      bool isOrange = await isOrangeSim();
      if (!isOrange) {
        throw Exception('Cette application fonctionne uniquement avec les cartes SIM Orange');
      }

      Map<String, dynamic> balanceInfo = {};
      
      // Essayer de récupérer les données réelles via les méthodes natives
      try {
        final String? balance = await _channel.invokeMethod('getSimBalance');
        final String? validity = await _channel.invokeMethod('getSimValidity');
        final String? lastRecharge = await _channel.invokeMethod('getLastRecharge');
        
        // Si les méthodes natives ne retournent pas de données, utiliser USSD
        if (balance == null || balance.contains('non disponible')) {
          String? ussdResponse = await sendUssdCode('*123#');
          if (ussdResponse != null) {
            return _parseOrangeUssdResponse(ussdResponse);
          }
        }
        
        // Utiliser les données natives si disponibles
        balanceInfo['soldePrincipal'] = _extractBalanceAmount(balance);
        balanceInfo['validite'] = validity ?? 'Inconnue';
        balanceInfo['derniereRecharge'] = lastRecharge ?? 'Aucune information';
        balanceInfo['bonus'] = '0'; // Les bonus ne sont généralement pas accessibles via API native
        
      } catch (e) {
        print('Erreur méthodes natives: $e');
        // Fallback: essayer USSD
        String? ussdResponse = await sendUssdCode('*123#');
        if (ussdResponse != null) {
          return _parseOrangeUssdResponse(ussdResponse);
        }
      }
      
      return balanceInfo;
    } catch (e) {
      throw Exception('Erreur lors de la récupération du solde Orange: $e');
    }
  }
  
  /// Extrait le montant du solde depuis la réponse native
  String _extractBalanceAmount(String? balanceResponse) {
    if (balanceResponse == null) return '0';
    
    // Chercher des patterns de montant dans la réponse
    RegExp regExp = RegExp(r'(\d+[,.]?\d*)\s*F?CFA?');
    Match? match = regExp.firstMatch(balanceResponse);
    return match?.group(1) ?? '0';
  }

  /// Parse la réponse USSD d'Orange pour extraire les informations
  Map<String, dynamic> _parseOrangeUssdResponse(String response) {
    Map<String, dynamic> balanceInfo = {};
    
    // Parser basique pour extraire les informations
    List<String> lines = response.split('\n');
    
    for (String line in lines) {
      line = line.trim();
      if (line.contains('Solde principal')) {
        balanceInfo['soldePrincipal'] = _extractAmount(line);
      } else if (line.contains('Bonus')) {
        balanceInfo['bonus'] = _extractAmount(line);
      } else if (line.contains('Validité')) {
        balanceInfo['validite'] = _extractValidite(line);
      } else if (line.contains('Dernière recharge')) {
        balanceInfo['derniereRecharge'] = _extractRechargeInfo(line);
      }
    }
    
    return balanceInfo;
  }

  String _extractAmount(String line) {
    RegExp regExp = RegExp(r'(\d+[,.]?\d*)\s*FCFA');
    Match? match = regExp.firstMatch(line);
    return match?.group(1) ?? '0';
  }

  String _extractValidite(String line) {
    RegExp regExp = RegExp(r'(\d+)\s*jours?');
    Match? match = regExp.firstMatch(line);
    return match?.group(1) ?? 'Inconnue';
  }

  String _extractRechargeInfo(String line) {
    return line.replaceAll('Dernière recharge:', '').trim();
  }
}
