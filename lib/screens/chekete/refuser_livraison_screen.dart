import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'livraison_screen.dart';

class RefuserLivraisonScreen extends StatefulWidget {
  final Livraison livraison;

  const RefuserLivraisonScreen({super.key, required this.livraison});

  @override
  State<RefuserLivraisonScreen> createState() => _RefuserLivraisonScreenState();
}

class _RefuserLivraisonScreenState extends State<RefuserLivraisonScreen> {
  String? _selectedReason;
  bool _isRefusing = false;

  final List<Map<String, dynamic>> _reasons = [
    {"icon": Icons.location_off, "label": "Distance trop grande"},
    {"icon": Icons.car_repair, "label": "Problème de véhicule"},
    {"icon": Icons.money_off, "label": "Montant trop faible"},
    {"icon": Icons.timer_off, "label": "Temps estimé trop long"},
    {"icon": Icons.more_horiz, "label": "Autre raison"},
  ];

  void _onConfirmRefusal() async {
    if (_selectedReason == null) return;

    HapticFeedback.heavyImpact();
    setState(() {
      _isRefusing = true;
    });

    // Simulate API delay
    await Future.delayed(const Duration(seconds: 1));

    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: const Text(
          "Refuser la livraison",
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Alert Box
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFEF4444,
                              ).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.info_outline,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Text(
                              "Le refus répété de livraisons peut impacter votre taux d'acceptation.",
                              style: TextStyle(
                                color: Color(0xFF991B1B),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    const Text(
                      "Pourquoi refusez-vous ?",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Aidez-nous à améliorer les propositions de livraison.",
                      style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 24),

                    // Reasons List
                    ..._reasons
                        .map((reason) => _buildReasonCard(reason))
                        .toList(),
                  ],
                ),
              ),
            ),

            // Bottom Button
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _selectedReason == null ? 0.5 : 1.0,
                child: ElevatedButton(
                  onPressed: _selectedReason == null || _isRefusing
                      ? null
                      : _onConfirmRefusal,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 60),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: _selectedReason == null ? 0 : 8,
                    shadowColor: const Color(0xFFEF4444).withValues(alpha: 0.5),
                  ),
                  child: _isRefusing
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Confirmer le refus",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReasonCard(Map<String, dynamic> reason) {
    final isSelected = _selectedReason == reason["label"];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() {
            _selectedReason = reason["label"];
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFEF2F2) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFEF4444)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                reason["icon"],
                color: isSelected
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF64748B),
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  reason["label"],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isSelected
                        ? const Color(0xFF991B1B)
                        : const Color(0xFF1E293B),
                  ),
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFEF4444)
                        : const Color(0xFFCBD5E1),
                    width: 2,
                  ),
                  color: isSelected
                      ? const Color(0xFFEF4444)
                      : Colors.transparent,
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
