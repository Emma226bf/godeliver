# Politique de Confidentialité — GoDeliver

**Dernière mise à jour :** 17 Octobre 2026  
**Application :** GoDeliver (Android & iOS)  
**Éditeur / Responsable du traitement :** L'équipe GoDeliver  
**Contact Protection des Données :** support@godeliver.app  

---

## 1. Introduction et Champ d'application

La présente Politique de Confidentialité a pour objectif d'informer en toute transparence les utilisateurs (ci-après désignés les « **Utilisateurs** », « **Vous** ») de l'application mobile **GoDeliver** ainsi que de ses services associés sur la manière dont leurs données à caractère personnel sont collectées, traitées, stockées, protégées et partagées.

GoDeliver est une plateforme numérique facilitant la mise en relation entre :
- Les **Acheteurs / Clients** souhaitant commander des repas, courses ou colis ;
- Les **Vendeurs / Commerçants partenaires** proposant leurs produits et services ;
- Les **Livreurs partenaires** effectuant le transport et la livraison des commandes.

Nous nous engageons à respecter scrupuleusement la réglementation applicable relative à la protection des données personnelles, notamment le Règlement Général sur la Protection des Données (RGPD), les exigences du Google Play Store et de l'Apple App Store, ainsi que les lois locales applicables relatives à la protection des données numériques.

En téléchargeant, installant ou utilisant l'application GoDeliver, vous acceptez les pratiques décrites dans la présente politique.

---

## 2. Responsable du Traitement des Données

Le responsable du traitement des données personnelles collectées via l'application GoDeliver est :

- **Entité :** GoDeliver Services
- **Contact e-mail :** `support@godeliver.app` / `privacy@godeliver.app`
- **Délégué à la Protection des Données (DPO) :** Disponible via l'adresse e-mail susmentionnée pour toute question relative à l'exercice de vos droits.

---

## 3. Données Personnelles Collectées

Nous ne collectons que les données strictement adéquates, pertinentes et limitées à ce qui est nécessaire au regard des finalités pour lesquelles elles sont traitées (principe de minimisation des données).

### 3.1. Données communes à tous les Utilisateurs
- **Informations d'identification et de compte :** Nom, prénom, adresse e-mail, numéro de téléphone, mot de passe chiffré (haché de manière sécurisée), photo de profil (facultative).
- **Données techniques et de session :** Identifiant unique d'appareil, modèle et fabricant du smartphone, version du système d'exploitation, adresse IP, jeton d'authentification de session (Supabase Auth), horodatages de connexion.
- **Notifications :** Jeton de notification push (Firebase Cloud Messaging - FCM) afin de vous envoyer les alertes relatives à vos commandes et activités.

### 3.2. Acheteurs / Clients
- **Adresses et points de livraison :** Adresses textuelles, repères, coordonnées GPS exactes ou approximatives pour la livraison.
- **Historique des commandes :** Produits commandés, montants payés, date et heure d'achat, statut de livraison, instructions spécifiques remises au livreur.
- **Évaluations et avis :** Notes attribuées, commentaires sur les commerçants ou les livreurs.
- **Données de paiement :** Montant de la transaction, mode de règlement. *Remarque importante : GoDeliver ne stocke jamais directement vos numéros complets de cartes bancaires ou codes secrets de Mobile Money. Ces données sont traitées de bout en bout par des prestataires de services de paiement agréés et sécurisés.*

### 3.3. Vendeurs / Commerçants
- **Informations professionnelles :** Nom commercial de l'établissement, raison sociale, numéro d'identification fiscale (IFU / NIF / RCS), adresse physique du commerce, numéro de téléphone professionnel.
- **Catalogue de produits :** Photographies des articles, descriptions, tarifs, disponibilités.
- **Coordonnées de versement :** Coordonnées bancaires (RIB / IBAN) ou numéros de compte Mobile Money pour le reversement des fonds des ventes.

### 3.4. Livreurs Partenaires
- **Documents d'identité et vérification (KYC) :** Copie de la pièce d'identité officielle (CNI ou passeport), permis de conduire, certificat d'immatriculation du véhicule, assurance en vigueur.
- **Informations sur le véhicule :** Type de moyen de transport (moto, scooter, vélo, automobile), plaque d'immatriculation, couleur.
- **Données financières :** Informations bancaires ou de portefeuille électronique pour percevoir les gains de livraison.
- **Historique de travail :** Courses acceptées, refusées, livrées, kilomètres parcourus, notes reçues.

---

## 4. Données de Géolocalisation (Spécifications Google Play & Apple)

La géolocalisation constitue une composante essentielle du service GoDeliver pour assurer l'acheminement physique des colis et repas.

### 4.1. Pour les Acheteurs
- **Utilisation en avant-plan :** Votre position GPS est sollicitée lorsque l'application est active afin de vous proposer les commerces à proximité et de pré-remplir avec précision l'adresse de livraison.
- Nous ne suivons pas votre position lorsque l'application est fermée.

### 4.2. Pour les Livreurs Partenaires
- **Utilisation en avant-plan et en arrière-plan :** Lorsque le livreur active son statut **« En ligne »** ou est assigné à une course active, GoDeliver collecte les données de géolocalisation précises, **y compris lorsque l'application est fermée ou fonctionne en arrière-plan**.
- **Finalités du suivi en arrière-plan du livreur :**
  1. Permettre l'attribution algorithmique intelligente des courses les plus proches de sa position actuelle ;
  2. Permettre au client acheteur et au commerçant de suivre en temps réel la progression de la livraison sur la carte ;
  3. Garantir la sécurité du coursier, la vérification du trajet parcouru et la résolution d'éventuels litiges de livraison.
- **Arrêt de la collecte :** Dès que le livreur passe son statut sur **« Hors ligne »** ou qu'il se déconnecte, toute collecte de géolocalisation en arrière-plan est immédiatement et intégralement interrompue.

---

## 5. Autorisations et Permissions sur l'Appareil

GoDeliver peut vous demander l'accès aux permissions suivantes sur votre smartphone, toujours sous réserve de votre consentement explicite :
- **Localisation (ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION) :** Nécessaire pour la sélection d'adresses, le calcul d'itinéraires et le suivi de livraison.
- **Appareil photo (CAMERA) :** Utilisé pour capturer des photos de profil, scanner des documents administratifs (vendeurs / livreurs), prendre des photos de produits ou immortaliser une preuve de livraison.
- **Galerie & Stockage (READ_EXTERNAL_STORAGE / READ_MEDIA_IMAGES) :** Pour importer des photos existantes et sauvegarder les factures/reçus au format PDF.
- **Notifications Push (POST_NOTIFICATIONS) :** Pour recevoir des alertes critiques concernant l'évolution de vos commandes, l'arrivée du livreur ou de nouveaux messages.

---

## 6. Finalités et Bases Légales du Traitement

| Finalité du traitement | Catégories de données | Base légale |
| :--- | :--- | :--- |
| Création et gestion du compte utilisateur | Nom, prénom, téléphone, e-mail | **Exécution du contrat** (CGU) |
| Gestion des commandes, livraisons et acheminement | Adresses, géolocalisation, historique d'achats | **Exécution du contrat** |
| Attribution des courses aux livreurs et suivi en direct | Position GPS (avant-plan et arrière-plan livreur) | **Exécution du contrat** & **Consentement** |
| Facturation, paiements et reversements aux partenaires | Données de transaction, coordonnées de versement | **Exécution du contrat** & **Obligation légale** |
| Vérification d'identité et sécurité des prestataires (KYC) | Documents d'identité, permis, cartes grises | **Obligation légale** & **Intérêt légitime** |
| Envoi de notifications push liées aux commandes | Jeton FCM, identifiant utilisateur | **Exécution du contrat** & **Consentement** |
| Lutte contre la fraude, litiges et sécurité de la plateforme | Données techniques, logs de transaction, coordonnées | **Intérêt légitime** |
| Assistance utilisateur et support technique | Messages, réclamations, historique client | **Exécution du contrat** |

---

## 7. Partage et Destinataires des Données

Vos données personnelles ne sont **JAMAIS VENDUES, LOUÉES OU COMMERCIALISÉES À DES TIERS**.

Elles ne sont transmises qu'aux entités suivantes, strictement dans le cadre du service :

1. **Entre les Utilisateurs de la transaction :**
   - L'acheteur voit le prénom, la photo et la position en direct du livreur assigné à sa commande.
   - Le livreur a accès au nom, à l'adresse de livraison et au numéro de téléphone de l'acheteur afin de le joindre pour la remise de la commande.
   - Le vendeur a accès au récapitulatif de la commande, au prénom de l'acheteur et à l'identité du livreur venant récupérer le paquet.

2. **Sous-traitants techniques et prestataires de services :**
   - **Supabase Inc. :** Fournisseur d'infrastructure cloud, gestion de base de données sécurisée, authentification et stockage chiffré des fichiers.
   - **Google Firebase (FCM) :** Acheminement des notifications push sur vos terminaux mobiles.
   - **Fournisseurs de cartographie (OpenStreetMap / Tuiles cartographiques) :** Affichage visuel des cartes et calcul des distances.
   - **Partenaires de paiement et agrégateurs financiers :** Traitement des paiements sécurisés et des virements bancaires/mobiles.

3. **Obligations légales :**
   - Vos données peuvent être communiquées aux autorités administratives, judiciaires ou policières compétentes uniquement sur réquisition légale formelle ou décision de justice.

---

## 8. Sécurité et Chiffrement des Données

GoDeliver met en œuvre des mesures de sécurité techniques et organisationnelles conformes aux standards de l'industrie pour prémunir vos données contre toute destruction, perte, altération, divulgation ou accès non autorisé :
- Chiffrement systématique de toutes les communications réseau via le protocole **HTTPS / TLS** ;
- Hachage cryptographique robuste de tous les mots de passe ;
- Politiques strictes de contrôle d'accès au niveau des lignes de la base de données (**Row Level Security - RLS**) garantissant qu'un utilisateur ne peut accéder qu'aux données qui lui sont expressément autorisées ;
- Stockage sécurisé des pièces justificatives avec accès restreint et temporisé ;
- Surveillance continue contre les accès illicites et les vulnérabilités.

---

## 9. Durée de Conservation des Données

Nous conservons vos données personnelles uniquement pendant la durée nécessaire à la réalisation des finalités pour lesquelles elles ont été collectées :
- **Données de compte actif :** Conservées tant que votre compte utilisateur demeure actif.
- **Données de géolocalisation en temps réel :** Les coordonnées de trajet instantanées sont purgées ou anonymisées après la clôture de la livraison, à l'exception des données nécessaires à la facturation du kilométrage.
- **Données de facturation et de commandes :** Archivées pendant une durée de **5 à 10 ans**, conformément aux obligations légales, comptables et fiscales applicables.
- **Documents KYC des livreurs et vendeurs :** Conservés pendant toute la durée du partenariat, puis archivés conformément aux délais légaux de prescription.
- **Comptes inactifs :** Les comptes inactifs depuis plus de 24 mois font l'objet d'un avertissement par e-mail avant anonymisation ou suppression définitive.

---

## 10. Vos Droits et Modalités d'Exercice

Conformément à la législation applicable en matière de protection des données, vous disposez des droits suivants :
- **Droit d'accès :** Obtenir la confirmation que des données vous concernant sont traitées et en recevoir une copie lisible.
- **Droit de rectification :** Modifier ou corriger directement vos informations inexactes depuis votre profil in-app ou sur simple demande.
- **Droit à l'effacement (« Droit à l'oubli ») :** Exiger la suppression définitive de vos données personnelles et de votre compte.
- **Droit à la limitation du traitement :** Demander le gel temporaire du traitement de certaines de vos données dans les cas prévus par la loi.
- **Droit à la portabilité :** Recevoir vos données fournies dans un format structuré, couramment utilisé et lisible par machine.
- **Droit d'opposition :** Vous opposer à tout moment au traitement de vos données pour des motifs légitimes.
- **Droit de retrait du consentement :** Révoquer à tout moment vos autorisations (notamment la géolocalisation, l'accès à la caméra ou les notifications push) directement depuis les paramètres de votre smartphone.

Pour exercer vos droits, contactez-nous à : **`support@godeliver.app`**. Nous répondrons à votre demande dans un délai maximal de **30 jours**.

---

## 11. Procédure de Suppression de Compte et de Données (Conformité Google Play & App Store)

GoDeliver offre une procédure simple, transparente et accessible pour supprimer votre compte et les données associées :

### Méthode 1 : Directement depuis l'application
1. Ouvrez l'application **GoDeliver** ;
2. Rendez-vous dans **Profil** ou **Paramètres** ;
3. Appuyez sur **« Sécurité & Confidentialité »** puis sur **« Supprimer mon compte »** ;
4. Confirmez votre choix. Votre compte sera instantanément désactivé et vos données personnelles supprimées ou anonymisées sous 30 jours.

### Méthode 2 : Par e-mail ou demande en ligne
Vous pouvez formuler votre demande par courrier électronique à **`support@godeliver.app`** avec l'objet *« Demande de suppression de compte »*, en précisant l'adresse e-mail ou le numéro de téléphone lié à votre compte. 

*Remarque : Certaines données relatives aux factures et transactions financières seront conservées sous forme d'archives protégées pour se conformer aux obligations fiscales et comptables légales en vigueur.*

---

## 12. Protection des Mineurs

L'application GoDeliver n'est pas destinée aux mineurs de moins de 16 ans. Nous ne collectons pas sciemment de données auprès d'enfants. Si nous constatons qu'un mineur nous a fourni des données personnelles sans l'accord préalable de ses représentants légaux, nous prendrons sans délai les mesures nécessaires pour clôturer le compte et supprimer ces données.

---

## 13. Modifications de la Politique de Confidentialité

Nous nous réservons le droit d'actualiser la présente Politique de Confidentialité afin de refléter l'évolution de nos services, des technologies ou des exigences légales.  
En cas de modification substantielle, vous en serez informé par une notification au sein de l'application mobile ou par courrier électronique avant l'entrée en vigueur de la nouvelle version. Votre utilisation continue de GoDeliver après publication atteste de votre acceptation des nouvelles dispositions.

---

## 14. Contact et Réclamations

Pour toute question, remarque, suggestion ou réclamation concernant la présente Politique de Confidentialité ou le traitement de vos données par GoDeliver, vous pouvez nous contacter :
- **Par e-mail :** `support@godeliver.app` ou `privacy@godeliver.app`
- **Via le support in-app :** Section « Aide & Support » de l'application GoDeliver.

Si vous estimez, après nous avoir contactés, que vos droits ne sont pas respectés, vous avez le droit d'introduire une réclamation auprès de l'autorité nationale de protection des données compétente.
