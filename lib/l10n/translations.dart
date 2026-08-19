import '../services/app_settings.dart';

/// Système de traduction FR/EN pour GoDeliver.
///
/// Utilisation simple :  T.home, T.profile, T.logout, etc.
/// La variable globale [T] retourne toujours les traductions
/// dans la langue actuellement sélectionnée via appSettings.
class Translations {
  final String languageCode;
  const Translations(this.languageCode);

  bool get isFr => languageCode == 'fr';

  // ── Navigation / Général ──────────────────────────────────
  String get home              => isFr ? 'Accueil'            : 'Home';
  String get profile           => isFr ? 'Profil'             : 'Profile';
  String get myProfile         => isFr ? 'Mon Profil'         : 'My Profile';
  String get settings          => isFr ? 'Paramètres'         : 'Settings';
  String get notifications     => isFr ? 'Notifications'      : 'Notifications';
  String get language          => isFr ? 'Langue'             : 'Language';
  String get theme             => isFr ? 'Thème'              : 'Theme';
  String get lightTheme        => isFr ? 'Clair'              : 'Light';
  String get darkTheme         => isFr ? 'Sombre'             : 'Dark';
  String get french            => isFr ? 'Français'           : 'French';
  String get english           => isFr ? 'Anglais'            : 'English';
  String get logout            => isFr ? 'Se déconnecter'     : 'Logout';
  String get save              => isFr ? 'Enregistrer'        : 'Save';
  String get cancel            => isFr ? 'Annuler'            : 'Cancel';
  String get confirm           => isFr ? 'Confirmer'          : 'Confirm';
  String get loading           => isFr ? 'Chargement...'      : 'Loading...';
  String get error             => isFr ? 'Erreur'             : 'Error';
  String get success           => isFr ? 'Succès'             : 'Success';
  String get search            => isFr ? 'Rechercher...'      : 'Search...';
  String get noData            => isFr ? 'Aucune donnée'      : 'No data';
  String get yes               => isFr ? 'Oui'                : 'Yes';
  String get no                => isFr ? 'Non'                : 'No';
  String get close             => isFr ? 'Fermer'             : 'Close';
  String get delete            => isFr ? 'Supprimer'          : 'Delete';
  String get edit              => isFr ? 'Modifier'           : 'Edit';
  String get add               => isFr ? 'Ajouter'            : 'Add';
  String get back              => isFr ? 'Retour'             : 'Back';
  String get next              => isFr ? 'Suivant'            : 'Next';
  String get finish            => isFr ? 'Terminer'           : 'Finish';
  String get send              => isFr ? 'Envoyer'            : 'Send';
  String get share             => isFr ? 'Partager'           : 'Share';
  String get filter            => isFr ? 'Filtrer'            : 'Filter';
  String get sort              => isFr ? 'Trier'              : 'Sort';
  String get refresh           => isFr ? 'Actualiser'         : 'Refresh';
  String get retry             => isFr ? 'Réessayer'          : 'Retry';
  String get skip              => isFr ? 'Passer'             : 'Skip';
  String get apply             => isFr ? 'Appliquer'          : 'Apply';
  String get reset             => isFr ? 'Réinitialiser'      : 'Reset';
  String get seeAll            => isFr ? 'Voir tout'          : 'See all';
  String get seeMore           => isFr ? 'Voir plus'          : 'See more';
  String get seeLess           => isFr ? 'Voir moins'         : 'See less';

  // ── Profil commun ─────────────────────────────────────────
  String get editProfile       => isFr ? 'Modifier profil'         : 'Edit profile';
  String get editInfo          => isFr ? 'Modifier vos informations': 'Edit your information';
  String get fullName          => isFr ? 'Nom complet'             : 'Full name';
  String get firstName         => isFr ? 'Prénom'                  : 'First name';
  String get lastName          => isFr ? 'Nom de famille'          : 'Last name';
  String get phone             => isFr ? 'Téléphone'               : 'Phone';
  String get email             => isFr ? 'Email'                   : 'Email';
  String get address           => isFr ? 'Adresse'                 : 'Address';
  String get city              => isFr ? 'Ville'                   : 'City';
  String get photo             => isFr ? 'Photo de profil'         : 'Profile photo';
  String get changePhoto       => isFr ? 'Changer la photo'        : 'Change photo';
  String get coverPhoto        => isFr ? 'Photo de couverture'     : 'Cover photo';
  String get notifEnabled      => isFr ? 'Notifications activées'  : 'Notifications enabled';
  String get preferences       => isFr ? 'Préférences'             : 'Preferences';
  String get support           => isFr ? 'Support Assistance'      : 'Support';
  String get contactSupport    => isFr ? 'Contact support'         : 'Contact support';
  String get helpCenter        => isFr ? "Centre d'aide"           : 'Help Center';
  String get active            => isFr ? 'Actif'                   : 'Active';
  String get change            => isFr ? 'Changer'                 : 'Switch';
  String get myAccounts        => isFr ? 'Mes comptes GoDeliver'   : 'My GoDeliver accounts';
  String get multiAccountsActive => isFr
      ? 'comptes actifs sur cet appareil'
      : 'active accounts on this device';
  String get activateMoreAccounts => isFr
      ? 'Activez plus de comptes via "Évoluer sur GoDeliver".'
      : 'Activate more accounts via "Grow on GoDeliver".';
  String get password          => isFr ? 'Mot de passe'            : 'Password';
  String get currentPassword   => isFr ? 'Mot de passe actuel'     : 'Current password';
  String get newPassword       => isFr ? 'Nouveau mot de passe'    : 'New password';
  String get confirmPassword   => isFr ? 'Confirmer le mot de passe': 'Confirm password';
  String get forgotPassword    => isFr ? 'Mot de passe oublié ?'   : 'Forgot password?';
  String get changePassword    => isFr ? 'Changer le mot de passe' : 'Change password';
  String get themeMode         => isFr ? 'Mode'                    : 'Mode';
  String get themeLight        => isFr ? 'Mode Clair'              : 'Light Mode';
  String get themeDark         => isFr ? 'Mode Sombre'             : 'Dark Mode';

  // ── Authentification ──────────────────────────────────────
  String get login             => isFr ? 'Connexion'               : 'Login';
  String get register          => isFr ? 'Inscription'             : 'Register';
  String get signUp            => isFr ? "S'inscrire"              : 'Sign up';
  String get signIn            => isFr ? 'Se connecter'            : 'Sign in';
  String get loginWith         => isFr ? 'Se connecter avec'       : 'Login with';
  String get createAccount     => isFr ? 'Créer un compte'         : 'Create an account';
  String get alreadyHaveAccount => isFr ? 'Déjà un compte ?'      : 'Already have an account?';
  String get dontHaveAccount   => isFr ? 'Pas encore de compte ?'  : "Don't have an account?";
  String get loginFailed       => isFr ? 'Échec de la connexion'   : 'Login failed';
  String get invalidCredentials => isFr ? 'Identifiants invalides' : 'Invalid credentials';
  String get emailRequired     => isFr ? 'Email requis'            : 'Email required';
  String get passwordRequired  => isFr ? 'Mot de passe requis'     : 'Password required';
  String get emailInvalid      => isFr ? 'Email invalide'          : 'Invalid email';
  String get passwordTooShort  => isFr ? 'Mot de passe trop court' : 'Password too short';
  String get termsAccept       => isFr ? "J'accepte les CGU"       : 'I accept the Terms';
  String get welcome           => isFr ? 'Bienvenue'               : 'Welcome';
  String get welcomeBack       => isFr ? 'Bon retour !'            : 'Welcome back!';

  // ── Profil Acheteur ───────────────────────────────────────
  String get buyer             => isFr ? 'Acheteur'                : 'Buyer';
  String get browseProducts    => isFr ? 'Parcourir et acheter des produits' : 'Browse and buy products';
  String get subscription      => isFr ? 'Abonnement'              : 'Subscription';
  String get payments          => isFr ? 'Paiements'               : 'Payments';
  String get feedback          => isFr ? 'Feedback'                : 'Feedback';
  String get orderHistory      => isFr ? 'Historique de mes commandes' : 'My order history';
  String get becomeDelivery    => isFr ? 'Devenir Livreur'         : 'Become a Driver';
  String get becomeDeliveryDesc => isFr ? 'Livrez et gagnez'       : 'Deliver and earn';
  String get becomeSeller      => isFr ? 'Devenir Vendeur'         : 'Become a Seller';
  String get becomeSellerDesc  => isFr ? 'Ouvrez votre boutique'   : 'Open your shop';
  String get evolveOnGoDeliver => isFr ? 'Évoluer sur GoDeliver'   : 'Grow on GoDeliver';
  String get evolveDesc        => isFr ? "Gagnez de l'argent en rejoignant notre réseau"
                                       : 'Earn money by joining our network';
  String get cart              => isFr ? 'Panier'                  : 'Cart';
  String get favorites         => isFr ? 'Favoris'                 : 'Favorites';
  String get myOrders          => isFr ? 'Mes commandes'           : 'My orders';
  String get tracking          => isFr ? 'Suivi'                   : 'Tracking';
  String get deliveryRequest   => isFr ? 'Demande de livraison'    : 'Delivery request';
  String get alerts            => isFr ? 'Alertes'                 : 'Alerts';

  // ── Profil Livreur ────────────────────────────────────────
  String get driver            => isFr ? 'Livreur'                 : 'Delivery Driver';
  String get deliveries        => isFr ? 'Effectuer des livraisons': 'Make deliveries';
  String get balance           => isFr ? 'Solde'                   : 'Balance';
  String get paymentHistory    => isFr ? 'Historique paiements'    : 'Payment history';
  String get paymentMethods    => isFr ? 'Méthodes de paiement'    : 'Payment methods';
  String get available         => isFr ? 'Disponible'              : 'Available';
  String get busy              => isFr ? 'Occupé'                  : 'Busy';
  String get deliveryZone      => isFr ? 'Zone de livraison'       : 'Delivery zone';
  String get myDocuments       => isFr ? 'Mes documents'           : 'My documents';
  String get myStats           => isFr ? 'Mes statistiques'        : 'My statistics';
  String get driverManagement  => isFr ? 'Gestion livreur'         : 'Driver management';
  String get level             => isFr ? 'Niveau'                  : 'Level';
  String get beginner          => isFr ? 'Débutant'                : 'Beginner';
  String get confirmed         => isFr ? 'Confirmé'                : 'Confirmed';
  String get expert            => isFr ? 'Expert'                  : 'Expert';
  String get disconnection     => isFr ? 'Déconnexion'             : 'Disconnect';
  String get manageWallet      => isFr ? 'Gérer'                   : 'Manage';
  String get recharge          => isFr ? 'Recharger'               : 'Recharge';
  String get withdraw          => isFr ? 'Retirer'                 : 'Withdraw';
  String get myWallet          => isFr ? 'Mon Portefeuille'        : 'My Wallet';
  String get availableBalance  => isFr ? 'Solde disponible'        : 'Available balance';
  String get newDeliveries     => isFr ? 'Nouvelles demandes !'    : 'New requests!';
  String get tapToRespond      => isFr ? 'Appuyez pour voir et répondre' : 'Tap to see and respond';
  String get dailyObjective    => isFr ? 'Objectif journalier'     : 'Daily objective';
  String get inProgress        => isFr ? 'En cours'                : 'In progress';
  String get requests          => isFr ? 'Demandes'                : 'Requests';
  String get history           => isFr ? 'Historiques'             : 'History';
  String get gifts             => isFr ? 'Cadeaux'                 : 'Gifts';

  // ── Profil Vendeur ────────────────────────────────────────
  String get seller            => isFr ? 'Vendeur'                 : 'Seller';
  String get manageShop        => isFr ? 'Gérer votre boutique'    : 'Manage your shop';
  String get shopSettings      => isFr ? 'Paramètres boutique'     : 'Shop settings';
  String get manageProducts    => isFr ? 'Gérer mes produits'      : 'Manage my products';
  String get salesReports      => isFr ? 'Rapports de ventes'      : 'Sales reports';
  String get myShop            => isFr ? 'Ma Boutique'             : 'My Shop';
  String get wallet            => isFr ? 'Portefeuille'            : 'Wallet';
  String get transactionHistory => isFr ? 'Historique des transactions' : 'Transaction history';
  String get withdrawMethods   => isFr ? 'Méthodes de retrait'     : 'Withdrawal methods';
  String get accountAndPayments => isFr ? 'Compte & Paiements'     : 'Account & Payments';
  String get slogan            => isFr ? 'Slogan'                  : 'Slogan';
  String get products          => isFr ? 'Produits'                : 'Products';
  String get sales             => isFr ? 'Ventes'                  : 'Sales';
  String get shopName          => isFr ? 'Nom de la boutique'      : 'Shop name';
  String get category          => isFr ? 'Catégorie'               : 'Category';
  String get price             => isFr ? 'Prix'                    : 'Price';
  String get stock             => isFr ? 'Stock'                   : 'Stock';
  String get description       => isFr ? 'Description'             : 'Description';
  String get publishedProducts => isFr ? 'Produits publiés'        : 'Published products';
  String get draftProducts     => isFr ? 'Brouillons'              : 'Drafts';
  String get addProduct        => isFr ? 'Ajouter un produit'      : 'Add product';
  String get editProduct       => isFr ? 'Modifier le produit'     : 'Edit product';
  String get deleteProduct     => isFr ? 'Supprimer le produit'    : 'Delete product';
  String get orderManagement   => isFr ? 'Gestion des commandes'   : 'Order management';
  String get pendingOrders     => isFr ? 'Commandes en attente'    : 'Pending orders';
  String get acceptedOrders    => isFr ? 'Commandes acceptées'     : 'Accepted orders';
  String get deliveredOrders   => isFr ? 'Commandes livrées'       : 'Delivered orders';
  String get announcements     => isFr ? 'Annonces'                : 'Announcements';

  // ── Accueil / Catalogue ───────────────────────────────────
  String get searchProduct     => isFr ? 'Rechercher un produit...' : 'Search a product...';
  String get nearYou           => isFr ? 'Populaires près de vous' : 'Popular near you';
  String get addToCart         => isFr ? 'Panier'                  : 'Cart';
  String get unavailable       => isFr ? 'Indisponible'            : 'Unavailable';
  String get inStock           => isFr ? 'En stock'                : 'In stock';
  String get lowStock          => isFr ? 'Stock faible'            : 'Low stock';
  String get outOfStock        => isFr ? 'Rupture de stock'        : 'Out of stock';
  String get newProduct        => isFr ? 'Nouveau'                 : 'New';
  String get all               => isFr ? 'Tout'                    : 'All';
  String get clothes           => isFr ? 'Vêtements'               : 'Clothes';
  String get electronics       => isFr ? 'Électro-ménager'         : 'Electronics';
  String get textile           => isFr ? 'Textile'                 : 'Textile';
  String get food              => isFr ? 'Aliments'                : 'Food';
  String get services          => isFr ? 'Services'                : 'Services';
  String get freeDelivery      => isFr ? 'Livraison gratuite'      : 'Free delivery';
  String get promoToday        => isFr ? 'Offre du jour 🔥'        : "Today's deal 🔥";
  String get newCollection     => isFr ? 'Nouveautés ✨'           : 'New arrivals ✨';
  String get fastService       => isFr ? 'Service rapide 🛵'       : 'Fast service 🛵';

  // ── Notifications ─────────────────────────────────────────
  String get orderAccepted     => isFr ? 'Commande acceptée ✅'    : 'Order accepted ✅';
  String get orderRefused      => isFr ? 'Commande refusée ❌'     : 'Order refused ❌';
  String get driverOnTheWay    => isFr ? 'Livreur en route 🚀'     : 'Driver on the way 🚀';
  String get orderDelivered    => isFr ? 'Livraison reçue 📦'      : 'Order delivered 📦';
  String get newOrder          => isFr ? 'Nouvelle commande 🛒'    : 'New order 🛒';
  String get paymentReceived   => isFr ? 'Paiement reçu 💰'        : 'Payment received 💰';
  String get newDeliveryRequest => isFr ? 'Nouvelle demande 🛵'    : 'New delivery request 🛵';
  String get requestCancelled  => isFr ? 'Demande annulée ❌'      : 'Request cancelled ❌';
  String get markAllRead       => isFr ? 'Tout marquer comme lu'   : 'Mark all as read';
  String get noNotifications   => isFr ? 'Aucune notification'     : 'No notifications';

  // ── Livraison / Commandes ─────────────────────────────────
  String get orderStatus       => isFr ? 'Statut de la commande'   : 'Order status';
  String get pending           => isFr ? 'En attente'              : 'Pending';
  String get inTransit         => isFr ? 'En transit'              : 'In transit';
  String get delivered         => isFr ? 'Livré'                   : 'Delivered';
  String get cancelled         => isFr ? 'Annulé'                  : 'Cancelled';
  String get refused           => isFr ? 'Refusé'                  : 'Refused';
  String get deliveryAddress   => isFr ? 'Adresse de livraison'    : 'Delivery address';
  String get estimatedTime     => isFr ? 'Temps estimé'            : 'Estimated time';
  String get confirmDelivery   => isFr ? 'Confirmer la livraison'  : 'Confirm delivery';
  String get confirmationCode  => isFr ? 'Code de confirmation'    : 'Confirmation code';
  String get enterCode         => isFr ? 'Entrez le code à 6 chiffres' : 'Enter the 6-digit code';
  String get invalidCode       => isFr ? 'Code invalide'           : 'Invalid code';
  String get deliveryAmount    => isFr ? 'Montant de la livraison' : 'Delivery amount';
  String get accept            => isFr ? 'Accepter'                : 'Accept';
  String get refuse            => isFr ? 'Refuser'                 : 'Refuse';
  String get callDriver        => isFr ? 'Appeler le livreur'      : 'Call driver';
  String get chatDriver        => isFr ? 'Contacter le livreur'    : 'Chat with driver';
  String get trackDelivery     => isFr ? 'Suivre la livraison'     : 'Track delivery';

  // ── Paiement / Finance ────────────────────────────────────
  String get totalAmount       => isFr ? 'Montant total'           : 'Total amount';
  String get subtotal          => isFr ? 'Sous-total'              : 'Subtotal';
  String get deliveryFee       => isFr ? 'Frais de livraison'      : 'Delivery fee';
  String get tax               => isFr ? 'Taxes'                   : 'Tax';
  String get discount          => isFr ? 'Remise'                  : 'Discount';
  String get pay               => isFr ? 'Payer'                   : 'Pay';
  String get payWith           => isFr ? 'Payer avec'              : 'Pay with';
  String get orangeMoney       => isFr ? 'Orange Money'            : 'Orange Money';
  String get moovMoney         => isFr ? 'Moov Money'              : 'Moov Money';
  String get bankCard          => isFr ? 'Carte bancaire'          : 'Bank card';
  String get bankAccount       => isFr ? 'Compte bancaire'         : 'Bank account';
  String get rechargeAccount   => isFr ? 'Recharger le compte'     : 'Recharge account';
  String get withdrawFunds     => isFr ? 'Retirer des fonds'       : 'Withdraw funds';
  String get confirmAmount     => isFr ? 'Confirmer le montant'    : 'Confirm amount';
  String get amountToWithdraw  => isFr ? 'Montant à retirer (FCFA)': 'Amount to withdraw (FCFA)';
  String get amountToRecharge  => isFr ? 'Montant à recharger (FCFA)': 'Amount to recharge (FCFA)';
  String get transactionSuccess => isFr ? 'Transaction réussie !'  : 'Transaction successful!';
  String get transactionFailed => isFr ? 'Transaction échouée'     : 'Transaction failed';

  // ── Messages / Chat ───────────────────────────────────────
  String get messages          => isFr ? 'Messages'                : 'Messages';
  String get newMessage        => isFr ? 'Nouveau message'         : 'New message';
  String get typeMessage       => isFr ? 'Écrire un message...'    : 'Type a message...';
  String get sendMessage       => isFr ? 'Envoyer'                 : 'Send';
  String get online            => isFr ? 'En ligne'                : 'Online';
  String get offline           => isFr ? 'Hors ligne'              : 'Offline';
  String get lastSeen          => isFr ? 'Vu en dernier'           : 'Last seen';
  String get noMessages        => isFr ? 'Aucun message'           : 'No messages';
  String get startConversation => isFr ? 'Démarrer une conversation': 'Start a conversation';

  // ── Reclamations ──────────────────────────────────────────
  String get complaint         => isFr ? 'Réclamation'             : 'Complaint';
  String get submitComplaint   => isFr ? 'Soumettre une réclamation': 'Submit a complaint';
  String get complaintReason   => isFr ? 'Motif de la réclamation' : 'Reason for complaint';
  String get complaintSent     => isFr ? 'Réclamation envoyée'     : 'Complaint sent';
  String get absenceJustification => isFr ? 'Justification d\'absence' : 'Absence justification';

  // ── Inscription ───────────────────────────────────────────
  String get personalInfo      => isFr ? 'Informations personnelles': 'Personal information';
  String get vehicleInfo       => isFr ? 'Informations véhicule'   : 'Vehicle information';
  String get shopInfo          => isFr ? 'Informations boutique'   : 'Shop information';
  String get documentUpload    => isFr ? 'Upload des documents'    : 'Document upload';
  String get idCard            => isFr ? 'Carte d\'identité (CNIB)': 'ID Card (CNIB)';
  String get driverLicense     => isFr ? 'Permis de conduire'      : 'Driver\'s license';
  String get vehiclePhoto      => isFr ? 'Photo du véhicule'       : 'Vehicle photo';
  String get vehicleType       => isFr ? 'Type de véhicule'        : 'Vehicle type';
  String get licensePlate      => isFr ? 'Plaque d\'immatriculation': 'License plate';
  String get hasDeliveryBag    => isFr ? 'Sac de livraison'        : 'Delivery bag';
  String get requestInsurance  => isFr ? 'Demande d\'assurance'    : 'Insurance request';
  String get locateShop        => isFr ? 'Localiser ma boutique'   : 'Locate my shop';
  String get shopLocated       => isFr ? 'Boutique localisée ✓'    : 'Shop located ✓';

  // ── Salutation (GreetingHelper) ───────────────────────────
  String get goodMorning       => isFr ? 'Bonjour'                 : 'Good morning';
  String get goodAfternoon     => isFr ? 'Bon après-midi'          : 'Good afternoon';
  String get goodEvening       => isFr ? 'Bonsoir'                 : 'Good evening';

  // ── Thème / Langue — messages SnackBar ───────────────────
  String get languageChangedToEn => isFr ? 'Langue changée en Anglais' : 'Language changed to English';
  String get languageChangedToFr => isFr ? 'Langue changée en Français': 'Language changed to French';
  String get themeChangedToDark  => isFr ? 'Thème sombre activé'       : 'Dark mode activated';
  String get themeChangedToLight => isFr ? 'Thème clair activé'        : 'Light mode activated';

  // ── Divers ────────────────────────────────────────────────
  String get version           => isFr ? 'Version'                 : 'Version';
  String get appName           => 'GoDeliver';
  String get fcfa              => 'FCFA';
  String get ouagadougou       => 'Ouagadougou';
  String get burkinaFaso       => 'Burkina Faso';
  String get km                => isFr ? 'km'                      : 'km';
  String get minutes           => isFr ? 'min'                     : 'min';
  String get hours             => isFr ? 'h'                       : 'h';
  String get days              => isFr ? 'jours'                   : 'days';
  String get today             => isFr ? "Aujourd'hui"             : 'Today';
  String get yesterday         => isFr ? 'Hier'                    : 'Yesterday';
  String get week              => isFr ? 'Semaine'                 : 'Week';
  String get month             => isFr ? 'Mois'                    : 'Month';
  String get year              => isFr ? 'Année'                   : 'Year';
}

/// Instance globale — toujours dans la langue sélectionnée par l'utilisateur
Translations get T => Translations(appSettings.languageCode);