import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Backend/notification_model.dart';
import '../Backend/notification_repository.dart';
import '../services/notification_service.dart';
import 'page_acheteur/mes_commandes_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color _primary = Color(0xFF2196F3);
  static const Color _surface = Color(0xFFF4F7FB);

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

  @override
  Widget build(BuildContext context) {
    if (_userId == null)
      return const Scaffold(
        body: Center(child: Text('Connectez-vous pour voir vos notifications')),
      );

    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifications',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_nonLues > 0)
              Text(
                '$_nonLues non lue${_nonLues > 1 ? "s" : ""}',
                style: const TextStyle(color: _primary, fontSize: 12),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await _service.toutMarquerLu();
              _charger();
            },
            child: const Text(
              'Tout lire',
              style: TextStyle(color: _primary, fontSize: 13),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _service.ecouterMesNotifications(),
        builder: (context, snap) {
          if (snap.hasData) _notifications = snap.data!;
          if (_loading) return const Center(child: CircularProgressIndicator());
          if (_notifications.isEmpty) return _buildVide();
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _notifications.length,
            itemBuilder: (_, i) => _buildCarte(_notifications[i]),
          );
        },
      ),
    );
  }

  Widget _buildCarte(NotificationModel n) {
    final couleurs = {
      NotifType.commandeAcceptee: const Color(0xFF00C853),
      NotifType.commandeRefusee: Colors.red,
      NotifType.livraisonEnRoute: const Color(0xFF00BFA5),
      NotifType.livraisonLivree: const Color(0xFF00C853),
      NotifType.nouvelleDemande: _primary,
      NotifType.demandeAnnulee: Colors.red,
      NotifType.nouvelleCommande: const Color(0xFF9C27B0),
      NotifType.commandePayee: const Color(0xFF00C853),
      NotifType.messageAdmin: const Color(0xFFFF6F00),
      NotifType.nouveauMessage: _primary,
      NotifType.bienvenue: const Color(0xFF00C853),
      NotifType.motDePasseModifie: const Color(0xFF607D8B),
    };
    final icones = {
      NotifType.commandeAcceptee: Icons.check_circle_outline,
      NotifType.commandeRefusee: Icons.cancel_outlined,
      NotifType.livraisonEnRoute: Icons.directions_bike,
      NotifType.livraisonLivree: Icons.home_outlined,
      NotifType.nouvelleDemande: Icons.delivery_dining,
      NotifType.demandeAnnulee: Icons.cancel_outlined,
      NotifType.nouvelleCommande: Icons.shopping_cart_outlined,
      NotifType.commandePayee: Icons.payments_outlined,
      NotifType.messageAdmin: Icons.campaign_outlined,
      NotifType.nouveauMessage: Icons.chat_bubble_outline,
      NotifType.bienvenue: Icons.celebration_outlined,
      NotifType.motDePasseModifie: Icons.lock_outline,
    };
    final couleur = couleurs[n.type] ?? _primary;
    final icone = icones[n.type] ?? Icons.notifications_outlined;

    return Dismissible(
      key: Key(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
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
          if (mounted && n.referenceId != null && n.referenceId!.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MesCommandesScreen()),
            );
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: n.lue ? Colors.white : const Color(0xFFE8F4FD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: n.lue
                  ? Colors.grey.shade200
                  : _primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icone, color: couleur, size: 22),
              ),
              const SizedBox(width: 12),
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
                              fontSize: 13,
                              fontWeight: n.lue
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                              color: Colors.black87,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!n.lue)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.corps,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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

  String _formatDate(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'À l instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'Hier';
    return 'Il y a ${diff.inDays} jours';
  }

  Widget _buildVide() => Center(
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
        const SizedBox(height: 8),
        Text(
          'Vous êtes à jour ! Vos notifications apparaîtront ici en temps réel.',
          style: TextStyle(fontSize: 13, color: Colors.grey[400]),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () async {
            if (_userId == null) return;
            await NotificationRepository.envoyer(
              userId: _userId!,
              titre: 'Notification de test GoDeliver 🚀',
              corps: 'Le système de notifications fonctionne parfaitement en temps réel !',
              type: NotifType.nouveauMessage,
            );
          },
          icon: const Icon(Icons.send_rounded, size: 16, color: _primary),
          label: const Text(
            'Envoyer une notification de test',
            style: TextStyle(color: _primary, fontWeight: FontWeight.bold),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: _primary),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
      ],
    ),
  );
}
