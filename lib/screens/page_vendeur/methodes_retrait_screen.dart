import 'package:flutter/material.dart';

class MethodesRetraitScreen extends StatefulWidget {
  const MethodesRetraitScreen({super.key});

  @override
  State<MethodesRetraitScreen> createState() => _MethodesRetraitScreenState();
}

class _MethodesRetraitScreenState extends State<MethodesRetraitScreen> {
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
          'Méthodes de retrait',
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
          _buildMethodCard(
            icon: Icons.account_balance,
            title: 'Compte bancaire',
            subtitle: '**** **** **** 1234',
            isActive: true,
          ),
          const SizedBox(height: 16),
          _buildMethodCard(
            icon: Icons.phone_android,
            title: 'Mobile Money',
            subtitle: '+225 0102030405',
            isActive: false,
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ajout de méthode prochainement disponible'),
                ),
              );
            },
            icon: const Icon(Icons.add, color: _primaryColor),
            label: const Text(
              'Ajouter une méthode',
              style: TextStyle(color: _primaryColor),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: _primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isActive ? Border.all(color: _primaryColor, width: 2) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _primaryColor),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, color: _textDark),
        ),
        subtitle: Text(subtitle, style: const TextStyle(color: _textGrey)),
        trailing: isActive
            ? const Icon(Icons.check_circle, color: _primaryColor)
            : const Icon(Icons.radio_button_unchecked, color: _textGrey),
      ),
    );
  }
}
