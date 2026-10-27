import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Backend/notification_model.dart';
import '../../Backend/notification_repository.dart';
import '../../services/notification_service.dart';

class NotificationVendeurScreen extends StatefulWidget {
  const NotificationVendeurScreen({super.key});
  @override
  State<NotificationVendeurScreen> createState() =>
      _NotificationVendeurScreenState();
}

class _NotificationVendeurScreenState extends State<NotificationVendeurScreen> {
  final _service = NotificationService();
  List<NotificationModel> _notifications = [];
  bool _loading = true;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = Supabase.instance.client.auth.currentUser?.id;
    _charger();
  }

  Future<void> _charger() async {
    if (_userId == null) {
      setState(() => _loading = false);
      return;
    }
    final data = await NotificationRepository.fetchNotifications(_userId!);
    if (mounted)
      setState(() {
        _notifications = data;
        _loading = false;
      });
  }

  int get _nonLues => _notifications.where((n) => !n.lue).length;

  String _formatDate(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'À l instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'Hier';
    return 'Il y a ${diff.inDays} jours';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFEDF6FB),
              Color(0xFFE8F5F0),
              Color(0xFFF7FBFF),
              Color(0xFFEAF7F0),
            ],
            stops: [0.0, 0.35, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Color(0xFF1A1A2E),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'NOTIFICATIONS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A2E),
                              letterSpacing: 1.2,
                            ),
                          ),
                          if (_nonLues > 0)
                            Text(
                              '$_nonLues non lue${_nonLues > 1 ? "s" : ""}',
                              style: const TextStyle(
                                color: Color(0xFF2196F3),
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await _service.toutMarquerLu();
                        _charger();
                      },
                      child: const Text(
                        'Tout lire',
                        style: TextStyle(
                          color: Color(0xFF2196F3),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<NotificationModel>>(
                  stream: _service.ecouterMesNotifications(),
                  builder: (context, snap) {
                    if (snap.hasData) _notifications = snap.data!;
                    if (_loading)
                      return const Center(child: CircularProgressIndicator());
                    if (_notifications.isEmpty)
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.notifications_none_outlined,
                              size: 64,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Aucune notification',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      );
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _notifications.length,
                      itemBuilder: (_, i) => _buildCarte(_notifications[i]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCarte(NotificationModel n) {
    final couleurs = {
      NotifType.nouvelleCommande: const Color(0xFF9C27B0),
      NotifType.commandePayee: const Color(0xFF00C853),
      NotifType.messageAdmin: const Color(0xFFFF6F00),
      NotifType.nouveauMessage: const Color(0xFF2196F3),
      NotifType.bienvenue: const Color(0xFF00C853),
      NotifType.motDePasseModifie: const Color(0xFF607D8B),
    };
    final icones = {
      NotifType.nouvelleCommande: Icons.shopping_cart_outlined,
      NotifType.commandePayee: Icons.payments_outlined,
      NotifType.messageAdmin: Icons.campaign_outlined,
      NotifType.nouveauMessage: Icons.chat_bubble_outline,
      NotifType.bienvenue: Icons.celebration_outlined,
      NotifType.motDePasseModifie: Icons.lock_outline,
    };
    final couleur = couleurs[n.type] ?? const Color(0xFF2196F3);
    final icone = icones[n.type] ?? Icons.notifications_outlined;

    return Dismissible(
      key: Key(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 24),
      ),
      onDismissed: (_) async {
        await _service.supprimer(n.id);
        setState(() => _notifications.removeWhere((x) => x.id == n.id));
      },
      child: GestureDetector(
        onTap: () async {
          if (!n.lue) {
            await _service.marquerLue(n.id);
            setState(() {
              final idx = _notifications.indexWhere((x) => x.id == n.id);
              if (idx != -1) _notifications[idx] = n.copyWith(lue: true);
            });
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: n.lue
                ? Colors.white.withValues(alpha: 0.9)
                : const Color(0xFFE8F4FD),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: n.lue
                  ? Colors.transparent
                  : const Color(0xFF2196F3).withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icone, color: couleur, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            n.titre,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: n.lue
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                              color: const Color(0xFF1A1A2E),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!n.lue)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2196F3),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.corps,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDate(n.createdAt),
                      style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
