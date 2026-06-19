import 'package:flutter/material.dart';

class CentreAideScreen extends StatelessWidget {
  const CentreAideScreen({super.key});

  static const Color _primaryColor = Color(0xFF2196F3);
  static const Color _backgroundColor = Color(0xFFF4F7FB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Centre d\'aide',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          const Text(
            'Questions fréquentes (FAQ)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 16),
          _buildFaqItem(
            'Comment ajouter un produit ?',
            'Allez dans "Gérer mes produits" puis cliquez sur le bouton "+" pour ajouter un nouveau produit à votre catalogue.',
          ),
          _buildFaqItem(
            'Comment retirer mon argent ?',
            'Accédez à "Portefeuille" ou "Méthodes de retrait" pour configurer votre moyen de paiement et demander un virement.',
          ),
          _buildFaqItem(
            'Comment contacter un client ?',
            'Vous pouvez utiliser la messagerie intégrée pour discuter avec vos clients concernant leurs commandes.',
          ),
          const SizedBox(height: 32),
          const Text(
            'Contactez-nous',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 16),
          _buildContactCard(Icons.email, 'Email', 'support@godeliver.com'),
          const SizedBox(height: 12),
          _buildContactCard(Icons.phone, 'Téléphone', '+225 01 02 03 04 05'),
        ],
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(
            question,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _textDark,
              fontSize: 14,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                bottom: 16.0,
              ),
              child: Text(
                answer,
                style: const TextStyle(color: _textGrey, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(IconData icon, String title, String detail) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: _primaryColor, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: _textDark,
          ),
        ),
        subtitle: Text(
          detail,
          style: const TextStyle(fontSize: 13, color: _textGrey),
        ),
      ),
    );
  }
}
