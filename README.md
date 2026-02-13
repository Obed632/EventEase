# EventEase 📅

EventEase est une application Flutter moderne pour la gestion d'événements, incluant des rappels, des notifications d'alarme et une synchronisation en temps réel avec Firebase.

## 🚀 Fonctionnalités
- **Gestion des événements** : Création, modification et suppression d'événements.
- **Notifications & Alarmes** : Rappels intelligents pour ne jamais manquer un événement.
- **Authentification** : Connexion sécurisée avec Firebase.
- **Mode hors ligne** : Support d'une base de données locale (SQLite).
- **Design Moderne** : Interface épurée avec effets de glassmorphism.

## 🛠️ Installation et Configuration

Pour faire fonctionner le projet sur votre machine locale :

### 1. Prérequis
- [Flutter SDK](https://docs.flutter.dev/get-started/install) installé sur votre machine.
- Un émulateur Android/iOS ou un appareil physique branché.

### 2. Cloner le projet
```bash
git clone https://github.com/Obed632/EventEase.git
cd EventEase
```

### 3. Installer les dépendances
```bash
flutter pub get
```

### 4. Configuration Firebase (IMPORTANT ⚠️)
Par mesure de sécurité, les fichiers de configuration Firebase ne sont pas inclus dans ce dépôt. Pour lancer l'application, vous devez :
1. Créer un projet sur la [Console Firebase](https://console.firebase.google.com/).
2. Ajouter une application Android/iOS.
3. Télécharger le fichier `google-services.json` (pour Android) et le placer dans `android/app/`.
4. (Optionnel) Télécharger `GoogleService-Info.plist` (pour iOS) et le placer dans `ios/Runner/`.

### 5. Lancer l'application
```bash
flutter run
```

## 🤝 Contribution
N'hésitez pas à forker le projet et à proposer des Pull Requests !

---
Développé avec ❤️ par Obed et ses amis.
