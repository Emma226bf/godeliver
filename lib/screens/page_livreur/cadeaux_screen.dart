import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive_utils.dart';

// ── Models ───────────────────────────────────────────────────────────────────

enum NiveauLivreur {
  bronze('Bronze', Color(0xFFCD7F32), Icons.shield_outlined, 0, 49),
  argent('Argent', Color(0xFF78909C), Icons.workspace_premium, 50, 149),
  or('Or', Color(0xFFFFB300), Icons.military_tech, 150, 499),
  diamant('Diamant', Color(0xFF00BFA5), Icons.diamond_outlined, 500, 999999);

  final String nom;
  final Color couleur;
  final IconData icone;
  final int minLivraisons;
  final int maxLivraisons;

  const NiveauLivreur(this.nom, this.couleur, this.icone, this.minLivraisons, this.maxLivraisons);

  static NiveauLivreur getFromCount(int count) {
    if (count >= 500) return NiveauLivreur.diamant;
    if (count >= 150) return NiveauLivreur.or;
    if (count >= 50) return NiveauLivreur.argent;
    return NiveauLivreur.bronze;
  }
}

class Defi {
  final String id;
  final String titre;
  final String description;
  final String recompense;
  final int points;
  final int objectif;
  int progres;
  final IconData icon;
  final Color couleur;
  final Duration dureeRestante;
  bool reclame;

  Defi({
    required this.id,
    required this.titre,
    required this.description,
    required this.recompense,
    required this.points,
    required this.objectif,
    required this.progres,
    required this.icon,
    required this.couleur,
    required this.dureeRestante,
    this.reclame = false,
  });

  double get pourcentage => (progres / objectif).clamp(0.0, 1.0);
  bool get estFini => progres >= objectif;
}

class Coffre {
  final String id;
  final String nom;
  final int livraisonsRequises;
  final String recompenseMax;
  final Color couleur;
  final IconData icon;
  bool ouvert;

  Coffre({
    required this.id,
    required this.nom,
    required this.livraisonsRequises,
    required this.recompenseMax,
    required this.couleur,
    required this.icon,
    this.ouvert = false,
  });
}

class LivreurPodium {
  final int rang;
  final String nom;
  final int livraisons;
  final int points;

  LivreurPodium({
    required this.rang,
    required this.nom,
    required this.livraisons,
    required this.points,
  });
}

// ── Screen ───────────────────────────────────────────────────────────────────

class CadeauxScreen extends StatefulWidget {
  const CadeauxScreen({super.key});

  @override
  State<CadeauxScreen> createState() => _CadeauxScreenState();
}

class _CadeauxScreenState extends State<CadeauxScreen> with TickerProviderStateMixin {
  int _tabIndex = 0;
  int _totalLivraisons = 0; // Chargé dynamiquement depuis Supabase
  int _pointsAccumuled = 0;
  int _totalGainsFCFA = 0;
  bool _loading = true;

  late AnimationController _wheelController;
  late Animation<double> _wheelAnimation;
  double _currentWheelAngle = 0.0;
  bool _isSpinning = false;
  bool _canSpinWheel = true;

  Timer? _countdownTimer;
  Duration _remainingTimeToday = const Duration(hours: 4, minutes: 32, seconds: 15);

  final List<Defi> _defis = [
    Defi(
      id: 'd1',
      titre: 'Sprint du Jour',
      description: 'Effectue 5 livraisons aujourd\'hui avant la fin du temps imparti.',
      recompense: '+1 500 FCFA',
      points: 150,
      objectif: 5,
      progres: 0,
      icon: Icons.flash_on_rounded,
      couleur: const Color(0xFF2196F3),
      dureeRestante: const Duration(hours: 12),
    ),
    Defi(
      id: 'd2',
      titre: 'Marathon de la Semaine',
      description: 'Réalise 20 livraisons cette semaine avec une note minimale de 4.5.',
      recompense: '+4 000 FCFA',
      points: 400,
      objectif: 20,
      progres: 0,
      icon: Icons.emoji_events_rounded,
      couleur: const Color(0xFFFFB300),
      dureeRestante: const Duration(days: 3),
    ),
    Defi(
      id: 'd3',
      titre: 'Note 5 Étoiles',
      description: 'Reçois 3 avis 5 étoiles consécutifs de tes clients.',
      recompense: '+1 000 FCFA',
      points: 100,
      objectif: 3,
      progres: 0,
      icon: Icons.star_rounded,
      couleur: const Color(0xFF43A047),
      dureeRestante: const Duration(hours: 18),
      reclame: false,
    ),
    Defi(
      id: 'd4',
      titre: 'Ambassadeur GoDeliver',
      description: 'Parraine un nouveau livreur qui effectue sa 1ère livraison.',
      recompense: '+2 500 FCFA',
      points: 250,
      objectif: 1,
      progres: 0,
      icon: Icons.people_alt_rounded,
      couleur: const Color(0xFF7C4DFF),
      dureeRestante: const Duration(days: 12),
    ),
  ];

  final List<Coffre> _coffres = [
    Coffre(
      id: 'c1',
      nom: 'Coffre Débutant',
      livraisonsRequises: 10,
      recompenseMax: '1 000 FCFA',
      couleur: const Color(0xFF8D6E63),
      icon: Icons.card_giftcard,
      ouvert: false,
    ),
    Coffre(
      id: 'c2',
      nom: 'Coffre Bronze',
      livraisonsRequises: 25,
      recompenseMax: '2 500 FCFA',
      couleur: const Color(0xFFCD7F32),
      icon: Icons.inventory_2,
      ouvert: false,
    ),
    Coffre(
      id: 'c3',
      nom: 'Coffre Argent',
      livraisonsRequises: 50,
      recompenseMax: '5 000 FCFA',
      couleur: const Color(0xFF78909C),
      icon: Icons.token_outlined,
      ouvert: false,
    ),
    Coffre(
      id: 'c4',
      nom: 'Coffre Or',
      livraisonsRequises: 100,
      recompenseMax: '12 000 FCFA',
      couleur: const Color(0xFFFFB300),
      icon: Icons.workspace_premium,
      ouvert: false,
    ),
    Coffre(
      id: 'c5',
      nom: 'Coffre Diamant',
      livraisonsRequises: 250,
      recompenseMax: '30 000 FCFA',
      couleur: const Color(0xFF00BFA5),
      icon: Icons.diamond_outlined,
      ouvert: false,
    ),
    Coffre(
      id: 'c6',
      nom: 'Coffre Légendaire',
      livraisonsRequises: 500,
      recompenseMax: '75 000 FCFA',
      couleur: const Color(0xFF7C4DFF),
      icon: Icons.auto_awesome,
      ouvert: false,
    ),
  ];

  List<LivreurPodium> _classement = [];
  bool _loadingClassement = true;

  final List<String> _roueGainItems = [
    '500 FCFA',
    '100 PTS',
    '1 000 FCFA',
    '50 PTS',
    '2 000 FCFA',
    '200 PTS',
    '5 000 FCFA',
    'Rejoue !',
  ];

  final List<Color> _roueColors = [
    const Color(0xFF1565C0),
    const Color(0xFF00BFA5),
    const Color(0xFFFFB300),
    const Color(0xFF7C4DFF),
    const Color(0xFFE53935),
    const Color(0xFF43A047),
    const Color(0xFFFF6D00),
    const Color(0xFF2196F3),
  ];

  @override
  void initState() {
    super.initState();
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _loadUserStats();
    _chargerClassement();
    _startTimer();
  }

  @override
  void dispose() {
    _wheelController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _updateRemainingTimer() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final diff = midnight.difference(now);
    if (mounted) {
      setState(() {
        _remainingTimeToday = diff.isNegative ? Duration.zero : diff;
      });
    }
  }

  void _startTimer() {
    _updateRemainingTimer();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateRemainingTimer();
    });
  }

  Future<void> _loadUserStats() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day).toIso8601String();

      int deliveriesTodayCount = 0;

      if (user != null) {
        // Total livraisons historiques
        final resp = await SupabaseService.client
            .from('livraisons')
            .select('id')
            .eq('livreur_id', user.id)
            .or('statut.eq.termine,statut.eq.livre');

        final count = (resp as List).length;
        if (mounted) {
          setState(() {
            _totalLivraisons = count;
            _pointsAccumuled = count * 25;
          });
        }

        // Récupérer le cumul réel des gains et points réclamés
        try {
          final gainsResp = await SupabaseService.client
              .from('livreur_gains')
              .select('montant_fcfa, points_gagnes')
              .eq('livreur_id', user.id);

          if (gainsResp is List) {
            int totalGains = 0;
            int extraPoints = 0;
            for (final g in gainsResp) {
              totalGains += (g['montant_fcfa'] as num?)?.toInt() ?? 0;
              extraPoints += (g['points_gagnes'] as num?)?.toInt() ?? 0;
            }
            if (mounted) {
              setState(() {
                _totalGainsFCFA = totalGains;
                _pointsAccumuled = (count * 25) + extraPoints;
              });
            }
          }
        } catch (_) {}

        // Livraisons d'aujourd'hui uniquement
        try {
          final todayResp = await SupabaseService.client
              .from('livraisons')
              .select('id')
              .eq('livreur_id', user.id)
              .or('statut.eq.termine,statut.eq.livre')
              .gte('created_at', startOfToday);

          deliveriesTodayCount = (todayResp as List).length;
        } catch (_) {}
      }

      // Charger défis réels Supabase si la table existe
      final defisResp = await SupabaseService.client
          .from('defis')
          .select('*')
          .eq('actif', true);

      if (defisResp is List && defisResp.isNotEmpty) {
        final List<Defi> defisLoaded = [];
        for (final item in defisResp) {
          final reqObj = (item['objectif'] as num?)?.toInt() ?? 5;
          final defiId = item['id'] as String? ?? '';
          final createdAtStr = item['created_at'] as String? ?? startOfToday;

          // Livraisons faites depuis la création de ce défi
          int progress = 0;
          if (user != null) {
            try {
              final progressResp = await SupabaseService.client
                  .from('livraisons')
                  .select('id')
                  .eq('livreur_id', user.id)
                  .or('statut.eq.termine,statut.eq.livre')
                  .gte('created_at', createdAtStr);
              progress = (progressResp as List).length;
            } catch (_) {
              progress = deliveriesTodayCount;
            }
          }

          // Vérifier si le défi a été réclamé dans livreur_defis
          bool isClaimed = false;
          if (user != null && defiId.isNotEmpty) {
            try {
              final claimedResp = await SupabaseService.client
                  .from('livreur_defis')
                  .select('reclame')
                  .eq('livreur_id', user.id)
                  .eq('defi_id', defiId)
                  .maybeSingle();

              if (claimedResp != null) {
                isClaimed = claimedResp['reclame'] as bool? ?? false;
              }
            } catch (_) {}
          }

          defisLoaded.add(Defi(
            id: defiId,
            titre: item['titre'] as String? ?? 'Défi',
            description: item['description'] as String? ?? '',
            recompense: '+${item['recompense_fcfa'] ?? 1000} FCFA',
            points: (item['recompense_points'] as num?)?.toInt() ?? 100,
            objectif: reqObj,
            progres: progress,
            icon: Icons.emoji_events_rounded,
            couleur: const Color(0xFF2196F3),
            dureeRestante: _remainingTimeToday,
            reclame: isClaimed,
          ));
        }

        if (mounted) {
          setState(() {
            _defis.clear();
            _defis.addAll(defisLoaded);
          });
        }
      } else {
        // Mettre à jour les progrès des défis par défaut avec les livraisons du jour
        if (mounted) {
          setState(() {
            for (var d in _defis) {
              d.progres = min(deliveriesTodayCount, d.objectif);
            }
          });
        }
      }
      // Charger le dernier lancer de la roue et l'état des coffres depuis Supabase
      if (user != null) {
        try {
          // Lancer de Roue (limité à 1 par 7 jours)
          final lastWheelResp = await SupabaseService.client
              .from('livreur_gains')
              .select('created_at')
              .eq('livreur_id', user.id)
              .eq('type', 'Roue de la Fortune')
              .order('created_at', ascending: false)
              .limit(1)
              .maybeSingle();

          if (lastWheelResp != null && lastWheelResp['created_at'] != null) {
            final lastSpinDate = DateTime.parse(lastWheelResp['created_at'] as String);
            final daysSince = now.difference(lastSpinDate).inDays;
            if (daysSince < 7) {
              if (mounted) {
                setState(() {
                  _canSpinWheel = false;
                });
              }
            }
          }

          // Statut d'ouverture des coffres
          final coffresOuvertsResp = await SupabaseService.client
              .from('livreur_coffres')
              .select('nom_coffre')
              .eq('livreur_id', user.id);

          if (coffresOuvertsResp is List) {
            final openNames = coffresOuvertsResp.map((c) => c['nom_coffre'] as String?).toSet();
            if (mounted) {
              setState(() {
                for (var c in _coffres) {
                  c.ouvert = openNames.contains(c.nom);
                }
              });
            }
          }
        } catch (_) {}
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _chargerClassement() async {
    try {
      // 1. Compter les livraisons terminées par livreur_id
      final livraisons = await SupabaseService.client
          .from('livraisons')
          .select('livreur_id')
          .or('statut.eq.termine,statut.eq.livre');

      final Map<String, int> counts = {};
      for (final l in (livraisons as List)) {
        final id = l['livreur_id'] as String?;
        if (id != null && id.isNotEmpty) {
          counts[id] = (counts[id] ?? 0) + 1;
        }
      }

      // 2. Récupérer les profils réels des livreurs
      final profiles = await SupabaseService.fetchLivreurs();

      // 3. Construire le classement
      final List<LivreurPodium> liste = [];
      for (final p in profiles) {
        final id = p['id'] as String? ?? '';
        if (id.isEmpty) continue;
        final first = p['first_name'] as String? ?? '';
        final last = p['last_name'] as String? ?? '';
        final nom = '$first $last'.trim();
        final nbLivraisons = counts[id] ?? 0;
        liste.add(LivreurPodium(
          rang: 0,
          nom: nom.isEmpty ? 'Livreur' : nom,
          livraisons: nbLivraisons,
          points: nbLivraisons * 25,
        ));
      }

      // 4. Trier du plus actif au moins actif
      liste.sort((a, b) => b.livraisons.compareTo(a.livraisons));

      // 5. Attribuer les rangs
      final List<LivreurPodium> classes = [];
      for (int i = 0; i < liste.length; i++) {
        classes.add(LivreurPodium(
          rang: i + 1,
          nom: liste[i].nom,
          livraisons: liste[i].livraisons,
          points: liste[i].points,
        ));
      }

      if (mounted) {
        setState(() {
          _classement = classes;
          _loadingClassement = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingClassement = false);
    }
  }

  void _tournerLaRoue() {
    if (_isSpinning || !_canSpinWheel) return;

    setState(() {
      _isSpinning = true;
    });

    final random = Random();
    final double extraTurns = (3 + random.nextInt(3)).toDouble();
    final int randomIndex = random.nextInt(_roueGainItems.length);
    final double sectorAngle = (2 * pi) / _roueGainItems.length;
    final double targetAngle = _currentWheelAngle + (extraTurns * 2 * pi) + (randomIndex * sectorAngle);

    _wheelAnimation = Tween<double>(
      begin: _currentWheelAngle,
      end: targetAngle,
    ).animate(CurvedAnimation(
      parent: _wheelController,
      curve: Curves.decelerate,
    ));

    _wheelController.forward(from: 0.0).then((_) async {
      if (mounted) {
        setState(() {
          _currentWheelAngle = targetAngle % (2 * pi);
          _isSpinning = false;
          _canSpinWheel = false;
        });

        final gain = _roueGainItems[randomIndex];

        // Mettre à jour les stats locales
        if (gain.contains('PTS')) {
          final pts = int.tryParse(gain.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
          _pointsAccumuled += pts;
        } else if (gain.contains('FCFA')) {
          final fcfa = int.tryParse(gain.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
          _totalGainsFCFA += fcfa;
        }

        // Sauvegarder dans Supabase
        try {
          final user = Supabase.instance.client.auth.currentUser;
          if (user != null) {
            await SupabaseService.client.from('livreur_gains').insert({
              'livreur_id': user.id,
              'type': 'Roue de la Fortune',
              'description': 'Gain de la Roue',
              'montant_fcfa': gain.contains('FCFA') ? (int.tryParse(gain.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0) : 0,
              'points_gagnes': gain.contains('PTS') ? (int.tryParse(gain.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0) : 0,
            });
          }
        } catch (_) {}

        _afficherDialogGain(gain);
      }
    });
  }

  void _afficherDialogGain(String gain) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFB300),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emoji_events, color: Colors.white, size: 48),
              ),
              const SizedBox(height: 16),
              const Text(
                'BRAVO ! 🎉',
                style: TextStyle(
                  color: Color(0xFF1A1A2E),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tu as gagné :',
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF2196F3).withValues(alpha: 0.4)),
                ),
                child: Text(
                  gain,
                  style: const TextStyle(
                    color: Color(0xFF1565C0),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00BFA5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: const Text('RÉCLAMER', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ouvrirCoffre(Coffre coffre) async {
    if (!coffre.ouvert && _totalLivraisons < coffre.livraisonsRequises) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Il te manque ${coffre.livraisonsRequises - _totalLivraisons} livraisons pour débloquer ce coffre !'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (coffre.ouvert) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce coffre a déjà été ouvert !'), backgroundColor: Colors.grey),
      );
      return;
    }

    setState(() {
      coffre.ouvert = true;
      _totalGainsFCFA += 2500;
    });

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await SupabaseService.client.from('livreur_coffres').insert({
          'livreur_id': user.id,
          'nom_coffre': coffre.nom,
          'livraisons_requises': coffre.livraisonsRequises,
          'recompense': coffre.recompenseMax,
        });

        await SupabaseService.client.from('livreur_gains').insert({
          'livreur_id': user.id,
          'type': 'Coffre Ouvert',
          'description': coffre.nom,
          'montant_fcfa': 2500,
          'points_gagnes': 100,
        });
      }
    } catch (_) {}

    _afficherDialogGain('Récompense Coffre : +2 500 FCFA !');
  }

  Future<void> _reclamerDefi(Defi defi) async {
    if (!defi.estFini) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Défi non terminé ! Tu as effectué ${defi.progres}/${defi.objectif} livraisons.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (defi.reclame) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce bonus a déjà été réclamé !'), backgroundColor: Colors.grey),
      );
      return;
    }

    setState(() {
      defi.reclame = true;
      _pointsAccumuled += defi.points;
    });

    // Enregistrer la réclamation dans Supabase
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await SupabaseService.client.from('livreur_defis').upsert({
          'livreur_id': user.id,
          'defi_id': defi.id,
          'progres': defi.progres,
          'reclame': true,
          'reclame_at': DateTime.now().toIso8601String(),
        });

        await SupabaseService.client.from('livreur_gains').insert({
          'livreur_id': user.id,
          'type': 'Défi Réclamé',
          'description': defi.titre,
          'montant_fcfa': int.tryParse(defi.recompense.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1000,
          'points_gagnes': defi.points,
        });
      }
    } catch (_) {}

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Succès ! ${defi.recompense} & +${defi.points} PTS ajoutés !'),
        backgroundColor: const Color(0xFF00BFA5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final niveauActuel = NiveauLivreur.getFromCount(_totalLivraisons);
    final prochainNiveau = NiveauLivreur.values.firstWhere(
      (n) => n.minLivraisons > _totalLivraisons,
      orElse: () => NiveauLivreur.diamant,
    );

    final double progressionNiveau = prochainNiveau == niveauActuel
        ? 1.0
        : ((_totalLivraisons - niveauActuel.minLivraisons) / (prochainNiveau.minLivraisons - niveauActuel.minLivraisons)).clamp(0.0, 1.0);

    final formattedHours = _remainingTimeToday.inHours.toString().padLeft(2, '0');
    final formattedMins = (_remainingTimeToday.inMinutes % 60).toString().padLeft(2, '0');
    final formattedSecs = (_remainingTimeToday.inSeconds % 60).toString().padLeft(2, '0');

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
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00BFA5)))
              : Column(
                  children: [
                    // ── Header Bar ──────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Color(0xFF1A1A2E),
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Expanded(
                            child: Text(
                              'Cadeaux & Offres',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A1A2E),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          // Badge Points
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.stars_rounded, color: Colors.white, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  '$_pointsAccumuled PTS',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Main Scrollable Content ────────────────────────────
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Niveau Status Card (Signature Gradient) ────
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
                                ),
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.18),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(niveauActuel.icone, color: Colors.white, size: 30),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  'Niveau ${niveauActuel.nom}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 18,
                                                  ),
                                                ),
                                                const Spacer(),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white.withValues(alpha: 0.2),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Text(
                                                    '$_totalLivraisons livraisons',
                                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              prochainNiveau != niveauActuel
                                                  ? '${prochainNiveau.minLivraisons - _totalLivraisons} livraisons avant le rang ${prochainNiveau.nom}'
                                                  : 'Niveau Maximum atteint ! 👑',
                                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: progressionNiveau,
                                      minHeight: 8,
                                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  // Sub Stats Row
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      _buildMiniStat('Gains Totaux', '$_totalGainsFCFA FCFA', Icons.account_balance_wallet_outlined),
                                      Container(height: 24, width: 1, color: Colors.white30),
                                      _buildMiniStat('Coffres', '${_coffres.where((c) => c.ouvert).length}/${_coffres.length}', Icons.inventory_2_outlined),
                                      Container(height: 24, width: 1, color: Colors.white30),
                                      _buildMiniStat('Temps Restant', '$formattedHours:$formattedMins:$formattedSecs', Icons.timer_outlined),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // ── Tabs Navigation Bar ────────────────────────
                            Row(
                              children: [
                                _buildTabItem(0, '🎯 Défis'),
                                const SizedBox(width: 8),
                                _buildTabItem(1, '🏆 Top'),
                                const SizedBox(width: 8),
                                _buildTabItem(2, '🎁 Coffres'),
                                const SizedBox(width: 8),
                                _buildTabItem(3, '🎰 Roue'),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // ── Tab View Content ───────────────────────────
                            if (_tabIndex == 0) _buildDefisSection(),
                            if (_tabIndex == 1) _buildClassementSection(),
                            if (_tabIndex == 2) _buildCoffresSection(),
                            if (_tabIndex == 3) _buildRoueSection(),

                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 12),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTabItem(int index, String title) {
    final selected = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
                  )
                : null,
            color: selected ? null : Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(20),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [],
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF6B7280),
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  // ── Tab 1: Défis & Quêtes ──────────────────────────────────────────────────

  Widget _buildDefisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Quêtes & Défis',
              style: TextStyle(color: Color(0xFF1A1A2E), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF2196F3).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('Reset à Minuit', style: TextStyle(color: Color(0xFF2196F3), fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._defis.map((defi) => _buildCarteDefi(defi)),
      ],
    );
  }

  Widget _buildCarteDefi(Defi defi) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: defi.estFini && !defi.reclame
            ? Border.all(
                color: const Color(0xFF00BFA5),
                width: 1.5,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: defi.couleur.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(defi.icon, color: defi.couleur, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      defi.titre,
                      style: const TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      defi.description,
                      style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                '${defi.progres} / ${defi.objectif}',
                style: TextStyle(color: defi.couleur, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: defi.pourcentage,
                    minHeight: 8,
                    backgroundColor: defi.couleur.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(defi.couleur),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  defi.recompense,
                  style: const TextStyle(color: Color(0xFFE65100), fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ),
            ],
          ),
          if (defi.estFini) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: defi.reclame ? null : () => _reclamerDefi(defi),
                style: ElevatedButton.styleFrom(
                  backgroundColor: defi.reclame ? Colors.grey[400] : const Color(0xFF00BFA5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text(
                  defi.reclame ? 'RÉCLAMÉ ✓' : 'RÉCLAMER LE BONUS 🎁',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Tab 2: Classement ──────────────────────────────────────────────────────

  Widget _buildClassementSection() {
    if (_loadingClassement) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: Color(0xFF00BFA5))),
      );
    }

    if (_classement.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.leaderboard_outlined, size: 56, color: Colors.grey[400]),
            const SizedBox(height: 12),
            const Text(
              'Aucun livreur dans le classement',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
            ),
          ],
        ),
      );
    }

    final top3 = _classement.take(3).toList();
    final reste = _classement.skip(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Top Livreurs de la Semaine',
          style: TextStyle(color: Color(0xFF1A1A2E), fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Les 3 premiers remportent des primes cash en fin de semaine !',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
        ),
        const SizedBox(height: 20),

        // ── Podium View ──
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (top3.length > 1) _buildPodiumStep(top3[1], 2, 95, const Color(0xFF78909C)),
            if (top3.isNotEmpty) _buildPodiumStep(top3[0], 1, 125, const Color(0xFFFFB300)),
            if (top3.length > 2) _buildPodiumStep(top3[2], 3, 80, const Color(0xFFCD7F32)),
          ],
        ),

        const SizedBox(height: 20),

        // ── Rest of List ──
        ...reste.map((item) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Text(
                    '#${item.rang}',
                    style: const TextStyle(color: Color(0xFF6B7280), fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(width: 14),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF1565C0).withValues(alpha: 0.12),
                    child: Text(
                      item.nom[0],
                      style: const TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.nom,
                          style: const TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Text(
                          '${item.livraisons} livraisons',
                          style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${item.points} PTS',
                    style: const TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildPodiumStep(LivreurPodium item, int rang, double height, Color color) {
    return Container(
      width: 100,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Icon(
            rang == 1 ? Icons.emoji_events : (rang == 2 ? Icons.military_tech : Icons.workspace_premium),
            color: color,
            size: rang == 1 ? 32 : 24,
          ),
          const SizedBox(height: 4),
          Text(
            item.nom.split(' ')[0],
            style: const TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.bold, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${item.livraisons} liv.',
            style: const TextStyle(color: Color(0xFF6B7280), fontSize: 10),
          ),
          const SizedBox(height: 8),
          Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color, color.withValues(alpha: 0.4)],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                '#$rang',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 3: Coffres ─────────────────────────────────────────────────────────

  Widget _buildCoffresSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Coffres au Trésor',
          style: TextStyle(color: Color(0xFF1A1A2E), fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Débloque des coffres en franchissant des étapes de livraisons !',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
        ),
        const SizedBox(height: 16),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _coffres.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: R.gridCols(context, defaultCols: 2),
            childAspectRatio: 0.95,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemBuilder: (context, index) {
            final coffre = _coffres[index];
            final unlocked = _totalLivraisons >= coffre.livraisonsRequises;

            return GestureDetector(
              onTap: () => _ouvrirCoffre(coffre),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: unlocked && !coffre.ouvert
                        ? coffre.couleur
                        : Colors.transparent,
                    width: unlocked && !coffre.ouvert ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      coffre.icon,
                      color: unlocked ? coffre.couleur : Colors.grey[400],
                      size: 40,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      coffre.nom,
                      style: const TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Max: ${coffre.recompenseMax}',
                      style: TextStyle(color: coffre.couleur, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    if (coffre.ouvert)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF43A047).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('OUVERT ✓', style: TextStyle(color: Color(0xFF43A047), fontSize: 10, fontWeight: FontWeight.bold)),
                      )
                    else if (unlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: coffre.couleur,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('OUVRIR !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                      )
                    else
                      Text(
                        '${_totalLivraisons}/${coffre.livraisonsRequises} liv.',
                        style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 10),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ── Tab 4: Roue de la Chance ──────────────────────────────────────────────

  Widget _buildRoueSection() {
    return Column(
      children: [
        const Text(
          'Roue de la Fortune 🎰',
          style: TextStyle(color: Color(0xFF1A1A2E), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          '1 tour gratuit disponible chaque semaine !',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
        ),
        const SizedBox(height: 24),

        // Roue Stack
        Stack(
          alignment: Alignment.center,
          children: [
            // Roue tournante
            AnimatedBuilder(
              animation: _wheelController,
              builder: (context, child) {
                final angle = _wheelController.isAnimating
                    ? _wheelAnimation.value
                    : _currentWheelAngle;

                return Transform.rotate(
                  angle: angle,
                  child: Container(
                    width: R.imgH(context, 0.31, min: 200, max: 300),
                    height: R.imgH(context, 0.31, min: 200, max: 300),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2196F3).withValues(alpha: 0.25),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: CustomPaint(
                      painter: RouePainter(
                        items: _roueGainItems,
                        colors: _roueColors,
                      ),
                    ),
                  ),
                );
              },
            ),

            // Pointeur au sommet
            const Positioned(
              top: 0,
              child: Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF1A1A2E), size: 44),
            ),

            // Bouton central
            GestureDetector(
              onTap: _tournerLaRoue,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _canSpinWheel ? const Color(0xFFFFB300) : Colors.grey[400],
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _isSpinning ? '...' : (_canSpinWheel ? 'SPIN' : 'ÉPUISÉ'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),

        ElevatedButton.icon(
          onPressed: _canSpinWheel ? _tournerLaRoue : null,
          icon: const Icon(Icons.casino_outlined),
          label: Text(_canSpinWheel ? 'LANCER LA ROUE' : 'REVIENS LA SEMAINE PROCHAINE'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00BFA5),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ],
    );
  }
}

// ── Custom Painter pour la Roue ─────────────────────────────────────────────

class RouePainter extends CustomPainter {
  final List<String> items;
  final List<Color> colors;

  RouePainter({required this.items, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final Offset center = Offset(radius, radius);
    final double sweepAngle = (2 * pi) / items.length;

    for (int i = 0; i < items.length; i++) {
      final double startAngle = i * sweepAngle - (pi / 2);

      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Border lines
      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Text drawing
      final textAngle = startAngle + sweepAngle / 2;
      final textRadius = radius * 0.65;
      final textX = center.dx + textRadius * cos(textAngle);
      final textY = center.dy + textRadius * sin(textAngle);

      canvas.save();
      canvas.translate(textX, textY);
      canvas.rotate(textAngle + (pi / 2));

      final textSpan = TextSpan(
        text: items[i],
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      );

      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
