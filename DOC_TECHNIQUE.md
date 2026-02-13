# Documentation Technique - EventEase

## 📱 Présentation Générale
**EventEase** est une application mobile de gestion d'événements développée avec **Flutter**. Elle permet aux utilisateurs de créer, modifier, supprimer et partager des événements, avec un système de rappels intelligents (notifications et alarmes).

---

## 🛠 Outils & Technologies
- **Framework** : Flutter (Dart)
- **Backend** : Firebase Realtime Database (Stockage des données en temps réel)
- **Authentification** : Firebase Auth (Gestion des comptes utilisateurs)
- **Stockage Local** : SQLite (`sqflite`) - Utilisé pour la persistance locale.
- **Navigation** : `go_router` (Gestion moderne des routes et Deep Linking)
- **Gestion d'État** : `provider`
- **Notifications** : `flutter_local_notifications`
- **Alarmes** : `alarm` (Pour des rappels style réveil)
- **Partage** : `share_plus`

---

## 📂 Structure du Code (`lib/`)

### 📦 `models/`
- **`event.dart`** : Définit la structure d'un objet "Événement". Contient les méthodes de conversion (To/From Map) pour Firebase et SQLite.

### 🔌 `providers/`
*Gère l'état global et la logique métier de l'application.*
- **`user_provider.dart`** : Stocke les informations de l'utilisateur connecté (UID, nom, email).
- **`event_provider.dart`** : Le cœur de l'application. Gère la liste des événements, les filtres (Pro/Perso), et la programmation automatique des rappels lors d'un ajout.
- **`settings_provider.dart`** : Gère la langue (FR/EN) et les préférences globales.
- **`theme_provider.dart`** : Gère le mode sombre/clair.

### 🖥️ `screens/` (Les Pages)
- **`login_screen.dart`** & **`signup_screen.dart`** : Authentification des utilisateurs.
- **`home_screen.dart`** : Dashboard principal avec affichage des événements par cartes interactives.
- **`calendar_screen.dart`** : Vue calendrier via `table_calendar` pour visualiser les événements par date.
- **`event_details_screen.dart`** : Détails complets d'un événement et option de partage.
- **`add_event_screen.dart`** : Formulaire de création/modification (Titre, Lieu, Date, Rappel personnalisé).
- **`profile_screen.dart`** : Profil utilisateur et personnalisation.
- **`reminders_screen.dart`** : Historique des rappels.

### ⚙️ `services/`
- **`auth_service.dart`** : Interface avec Firebase Auth.
- **`database_service.dart`** : Interface de lecture/écriture avec Firebase Realtime Database.
- **`notification_service.dart`** : Configuration système des notifications Android/iOS.
- **`alarm_service.dart`** : Logique de déclenchement des alarmes sonores.

### 🗄️ `database/`
- **`database_helper.dart`** : Gestionnaire de la base de données SQLite locale pour le stockage hors-ligne.

---

## 🚀 Fonctions Spécifiques & Innovation

### 1. Partage via Lien (Deep Linking)
L'application génère des liens personnalisés `eventease://event/ID`. Si un utilisateur clique dessus (via WhatsApp, SMS, etc.), l'application s'ouvre automatiquement sur les détails de l'événement grâce à l'intégration des **URL Schemes** dans `AndroidManifest.xml` et `go_router`. Pour les navigateurs Android qui bloqueraient le lien direct, nous utilisons également un lien de type `intent://` qui force l'ouverture.

### 2. Système de Rappels Hybride
L'application ne se contente pas de notifications. Elle utilise :
- **Notifications locales** pour les alertes discrètes 10 min avant.
- **Alarmes persistantes** pour les événements critiques, garantissant que l'utilisateur ne rate rien même si le téléphone est en veille prolongée.

### 3. Design "Premium Glassmorphism"
L'interface utilise des concepts de design modernes :
- Dégradés de violets (`#B8A9E8` → `#8B6FD9`).
- Effets de transparence (Glace) sur les menus.
- Coins très arrondis et ombres douces pour un aspect haut de gamme.

### 4. Internationalisation
Support complet du **Français** et de l'**Anglais** avec basculement dynamique.

---

## 📁 Dossiers Système
- **`android/`** : Configuration native Android (Icones, nom de l'app, permissions Google).
- **`assets/images/`** : Contient le logo de l'application (`app_logo.png`).
- **`pubspec.yaml`** : Fichier de configuration des dépendances et des ressources.
