# Documentation Complète - Système des Livreurs GoDeliver

## 📋 Résumé Exécutif

L'application GoDeliver gère les livreurs de plusieurs façons:
- **Livreurs fictifs** (mock data) - définis dans les écrans pour le développement
- **Livreurs réels** - récupérés depuis Supabase via la fonction `fetchLivreurs()`
- **Sélection des livreurs** - disponible lors du checkout et du panier

---

## 1. 📁 Fichiers Concernés (Noms Exacts)

### Écrans Principaux:
1. **[lib/screens/panier_screen.dart](lib/screens/panier_screen.dart)** - Écran du panier avec sélection livreur
2. **[lib/screens/checkout_screen.dart](lib/screens/checkout_screen.dart)** - Écran de paiement avec choix livreur (étape 2)
3. **[lib/screens/liste_livreurs_screen.dart](lib/screens/liste_livreurs_screen.dart)** - Liste complète des livreurs avec map
4. **[lib/screens/chekete/liste_livreurs_screen.dart](lib/screens/chekete/liste_livreurs_screen.dart)** - Version alternative de la liste (avec données fictives uniquement)
5. **[lib/screens/nouvelle_demande_screen.dart](lib/screens/nouvelle_demande_screen.dart)** - Écran de nouvelle demande de livraison

### Services:
6. **[lib/services/supabase_service.dart](lib/services/supabase_service.dart)** - Service pour récupérer les livreurs réels

---

## 2. 🎭 Livreurs Fictifs - Code Exact

### A. Dans `panier_screen.dart` (Classe: `LivreurProche`)

**Définition de la classe:**
```dart
class LivreurProche {
  final String id, nom, vehicule, zone;
  final double note, distanceKm;
  final int livraisons, tempsMin, prixLivraison;
  final bool disponible;
  final LatLng position;

  const LivreurProche({
    required this.id, required this.nom, required this.vehicule,
    required this.zone, required this.note, required this.distanceKm,
    required this.livraisons, required this.tempsMin,
    required this.prixLivraison, required this.disponible,
    required this.position,
  });
}
```

**Données fictives:**
```dart
final List<LivreurProche> _livreursProches = [
  const LivreurProche(id: 'L001', nom: 'Madi Konaté', note: 4.8,
      livraisons: 47, distanceKm: 1.2, tempsMin: 8, disponible: true,
      vehicule: 'Moto', zone: 'Secteur 15', prixLivraison: 500,
      position: LatLng(12.3780, -1.5120)),
  const LivreurProche(id: 'L002', nom: 'Adama Sawadogo', note: 4.6,
      livraisons: 63, distanceKm: 2.1, tempsMin: 14, disponible: true,
      vehicule: 'Moto', zone: 'Patte d\'Oie', prixLivraison: 750,
      position: LatLng(12.3650, -1.5350)),
  const LivreurProche(id: 'L003', nom: 'Issouf Compaoré', note: 4.3,
      livraisons: 21, distanceKm: 3.5, tempsMin: 22, disponible: true,
      vehicule: 'Vélo', zone: 'Wemtenga', prixLivraison: 400,
      position: LatLng(12.3820, -1.5050)),
  const LivreurProche(id: 'L004', nom: 'Fatou Traoré', note: 4.9,
      livraisons: 89, distanceKm: 0.8, tempsMin: 5, disponible: false,
      vehicule: 'Moto', zone: 'Gounghin', prixLivraison: 600,
      position: LatLng(12.3680, -1.5280)),
];
```

### B. Dans `checkout_screen.dart` (Classe: `Livreur` - complète)

**Définition de la classe:**
```dart
class Livreur {
  final String id;
  final String nom;
  final String email;
  final String telephone;
  final String biographie;
  final double noteClients;
  final double noteApp;
  final double tauxSatisfaction;
  final int totalLivraisons;
  final double distanceTotale;
  final bool disponible;
  final String zone;
  final String tempsEstime;

  const Livreur({
    required this.id,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.biographie,
    required this.noteClients,
    required this.noteApp,
    required this.tauxSatisfaction,
    required this.totalLivraisons,
    required this.distanceTotale,
    required this.disponible,
    required this.zone,
    required this.tempsEstime,
  });
}
```

**Données fictives (5 livreurs):**
```dart
static const List<Livreur> _mockLivreurs = [
  Livreur(
    id: 'L001',
    nom: 'Madi Konaté',
    email: 'madi.konate@gmail.com',
    telephone: '+226 70 12 34 56',
    biographie:
        'Livreur expérimenté avec 2 ans d\'expérience à Ouagadougou. Rapide et fiable.',
    noteClients: 4.8,
    noteApp: 4.5,
    tauxSatisfaction: 92.5,
    totalLivraisons: 47,
    distanceTotale: 320,
    disponible: true,
    zone: 'Secteur 15 - SIAO',
    tempsEstime: '15-20 min',
  ),
  Livreur(
    id: 'L002',
    nom: 'Adama Sawadogo',
    email: 'adama.saw@gmail.com',
    telephone: '+226 76 98 76 54',
    biographie:
        'Spécialiste des livraisons urgentes. Connaissance parfaite de Ouagadougou.',
    noteClients: 4.6,
    noteApp: 4.7,
    tauxSatisfaction: 88.0,
    totalLivraisons: 63,
    distanceTotale: 510,
    disponible: true,
    zone: "Patte d'Oie - Pissy",
    tempsEstime: '20-30 min',
  ),
  Livreur(
    id: 'L003',
    nom: 'Fatou Traoré',
    email: 'fatou.traore@gmail.com',
    telephone: '+226 65 43 21 09',
    biographie:
        'Livreuse sérieuse et ponctuelle. Spécialisée dans les colis fragiles.',
    noteClients: 4.9,
    noteApp: 4.8,
    tauxSatisfaction: 95.0,
    totalLivraisons: 89,
    distanceTotale: 720,
    disponible: false,
    zone: 'Gounghin - Ouaga 2000',
    tempsEstime: 'Indisponible',
  ),
  Livreur(
    id: 'L004',
    nom: 'Issouf Compaoré',
    email: 'issouf.comp@gmail.com',
    telephone: '+226 71 11 22 33',
    biographie:
        'Nouveau livreur motivé. Disponible 7j/7 pour toutes vos livraisons.',
    noteClients: 4.3,
    noteApp: 4.2,
    tauxSatisfaction: 82.0,
    totalLivraisons: 21,
    distanceTotale: 180,
    disponible: true,
    zone: 'Zone du Bois - Wemtenga',
    tempsEstime: '25-35 min',
  ),
  Livreur(
    id: 'L005',
    nom: 'Salif Ouédraogo',
    email: 'salif.oued@gmail.com',
    telephone: '+226 78 55 44 33',
    biographie:
        'Livreur senior avec excellente connaissance du réseau routier de Ouaga.',
    noteClients: 4.7,
    noteApp: 4.6,
    tauxSatisfaction: 91.0,
    totalLivraisons: 134,
    distanceTotale: 980,
    disponible: true,
    zone: 'Ouaga 2000 - Hamdalaye',
    tempsEstime: '10-15 min',
  ),
];
```

### C. Dans `liste_livreurs_screen.dart` (Classe: `Livreur`)

**Données fictives (4 livreurs):**
```dart
final List<Livreur> _mockLivreurs = [
  Livreur(
    id: 'L001',
    nom: 'Madi Konaté',
    biographie: 'Livreur expérimenté avec 2 ans d\'expérience à Ouagadougou. Rapide et fiable.',
    noteClients: 4.8,
    totalLivraisons: 47,
    disponible: true,
    quartier: 'Secteur 15 - SIAO',
    position: const LatLng(12.3681, -1.5275),
  ),
  Livreur(
    id: 'L002',
    nom: 'Adama Sawadogo',
    biographie: 'Spécialiste des livraisons urgentes.',
    noteClients: 4.6,
    totalLivraisons: 63,
    disponible: true,
    quartier: 'Patte d\'Oie - Pissy',
    position: const LatLng(12.3750, -1.5300),
  ),
  Livreur(
    id: 'L003',
    nom: 'Fatou Traoré',
    biographie: 'Livreuse sérieuse et ponctuelle.',
    noteClients: 4.9,
    totalLivraisons: 89,
    disponible: false,
    quartier: 'Gounghin - Ouaga 2000',
    position: const LatLng(12.3600, -1.5200),
  ),
  Livreur(
    id: 'L004',
    nom: 'Issouf Compaoré',
    biographie: 'Disponible 7j/7 pour toutes vos livraisons.',
    noteClients: 4.3,
    totalLivraisons: 21,
    disponible: true,
    quartier: 'Zone du Bois - Wemtenga',
    position: const LatLng(12.3700, -1.5150),
  ),
];
```

### D. Dans `nouvelle_demande_screen.dart` (Classe: `_Livreur`)

**Données fictives (4 livreurs):**
```dart
final _mockLivreurs = [
  const _Livreur(id: 'L001', nom: 'Madi Konaté', note: 4.8,
      livraisons: 47, distanceKm: 1.2, tempsMin: 8, disponible: true,
      vehicule: 'Moto', zone: 'Secteur 15', prixLivraison: 500,
      position: LatLng(12.3780, -1.5120)),
  const _Livreur(id: 'L002', nom: 'Adama Sawadogo', note: 4.6,
      livraisons: 63, distanceKm: 2.1, tempsMin: 14, disponible: true,
      vehicule: 'Moto', zone: 'Patte d\'Oie', prixLivraison: 750,
      position: LatLng(12.3650, -1.5350)),
  const _Livreur(id: 'L003', nom: 'Issouf Compaoré', note: 4.3,
      livraisons: 21, distanceKm: 3.5, tempsMin: 22, disponible: true,
      vehicule: 'Vélo', zone: 'Wemtenga', prixLivraison: 400,
      position: LatLng(12.3820, -1.5050)),
  const _Livreur(id: 'L004', nom: 'Fatou Traoré', note: 4.9,
      livraisons: 89, distanceKm: 0.8, tempsMin: 5, disponible: false,
      vehicule: 'Moto', zone: 'Gounghin', prixLivraison: 600,
      position: LatLng(12.3680, -1.5280)),
];
```

---

## 3. 🔄 Récupération des Vrais Livreurs depuis Supabase

### Fonction Principale: `SupabaseService.fetchLivreurs()`

**Location:** [lib/services/supabase_service.dart](lib/services/supabase_service.dart) ligne 373

**Code exact:**
```dart
/// Récupère tous les profils d'utilisateurs ayant le rôle 'livreur'
static Future<List<Map<String, dynamic>>> fetchLivreurs() async {
  try {
    final response = await client
        .from('profiles')
        .select('*, vehicles(*)')
        .eq('role', 'livreur');
    return response;
  } catch (e) {
    print('Erreur fetchLivreurs avec relations: $e');
    final response = await client
        .from('profiles')
        .select('*')
        .eq('role', 'livreur');
    return response;
  }
}
```

### Utilisation dans les écrans:

**1. Dans `checkout_screen.dart` (initState):**
```dart
@override
void initState() {
  super.initState();
  _currentStep = 0;
  _livreurs = List.from(_mockLivreurs);  // Commence avec mock data
  _chargerLivreursReal();  // Puis charge les vrais livreurs
  // ... autres initializations
}

Future<void> _chargerLivreursReal() async {
  try {
    final list = await SupabaseService.fetchLivreurs();
    if (list.isNotEmpty) {
      final List<Livreur> loaded = [];
      for (int i = 0; i < list.length; i++) {
        final profile = list[i];
        final profileId = profile['id'] as String? ?? 'L_real_$i';
        final first = profile['first_name'] as String? ?? '';
        final last = profile['last_name'] as String? ?? '';
        final fullName = '$first $last'.trim();
        final nom = fullName.isNotEmpty ? fullName : 'Livreur ${i + 1}';
        
        final biographie = profile['profession'] as String? ?? 'Livreur professionnel GoDeliver.';
        final disponible = profile['is_active'] as bool? ?? true;
        final zone = profile['city'] as String? ?? 'Ouagadougou';
        final phone = profile['phone'] as String? ?? '+226 70 00 00 00';
        final email = profile['email'] as String? ?? 'livreur@godeliver.com';
        
        loaded.add(Livreur(
          id: profileId,
          nom: nom,
          email: email,
          telephone: phone,
          biographie: biographie,
          noteClients: 4.5 + (i % 5) * 0.1,
          noteApp: 4.4 + (i % 4) * 0.1,
          tauxSatisfaction: 85.0 + (i % 3) * 5,
          totalLivraisons: 10 + i * 5,
          distanceTotale: 100.0 + i * 50,
          disponible: disponible,
          zone: zone,
          tempsEstime: disponible ? '${15 + (i % 3) * 5} min' : 'Indisponible',
        ));
      }
      if (mounted) {
        setState(() {
          _livreurs = loaded;
        });
      }
    }
  } catch (e) {
    print('Erreur chargement livreurs reels dans checkout: $e');
  }
}
```

**2. Dans `liste_livreurs_screen.dart` (initState):**
```dart
@override
void initState() {
  super.initState();
  _livreurs = [];
  _chargerLivreursReal();
}

Future<void> _chargerLivreursReal() async {
  try {
    final list = await SupabaseService.fetchLivreurs();
    final List<Livreur> loaded = [];
    if (list.isNotEmpty) {
      for (int i = 0; i < list.length; i++) {
        final profile = list[i];
        final profileId = profile['id'] as String? ?? 'L_real_$i';
        final first = profile['first_name'] as String? ?? '';
        final last = profile['last_name'] as String? ?? '';
        final fullName = '$first $last'.trim();
        final nom = fullName.isNotEmpty ? fullName : 'Livreur ${i + 1}';
        
        final biographie = profile['profession'] as String? ?? 'Livreur professionnel GoDeliver.';
        final disponible = profile['is_active'] as bool? ?? true;
        final quartier = profile['city'] as String? ?? 'Ouagadougou';
        
        final latOffset = ((i + 1) * 0.007) * (i % 2 == 0 ? 1 : -1);
        final lngOffset = ((i + 1) * 0.009) * (i % 2 == 0 ? -1 : 1);
        final position = LatLng(12.3681 + latOffset, -1.5275 + lngOffset);
        
        loaded.add(Livreur(
          id: profileId,
          nom: nom,
          biographie: biographie,
          noteClients: 4.5 + (i % 5) * 0.1,
          totalLivraisons: 10 + i * 5,
          disponible: disponible,
          quartier: quartier,
          position: position,
        ));
      }
    }
    if (mounted) {
      setState(() {
        _livreurs = loaded;
      });
    }
  } catch (e) {
    print('Erreur chargement livreurs reels: $e');
  }
}
```

**3. Dans `nouvelle_demande_screen.dart`:**
```dart
Future<void> _chargerLivreursReal() async {
  try {
    final list = await SupabaseService.fetchLivreurs();
    final List<_Livreur> loaded = [];
    if (list.isNotEmpty) {
      for (int i = 0; i < list.length; i++) {
        final profile = list[i];
        final profileId = profile['id'] as String? ?? 'L_real_$i';
        final first = profile['first_name'] as String? ?? '';
        final last = profile['last_name'] as String? ?? '';
        final fullName = '$first $last'.trim();
        final nom = fullName.isNotEmpty ? fullName : 'Livreur ${i + 1}';
        
        String vehicule = 'Moto';
        final vehicles = profile['vehicles'] as List?;
        if (vehicles != null && vehicles.isNotEmpty) {
          vehicule = vehicles[0]['type'] as String? ?? 'Moto';
        }
        
        final note = 4.5 + (i % 5) * 0.1;
        final distanceKm = 1.0 + (i % 4) * 0.5;
        final tempsMin = 5 + (i % 4) * 5;
        final prixLivraison = 400 + (i % 3) * 150;
        final disponible = profile['is_active'] as bool? ?? true;
        
        final latOffset = ((i + 1) * 0.007) * (i % 2 == 0 ? 1 : -1);
        final lngOffset = ((i + 1) * 0.009) * (i % 2 == 0 ? -1 : 1);
        final position = LatLng(12.3714 + latOffset, -1.5197 + lngOffset);
        
        loaded.add(_Livreur(
          id: profileId,
          nom: nom,
          vehicule: vehicule,
          zone: profile['city'] as String? ?? 'Ouagadougou',
          note: note,
          distanceKm: distanceKm,
          livraisons: 10 + i * 5,
          tempsMin: tempsMin,
          prixLivraison: prixLivraison,
          disponible: disponible,
          position: position,
        ));
      }
    }
    if (mounted) {
      setState(() {
        _livreurs = loaded;
      });
    }
  } catch (e) {
    print('Erreur au chargement des vrais livreurs: $e');
  }
}
```

---

## 4. 📊 Structure Supabase

### Table: `profiles`

**Colonnes utilisées pour les livreurs (role = 'livreur'):**

| Colonne | Type | Description |
|---------|------|-------------|
| `id` | UUID | Identifiant unique du livreur |
| `first_name` | TEXT | Prénom |
| `last_name` | TEXT | Nom de famille |
| `email` | TEXT | Adresse email |
| `phone` | TEXT | Numéro de téléphone |
| `profession` | TEXT | Profession/Biographie |
| `city` | TEXT | Ville (zone de livraison) |
| `is_active` | BOOLEAN | Disponibilité du livreur |
| `role` | TEXT | Rôle ('livreur' pour les livreurs) |

**Relation:** `vehicles(*)`
- Chaque livreur peut avoir plusieurs véhicules
- Chaque véhicule a un champ `type` (ex: 'Moto', 'Vélo', etc.)

### Requête SQL Supabase:
```sql
SELECT *, vehicles(*)
FROM profiles
WHERE role = 'livreur'
```

**Exemple de réponse JSON:**
```json
{
  "id": "uuid-123",
  "first_name": "Madi",
  "last_name": "Konaté",
  "email": "madi.konate@gmail.com",
  "phone": "+226 70 12 34 56",
  "profession": "Livreur expérimenté avec 2 ans d'expérience",
  "city": "Secteur 15",
  "is_active": true,
  "role": "livreur",
  "vehicles": [
    {
      "id": "vehicle-123",
      "type": "Moto",
      "livreur_id": "uuid-123"
    }
  ]
}
```

---

## 5. 🛒 Comment sont affichés/sélectionnés les livreurs

### Dans le Panier (`panier_screen.dart`)

**Structure UI:**

1. **Bottom Sheet avec liste des livreurs**
   - Appel: `showModalBottomSheet()` au clic sur "Sélectionnez un livreur"
   - Classe: `_LivreurSheet` (stateful widget)

2. **Affichage de la liste:**
   ```dart
   ListView.builder(
     padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
     itemCount: _livreursProches.length,
     physics: const BouncingScrollPhysics(),
     itemBuilder: (_, i) {
       final l = _livreursProches[i];
       final s = _sel?.id == l.id;  // Est-ce sélectionné?
       return GestureDetector(
         onTap: l.disponible ? () {
           setState(() => _sel = l);
           widget.onChoix(l);
         } : null,
         child: _buildCarteLivreur(l, s),
       );
     },
   )
   ```

3. **Carte Livreur UI:**
   - Icône du véhicule (moto, vélo, etc.)
   - Nom du livreur
   - Note (étoiles)
   - Distance et temps estimé
   - État disponible/occupé
   - Prix de livraison

4. **Sélection:**
   - L'utilisateur tape sur un livreur disponible
   - L'état `_sel` est mis à jour
   - Callback `onChoix` est appelé
   - Le livreur apparaît dans le résumé du panier

**Code UI exact:**
```dart
class _LivreurSheet extends StatefulWidget {
  final LivreurProche? livreurActuel;
  final String Function(num) fmt;
  final void Function(LivreurProche) onChoix;
  final void Function(LivreurProche) onContinuer;

  const _LivreurSheet({
    required this.livreurActuel, required this.fmt,
    required this.onChoix, required this.onContinuer,
  });
  @override State<_LivreurSheet> createState() => _LivreurSheetState();
}

class _LivreurSheetState extends State<_LivreurSheet> {
  LivreurProche? _sel;
  final _map = MapController();

  @override
  void initState() {
    super.initState();
    _sel = widget.livreurActuel;
  }

  @override
  Widget build(BuildContext context) {
    final dispo = _livreursProches.where((l) => l.disponible).length;
    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(children: [
        // ... Header ...
        
        // Liste livreurs
        Expanded(flex: 4, child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          itemCount: _livreursProches.length,
          physics: const BouncingScrollPhysics(),
          itemBuilder: (_, i) {
            final l = _livreursProches[i];
            final s = _sel?.id == l.id;
            return GestureDetector(
              onTap: l.disponible ? () {
                setState(() => _sel = l);
                widget.onChoix(l);
              } : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: s ? _blue.withValues(alpha:0.08) : _white,
                  border: Border.all(
                    color: s ? _blue : Colors.grey.shade200,
                    width: s ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha:0.05),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: _blue.withValues(alpha:0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          l.vehicule == 'Vélo' ? Icons.two_wheeler : Icons.motorcycle,
                          color: _blue, size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.nom,
                              style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600, color: _dark),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.star, color: Colors.amber, size: 14),
                                const SizedBox(width: 3),
                                Text('${l.note}', style: const TextStyle(fontSize: 12)),
                                const SizedBox(width: 12),
                                const Icon(Icons.location_on, size: 12, color: _grey),
                                const SizedBox(width: 3),
                                Text(l.zone, style: const TextStyle(fontSize: 11, color: _grey)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(widget.fmt(l.prixLivraison),
                            style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700, color: _blue),
                          ),
                          const SizedBox(height: 3),
                          Text('${l.tempsMin} min',
                            style: const TextStyle(fontSize: 11, color: _grey),
                          ),
                        ],
                      ),
                      if (l.disponible) const SizedBox(width: 8)
                      else Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.grey, shape: BoxShape.circle),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        )),
      ]),
    );
  }
}
```

### Dans le Checkout (`checkout_screen.dart`)

**Étape 2 - Sélection du Livreur:**

1. **Affichage:**
   - Barre de recherche avec filtrage par nom/zone
   - Liste des livreurs avec chacun dans une `Card`
   - État de sélection avec checkbox

2. **Filtrage:**
   ```dart
   List<Livreur> get _livreursFiltres {
     final q = _livreurRecherche.toLowerCase();
     return _livreurs.where((l) {
       return l.nom.toLowerCase().contains(q) ||
           l.zone.toLowerCase().contains(q);
     }).toList();
   }
   ```

3. **Sélection:**
   ```dart
   onTap: () => setState(() {
     _selectedLivreurId = livreur.id;
   }),
   ```

---

## 6. 💡 Résumé des Emplacements Clés

### Pour modifier les livreurs fictifs:
1. **Panier:** [lib/screens/panier_screen.dart](lib/screens/panier_screen.dart) - ligne ~57 (liste `_livreursProches`)
2. **Checkout:** [lib/screens/checkout_screen.dart](lib/screens/checkout_screen.dart) - ligne ~146 (liste `_mockLivreurs`)
3. **Liste:** [lib/screens/liste_livreurs_screen.dart](lib/screens/liste_livreurs_screen.dart) - ligne ~28 (liste `_mockLivreurs`)
4. **Nouvelle demande:** [lib/screens/nouvelle_demande_screen.dart](lib/screens/nouvelle_demande_screen.dart) - ligne ~38 (liste `_mockLivreurs`)

### Pour charger les vrais livreurs:
- **Service:** [lib/services/supabase_service.dart](lib/services/supabase_service.dart) - ligne 373 (`fetchLivreurs()`)
- Chaque écran appelle `_chargerLivreursReal()` en initState

### Pour modifier l'UI de sélection:
- **Panier - Bottom sheet:** [lib/screens/panier_screen.dart](lib/screens/panier_screen.dart) - classe `_LivreurSheet`
- **Checkout - Étape 2:** [lib/screens/checkout_screen.dart](lib/screens/checkout_screen.dart) - fonction `_buildLivreurStep()`

---

## 7. 🔗 Workflow Complet - Du Panier au Paiement

```
1. Utilisateur voit le panier
   ↓
2. Total + Sélectionner un livreur
   ↓
3. Tap → Bottom sheet s'ouvre
   ↓
4. _LivreurSheet affiche liste (mock + vrais livreurs)
   ↓
5. Utilisateur sélectionne un livreur disponible
   ↓
6. setState() met à jour _livreur
   ↓
7. Bottom sheet se ferme, livreur s'affiche dans résumé
   ↓
8. Utilisateur tap "Continuer"
   ↓
9. Redirection vers CheckoutScreen
   ↓
10. Étape 1: Infos de livraison
    ↓
11. Étape 2: Sélection du livreur (peut changer)
    ↓
12. Étape 3: Paiement
    ↓
13. Commande créée dans table 'orders'
    ↓
14. livreur_id = UUID du livreur sélectionné
```

---

## 8. ⚠️ Points Importants

1. **Chaque écran a sa propre liste de mock data**
   - Les données ne sont pas centralisées
   - Modification dans un écran n'affecte pas les autres
   - À considérer pour cohérence

2. **Fallback sur mock data**
   - Si la requête Supabase échoue, on reste sur mock data
   - C'est intentionnel pour le développement

3. **Filtrage et recherche**
   - Seulement par nom et zone/quartier
   - Pas de filtrage par note, disponibilité, etc. (peut être ajouté)

4. **Structure des classes différente**
   - `LivreurProche` (panier): 10 propriétés
   - `Livreur` (checkout/liste): 13 propriétés
   - `_Livreur` (nouvelle demande): 10 propriétés
   - À harmoniser pour meilleure maintenabilité

5. **Positions GPS**
   - Toutes les positions sont autour de Secteur 15 Ouagadougou
   - Peuvent être calculées dynamiquement ou hardcodées

---

## 📝 Fichier SQL - Structure Orders

```sql
CREATE TABLE IF NOT EXISTS public.orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    acheteur_nom TEXT NOT NULL,
    livreur_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    livreur_nom TEXT,
    articles JSONB NOT NULL DEFAULT '[]'::jsonb,
    montant_total INTEGER NOT NULL,
    frais_livraison INTEGER NOT NULL,
    adresse_livraison TEXT NOT NULL,
    statut TEXT NOT NULL DEFAULT 'enAttente',
    message_refus TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Champs principaux:**
- `livreur_id` - Référence au profil du livreur (profiles.id)
- `livreur_nom` - Nom du livreur au moment de la création
- `frais_livraison` - Prix de livraison en FCFA
- `statut` - État de la commande

---

**Documentation mise à jour:** juin 2026
**Dernière révision:** Analyse complète des écrans et du système de livreurs
