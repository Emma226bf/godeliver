import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';

// ─── INTERFACE CLIENT (REÇOIT LE CODE) ───────────────────────────────────

class ClientCodeScreen extends StatelessWidget {
  final String code;
  const ClientCodeScreen({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const SizedBox(height: 40),
                        // Header
                        const Icon(
                          Icons.verified_user_rounded,
                          color: Color(0xFF38BDF8),
                          size: 60,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Livraison en cours',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Votre code de confirmation est prêt',
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),

                        const Spacer(),

                        // Code Card (Glassmorphism)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 30),
                          padding: const EdgeInsets.symmetric(
                            vertical: 40,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'CODE DE CONFIRMATION',
                                style: TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2,
                                ),
                              ),
                              const SizedBox(height: 30),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: code
                                    .split('')
                                    .map((char) => _buildCodeDigit(char))
                                    .toList(),
                              ),
                              const SizedBox(height: 30),
                              const Text(
                                'Donnez ce code au livreur uniquement\nune fois votre colis reçu.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Share Button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Code copié !')),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded),
                            label: const Text('COPIER LE CODE'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF38BDF8),
                              foregroundColor: const Color(0xFF0F172A),
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Retour',
                            style: TextStyle(color: Colors.white60),
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCodeDigit(String digit) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: 45,
      height: 60,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Center(
        child: Text(
          digit,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// ─── INTERFACE LIVREUR (SAISIT LE CODE) ───────────────────────────────────

class LivreurCodeScreen extends StatefulWidget {
  final String codeAttendu;
  final VoidCallback onValidated;

  const LivreurCodeScreen({
    super.key,
    required this.codeAttendu,
    required this.onValidated,
  });

  @override
  State<LivreurCodeScreen> createState() => _LivreurCodeScreenState();
}

class _LivreurCodeScreenState extends State<LivreurCodeScreen> {
  // ── Longueur du code de confirmation ──
  // Corrigé : le code fourni après commande comporte 6 chiffres, pas 5.
  static const int _codeLength = 6;

  String _inputCode = '';
  bool _isError = false;

  void _onKeyPress(String value) {
    if (_inputCode.length < _codeLength) {
      setState(() {
        _inputCode += value;
        _isError = false;
      });

      if (_inputCode.length == _codeLength) {
        _verifyCode();
      }
    }
  }

  void _onDelete() {
    if (_inputCode.isNotEmpty) {
      setState(() {
        _inputCode = _inputCode.substring(0, _inputCode.length - 1);
        _isError = false;
      });
    }
  }

  void _verifyCode() {
    if (_inputCode == widget.codeAttendu) {
      // Success animation or logic
      widget.onValidated();
      _showSuccessDialog();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _isError = true;
        _inputCode = '';
      });
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF10B981),
              size: 80,
            ),
            const SizedBox(height: 20),
            const Text(
              'Livraison Validée !',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Le code est correct. La livraison est maintenant terminée.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Pop dialog
                Navigator.pop(context); // Pop screen
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('CONTINUER'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    const Text(
                      'Confirmation Client',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Veuillez saisir le code à 6 chiffres\nfourni par le client.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 16),
                    ),
                    const SizedBox(height: 40),

                    // Input Display
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _codeLength,
                        (index) => _buildDigitBox(index),
                      ),
                    ),

                    if (_isError)
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Text(
                          'Code incorrect. Veuillez réessayer.',
                          style: TextStyle(
                            color: Colors.red.shade400,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    const Spacer(),

                    // Custom Numpad
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 30,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.03),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(40),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildNumRow(['1', '2', '3']),
                          _buildNumRow(['4', '5', '6']),
                          _buildNumRow(['7', '8', '9']),
                          _buildNumRow([null, '0', 'delete']),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDigitBox(int index) {
    bool hasValue = _inputCode.length > index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      width: 50,
      height: 65,
      decoration: BoxDecoration(
        color: _isError
            ? Colors.red.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _isError
              ? Colors.red.shade400
              : (hasValue
                    ? const Color(0xFF38BDF8)
                    : Colors.white.withValues(alpha: 0.1)),
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          hasValue ? _inputCode[index] : '',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildNumRow(List<String?> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: items.map((item) {
          if (item == null) return const SizedBox(width: 70);
          if (item == 'delete') {
            return IconButton(
              onPressed: _onDelete,
              icon: const Icon(
                Icons.backspace_rounded,
                color: Colors.white70,
                size: 28,
              ),
              constraints: const BoxConstraints(minWidth: 70, minHeight: 70),
            );
          }
          return InkWell(
            onTap: () => _onKeyPress(item),
            borderRadius: BorderRadius.circular(35),
            child: Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: Center(
                child: Text(
                  item,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
