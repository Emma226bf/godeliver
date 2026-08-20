import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// SERVICE DE PAIEMENT CINETPAY (ORANGE MONEY, MOOV MONEY, WAVE, CARTE VISA/MC)
/// ─────────────────────────────────────────────────────────────────────────────
class CinetPayService {
  // ── Mode Test / Sandbox Toggle ──────────────────────────────────────────────
  // Passer 'isTestMode = false' et remplacer avec vos vraies clés CinetPay en Prod.
  static bool isTestMode = true;

  // 🔑 Clés de Test CinetPay (Sandbox)
  static const String _testApiKey = '497210660601d368e7d2d34.40209633';
  static const String _testSiteId = '443729';

  // 🔑 Clés de Production CinetPay (À remplir quand vous aurez votre compte Pro)
  static const String _prodApiKey = 'VOTRE_API_KEY_PRODUCTION';
  static const String _prodSiteId = 'VOTRE_SITE_ID_PRODUCTION';

  // Getter dynamique des clés selon l'environnement
  static String get apiKey => isTestMode ? _testApiKey : _prodApiKey;
  static String get siteId => isTestMode ? _testSiteId : _prodSiteId;

  static const String baseUrl = 'https://api-checkout.cinetpay.com/v2/payment';

  /// Initialise un paiement CinetPay et retourne l'URL de paiement ou redirige l'utilisateur
  static Future<Map<String, dynamic>> initierPaiement({
    required String transactionId,
    required double montant,
    required String designation,
    required String clientNom,
    required String clientPrenom,
    required String clientPhone,
    required String clientEmail,
    String devise = 'XOF', // XOF pour FCFA (UEMOA)
  }) async {
    try {
      final body = {
        'apikey': apiKey,
        'site_id': siteId,
        'transaction_id': transactionId,
        'amount': montant.toInt(),
        'currency': devise,
        'alternative_currency': '',
        'description': designation,
        'customer_id': clientPhone.replaceAll(RegExp(r'[^0-9]'), ''),
        'customer_name': clientNom.isEmpty ? 'Client' : clientNom,
        'customer_surname': clientPrenom.isEmpty ? 'GoDeliver' : clientPrenom,
        'customer_email': clientEmail.isEmpty ? 'client@godeliver.com' : clientEmail,
        'customer_phone_number': clientPhone,
        'customer_address': 'Ouagadougou',
        'customer_city': 'Ouagadougou',
        'customer_country': 'BF', // BF = Burkina Faso, CI = Côte d'Ivoire
        'notify_url': 'https://heggnetpnzlwsujxijnj.supabase.co/functions/v1/cinetpay-webhook',
        'return_url': 'https://godeliver.app/payment-success',
        'channels': 'ALL', // Orange Money, Moov, Wave, Carte Bancaire
      };

      debugPrint('🚀 Initiation paiement CinetPay (Mode Test: $isTestMode) : $transactionId');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      debugPrint('📥 Réponse CinetPay : $data');

      final code = data['code']?.toString();
      if (code == '201' && data['data'] != null) {
        final paymentUrl = data['data']['payment_url'] as String?;
        final paymentToken = data['data']['payment_token'] as String?;

        if (paymentUrl != null && paymentUrl.isNotEmpty) {
          // Lancer l'URL de paiement sur mobile/web
          final uri = Uri.parse(paymentUrl);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }

          return {
            'success': true,
            'payment_url': paymentUrl,
            'payment_token': paymentToken,
            'message': 'Lien de paiement généré avec succès',
          };
        }
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Erreur lors de l\'initialisation du paiement CinetPay',
      };
    } catch (e) {
      debugPrint('❌ Erreur CinetPayInit: $e');
      return {
        'success': false,
        'message': 'Impossible d\'initialiser le paiement: $e',
      };
    }
  }

  /// Vérifie le statut d'une transaction CinetPay par son ID
  static Future<Map<String, dynamic>> verifierStatutPaiement({
    required String transactionId,
  }) async {
    try {
      final body = {
        'apikey': apiKey,
        'site_id': siteId,
        'transaction_id': transactionId,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/check'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      debugPrint('🔍 Vérification CinetPay ($transactionId): $data');

      final code = data['code']?.toString();
      final status = data['data']?['status']?.toString();

      if (code == '00' && status == 'ACCEPTED') {
        return {
          'success': true,
          'status': 'ACCEPTED',
          'amount': data['data']['amount'],
          'operator_id': data['data']['operator_id'],
          'payment_method': data['data']['payment_method'],
        };
      }

      return {
        'success': false,
        'status': status ?? 'REFUSED',
        'message': data['message'] ?? 'Paiement non accepté',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur vérification: $e',
      };
    }
  }
}
