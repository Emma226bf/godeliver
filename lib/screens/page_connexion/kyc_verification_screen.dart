import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';

/// Écran "Mes Documents" du livreur.
///
/// Avant : un wizard à 2-3 étapes qui redemandait des informations déjà
/// saisies à l'inscription (nom, adresse, téléphone, email) et qui
/// affichait un faux niveau "Coordonnées bancaires" jamais implémenté.
///
/// Maintenant : un seul écran qui
///  1. réutilise les infos d'inscription (lecture seule, avec lien vers
///     "Modifier profil" si besoin de les changer) ;
///  2. permet de finaliser/mettre à jour la pièce d'identité ;
///  3. propose en option les informations véhicule retirées de
///     l'inscription (photo plaque, type de moto, sac de livraison,
///     demande d'assurance), pour ne pas alourdir l'onboarding initial
///     tout en laissant le livreur les compléter plus tard.
class KycVerificationScreen extends StatefulWidget {
  const KycVerificationScreen({super.key});

  @override
  State<KycVerificationScreen> createState() => _KycVerificationScreenState();
}

class _KycVerificationScreenState extends State<KycVerificationScreen> {
  static const Color _blue = Color(0xFF2979FF);
  static const Color _darkBlue = Color(0xFF1A1A2E);
  static const Color _grey = Color(0xFF6B7280);
  static const Color _green = Color(0xFF43A047);

  // ── Profil déjà saisi à l'inscription (lecture seule) ────────────
  Map<String, dynamic>? _profile;
  bool _isLoadingProfile = true;

  // ── Document d'identité ───────────────────────────────────────────
  // _typeDocument détermine vers quelle colonne profiles l'URL ira
  // (voir _envoyerDocument). _documentDejaEnvoye affiche un badge ✅ si
  // une URL existe déjà côté base de données, pour éviter de redemander
  // inutilement le document à chaque ouverture de l'écran.
  String _typeDocument = 'CNIB';
  final List<String> _documents = ['CNIB', 'Passeport', 'Permis de conduire'];
  XFile? _documentFile;
  String? _documentUrl; // URL existante en base
  bool _documentDejaEnvoye = false;
  bool _isUploadingDocument = false;

  // ── Véhicule & équipement (optionnel) ─────────────────────────────
  // Section repliable (voir _sectionVehiculeOuverte) car ces champs ne
  // sont pas obligatoires pour activer le compte livreur — ils ont été
  // retirés de l'inscription pour ne pas l'alourdir, et sont proposés
  // ici comme complément facultatif.
  String _typeVehicule = 'Moto';
  // Liste alignée avec la contrainte CHECK de la colonne vehicles.type
  // côté base de données : Moto, Vélo, Voiture, Tricycle (orthographe
  // et accents exacts requis, sinon l'insertion échoue).
  final List<String> _vehicules = ['Moto', 'Tricycle', 'Vélo', 'Voiture'];
  final _plaqueCtrl = TextEditingController();
  XFile? _photoPlaqueFile;
  String? _photoPlaqueUrl; // URL existante en base
  bool _aSacLivraison = false;
  bool _demandeAssurance = false;
  bool _isSavingVehicule = false;
  bool _sectionVehiculeOuverte = false;
  bool _vehiculeCharge = false; // true une fois les données chargées depuis la BDD

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _plaqueCtrl.dispose();
    super.dispose();
  }

  // ── Chargement des données déjà saisies par le livreur ─────────────
  // Récupère le profil (table `profiles`) pour :
  //   1. Afficher en lecture seule le nom, le téléphone et la ville déjà
  //      renseignés à l'inscription (évite de les redemander) ;
  //   2. Déterminer si un document d'identité a déjà été soumis, en
  //      vérifiant les DEUX colonnes possibles (document_url pour
  //      CNIB/Passeport, permis_url pour le permis de conduire).
  Future<void> _loadProfile() async {
    try {
      final profile = await SupabaseService.getProfile();
      final vehicle = await SupabaseService.getVehicle();
      if (mounted) {
        setState(() {
          _profile = profile;
          // Le document peut être enregistré soit sous document_url
          // (CNIB/Passeport) soit sous permis_url (permis de conduire).
          final aDocumentUrl = profile?['document_url'] != null;
          final aPermisUrl = profile?['permis_url'] != null;
          _documentDejaEnvoye = aDocumentUrl || aPermisUrl;
          if (_documentDejaEnvoye) {
            _documentUrl = profile?['document_url'] ?? profile?['permis_url'];
            _typeDocument =
                profile?['document_type'] ??
                (aPermisUrl ? 'Permis de conduire' : 'CNIB');
          }

          // Pré-remplir les champs véhicule depuis la base de données
          if (vehicle != null) {
            final type = vehicle['type'] as String?;
            if (type != null && _vehicules.contains(type)) {
              _typeVehicule = type;
            }
            _plaqueCtrl.text = vehicle['license_plate'] ?? '';
            _photoPlaqueUrl = vehicle['photo_url'];
            _aSacLivraison = vehicle['a_sac_livraison'] ?? false;
            _demandeAssurance = vehicle['demande_assurance'] ?? false;
            _vehiculeCharge = true;
          }

          _isLoadingProfile = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingProfile = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de chargement: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _prendrePhoto(void Function(XFile) onPicked) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image != null) onPicked(image);
  }

  Future<void> _choisirPhotoGalerie(void Function(XFile) onPicked) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) onPicked(image);
  }

  // ── Envoi du document d'identité ──────────────────────────────────
  // Upload la photo du document choisi (CNIB/Passeport/Permis) sur le
  // bucket "documents", puis enregistre l'URL dans la bonne colonne de
  // `profiles` :
  //   - permis_url    → utilisée UNIQUEMENT si le type sélectionné est
  //                      "Permis de conduire" (colonne dédiée existante
  //                      côté base de données)
  //   - document_url  → utilisée pour tous les autres types (CNIB,
  //                      Passeport)
  // La colonne `document_type` (texte libre) garde une trace du type
  // exact choisi par le livreur, pour pouvoir l'afficher plus tard sans
  // avoir à deviner depuis quelle colonne l'URL provient.
  Future<void> _envoyerDocument() async {
    if (_documentFile == null) return;
    setState(() => _isUploadingDocument = true);
    try {
      final url = await SupabaseService.uploadImage(
        _documentFile!,
        'documents',
        'doc_${DateTime.now().millisecondsSinceEpoch}.jpg',
        subfolder: 'identite',
      );
      // Le permis de conduire a sa propre colonne (permis_url) dans la
      // table profiles, distincte de document_url utilisée pour
      // CNIB/Passeport.
      final estPermis = _typeDocument == 'Permis de conduire';
      await SupabaseService.updateProfile({
        if (estPermis) 'permis_url': url else 'document_url': url,
        'document_type': _typeDocument,
      });
      if (!mounted) return;
      setState(() {
        _documentDejaEnvoye = true;
        _isUploadingDocument = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Document envoyé pour vérification'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingDocument = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ── Sauvegarde des infos véhicule (optionnelles) ──────────────────
  // Cette fonction enregistre les informations complémentaires du
  // véhicule du livreur dans la table `vehicles`. Ces champs sont
  // facultatifs : le livreur peut les remplir maintenant ou plus tard.
  //
  // Colonnes déjà existantes dans `vehicles` :
  //   - type           → Moto / Vélo / Voiture / Tricycle (valeur validée
  //                       par une contrainte CHECK côté base de données)
  //   - license_plate  → numéro de plaque d'immatriculation
  //   - photo_url       → photo de la plaque (uploadée sur le bucket
  //                       "documents", sous-dossier "vehicules")
  //
  // Colonnes à AJOUTER côté base de données (voir SQL fourni au backend) :
  //   - marque_modele      → texte libre, ex: "Yamaha Sirius"
  //   - a_sac_livraison    → booléen, coché si le livreur possède déjà
  //                           un sac de livraison estampillé GoDeliver
  //   - demande_assurance  → booléen, coché si le livreur souhaite être
  //                           contacté pour souscrire une assurance
  Future<void> _enregistrerVehicule() async {
    setState(() => _isSavingVehicule = true);
    try {
      // 1. Upload de la photo de la plaque si une photo a été prise/choisie.
      //    Si aucune photo n'est fournie, on n'envoie pas la clé
      //    "photo_url" pour ne pas écraser une éventuelle valeur existante.
      String? photoPlaqueUrl;
      if (_photoPlaqueFile != null) {
        photoPlaqueUrl = await SupabaseService.uploadImage(
          _photoPlaqueFile!,
          'documents',
          'plaque_${DateTime.now().millisecondsSinceEpoch}.jpg',
          subfolder: 'vehicules',
        );
      }

      // Upsert : met à jour si un véhicule existe déjà, sinon crée.
      await SupabaseService.upsertVehicle({
        'type': _typeVehicule, // Moto / Vélo / Voiture / Tricycle
        'license_plate': _plaqueCtrl.text.trim(), // numéro de plaque
        if (photoPlaqueUrl != null)
          'photo_url': photoPlaqueUrl, // photo de la plaque
        'a_sac_livraison': _aSacLivraison, // équipement déjà possédé
        'demande_assurance': _demandeAssurance, // souhait de contact assurance
      });

      if (!mounted) return;
      setState(() => _isSavingVehicule = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Informations véhicule enregistrées'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSavingVehicule = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prenom = _profile?['first_name'] ?? '';
    final nom = _profile?['last_name'] ?? '';
    final telephone = _profile?['phone'] ?? '';
    final ville = _profile?['city'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: _blue,
                size: 16,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          'Mes documents',
          style: TextStyle(
            color: _blue,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator(color: _blue))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Infos déjà saisies à l'inscription ──────────
                  _titreSection('Vos informations', Icons.person_outline),
                  const SizedBox(height: 4),
                  Text(
                    'Déjà renseignées à l\'inscription',
                    style: TextStyle(fontSize: 12, color: _grey),
                  ),
                  const SizedBox(height: 14),
                  _carteInfosProfil(prenom, nom, telephone, ville),
                  const SizedBox(height: 28),

                  // ── Document d'identité ─────────────────────────
                  _titreSection('Pièce d\'identité', Icons.badge_outlined),
                  const SizedBox(height: 4),
                  Text(
                    _documentDejaEnvoye
                        ? 'Votre document a déjà été soumis.'
                        : 'Requis pour activer votre compte livreur.',
                    style: TextStyle(fontSize: 12, color: _grey),
                  ),
                  const SizedBox(height: 14),
                  _carteDocumentIdentite(),
                  const SizedBox(height: 28),

                  // ── Véhicule & équipement (optionnel) ───────────
                  GestureDetector(
                    onTap: () => setState(
                      () => _sectionVehiculeOuverte = !_sectionVehiculeOuverte,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _titreSection(
                            'Véhicule & équipement',
                            Icons.two_wheeler_outlined,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Optionnel',
                            style: TextStyle(
                              fontSize: 10,
                              color: _grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _sectionVehiculeOuverte
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: _grey,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aidez clients et système à mieux vous identifier sur le terrain.',
                    style: TextStyle(fontSize: 12, color: _grey),
                  ),
                  const SizedBox(height: 14),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 250),
                    crossFadeState: _sectionVehiculeOuverte
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    firstChild: _carteVehiculeEquipement(),
                    secondChild: const SizedBox(
                      width: double.infinity,
                      height: 0,
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // SECTIONS
  // ════════════════════════════════════════════════════════════════

  Widget _titreSection(String titre, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _blue, size: 18),
        const SizedBox(width: 8),
        Text(
          titre,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: _darkBlue,
          ),
        ),
      ],
    );
  }

  Widget _carteInfosProfil(
    String prenom,
    String nom,
    String telephone,
    String ville,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _ligneInfo(
            Icons.person_outline,
            'Nom complet',
            '$prenom $nom'.trim().isEmpty ? '—' : '$prenom $nom'.trim(),
          ),
          const Divider(height: 20, color: Color(0xFFF0F0F0)),
          _ligneInfo(
            Icons.phone_outlined,
            'Téléphone',
            telephone.isEmpty ? '—' : telephone,
          ),
          const Divider(height: 20, color: Color(0xFFF0F0F0)),
          _ligneInfo(
            Icons.location_city_outlined,
            'Ville',
            ville.isEmpty ? '—' : ville,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Modifier dans mon profil'),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _blue),
                foregroundColor: _blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligneInfo(IconData icon, String label, String valeur) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _grey),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 13, color: _grey)),
        const Spacer(),
        Text(
          valeur,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _darkBlue,
          ),
        ),
      ],
    );
  }

  Widget _carteDocumentIdentite() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _documentDejaEnvoye
              ? const Color(0xFF81C784)
              : Colors.grey.shade200,
          width: _documentDejaEnvoye ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_documentDejaEnvoye) ...[
            Row(
              children: [
                const Icon(Icons.check_circle, color: _green, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Document soumis — en attente de validation',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _green,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFF0F0F0)),
            const SizedBox(height: 12),
            Text(
              'Besoin de le remplacer ?',
              style: TextStyle(fontSize: 12, color: _grey),
            ),
            const SizedBox(height: 10),
          ],
          _selecteurType(
            label: 'Type de document',
            valeur: _typeDocument,
            options: _documents,
            onChanged: (v) => setState(() => _typeDocument = v),
          ),
          const SizedBox(height: 14),
          _zoneUpload(
            file: _documentFile,
            existingUrl: _documentUrl,
            label: 'Photo $_typeDocument (recto-verso)',
            onPrendre: () =>
                _prendrePhoto((f) => setState(() => _documentFile = f)),
            onGalerie: () =>
                _choisirPhotoGalerie((f) => setState(() => _documentFile = f)),
          ),
          if (_documentFile != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isUploadingDocument ? null : _envoyerDocument,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blue,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isUploadingDocument
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Envoyer le document',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _carteVehiculeEquipement() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Indicateur si données déjà chargées
          if (_vehiculeCharge) ...[
            Row(
              children: [
                const Icon(Icons.check_circle, color: _green, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'Données existantes chargées',
                  style: TextStyle(
                    fontSize: 12,
                    color: _green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          _selecteurType(
            label: 'Type de véhicule',
            valeur: _typeVehicule,
            options: _vehicules,
            onChanged: (v) => setState(() => _typeVehicule = v),
          ),
          const SizedBox(height: 14),
          _champTexte(
            controller: _plaqueCtrl,
            label: 'Numéro de plaque',
            hint: 'Ex: 11 BF 2026',
          ),
          const SizedBox(height: 14),
          _zoneUpload(
            file: _photoPlaqueFile,
            existingUrl: _photoPlaqueUrl,
            label: 'Photo de la plaque d\'immatriculation',
            onPrendre: () =>
                _prendrePhoto((f) => setState(() => _photoPlaqueFile = f)),
            onGalerie: () => _choisirPhotoGalerie(
              (f) => setState(() => _photoPlaqueFile = f),
            ),
          ),
          const SizedBox(height: 16),
          _ligneCheckbox(
            valeur: _aSacLivraison,
            titre: 'J\'ai un sac de livraison',
            sousTitre: 'Facilite l\'identification par les clients',
            onChanged: (v) => setState(() => _aSacLivraison = v),
          ),
          const SizedBox(height: 10),
          _ligneCheckbox(
            valeur: _demandeAssurance,
            titre: 'Faire une demande d\'assurance',
            sousTitre: 'Notre équipe vous contactera pour les modalités',
            onChanged: (v) => setState(() => _demandeAssurance = v),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSavingVehicule ? null : _enregistrerVehicule,
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isSavingVehicule
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _vehiculeCharge ? 'Mettre à jour' : 'Enregistrer',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // WIDGETS RÉUTILISABLES
  // ════════════════════════════════════════════════════════════════

  Widget _selecteurType({
    required String label,
    required String valeur,
    required List<String> options,
    required void Function(String) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _darkBlue,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButton<String>(
            value: valeur,
            isExpanded: true,
            underline: const SizedBox(),
            items: options
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ],
    );
  }

  Widget _champTexte({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _darkBlue,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(fontSize: 14, color: _darkBlue),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _zoneUpload({
    required XFile? file,
    String? existingUrl,
    required String label,
    required VoidCallback onPrendre,
    required VoidCallback onGalerie,
  }) {
    final uploadedLocal = file != null;
    final hasExisting = existingUrl != null && existingUrl.isNotEmpty;
    final showImage = uploadedLocal || hasExisting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _darkBlue,
          ),
        ),
        const SizedBox(height: 8),
        if (showImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: uploadedLocal
                ? (kIsWeb
                    ? Image.network(
                        file.path,
                        height: 130,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Image.file(
                        File(file.path),
                        height: 130,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ))
                : Image.network(
                    existingUrl!,
                    height: 130,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.grey.shade300,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.camera_alt_outlined,
                  color: Colors.grey.shade500,
                  size: 28,
                ),
                const SizedBox(height: 6),
                Text(
                  'Aucune photo',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPrendre,
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: Text(showImage ? 'Remplacer' : 'Prendre photo'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _blue),
                  foregroundColor: _blue,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onGalerie,
                icon: const Icon(Icons.photo_library_outlined, size: 16),
                label: const Text('Galerie'),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300),
                  foregroundColor: _grey,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _ligneCheckbox({
    required bool valeur,
    required String titre,
    required String sousTitre,
    required void Function(bool) onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!valeur),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: valeur
              ? _blue.withValues(alpha: 0.06)
              : const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: valeur ? _blue.withValues(alpha: 0.4) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Checkbox(
              value: valeur,
              onChanged: (v) => onChanged(v ?? false),
              activeColor: _blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _darkBlue,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(sousTitre, style: TextStyle(fontSize: 11, color: _grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
