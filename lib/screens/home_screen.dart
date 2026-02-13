import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart'; // Pour le formatage de la date
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/event.dart';
import '../providers/event_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/user_provider.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import 'package:share_plus/share_plus.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // VÉRIFIER LES PERMISSIONS ET ENREGISTRER LE PROFIL AU LANCEMENT DU DASHBOARD
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPermissions();
      _syncUserProfile();
    });
  }

  Future<void> _syncUserProfile() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.isLoggedIn) {
      await AuthService().updateCurrentUserProfile(userProvider.username);
    }
  }

  Future<void> _checkPermissions() async {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    final isFr = settingsProvider.locale.languageCode == 'fr';
    
    final status = await NotificationService().flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    
    if (status == false && mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(isFr ? "Notifications importantes" : "Important Notifications"),
          content: Text(
            isFr 
              ? "Pour recevoir les rappels, vous devez autoriser les notifications. Si elles sont bloquées, allez dans les paramètres de votre téléphone."
              : "To receive reminders, you must allow notifications. If they are blocked, go to your phone settings."
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Écouter les providers
    final eventProvider = Provider.of<EventProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final isFr = settingsProvider.locale.languageCode == 'fr';
    final events = eventProvider.events;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFF9D7CF2), Color(0xFF8B6FD9)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF9D7CF2).withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 32),
          onPressed: () {
            context.push('/add_event');
          },
        ),
      ),
      body: Stack(
        children: [
          // Background dégradé
          Container(
            height: MediaQuery.of(context).size.height * 0.4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFB8A9E8),
                  Color(0xFF9D7CF2),
                  Color(0xFF8B6FD9),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 28),
                        onPressed: () => context.go('/'), // Retour Login
                      ),
                      Row(
                        children: [
                          // Icône de notification avec badge
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.notifications_outlined, color: Colors.white, size: 28),
                                onPressed: () {
                                  context.push('/reminders');
                                },
                              ),
                              // Badge de notification
                              if (_getUpcomingEventsCount(eventProvider) > 0)
                                Positioned(
                                  right: 8,
                                  top: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade500,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.2),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    child: Text(
                                      '${_getUpcomingEventsCount(eventProvider)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.settings, color: Colors.white, size: 28),
                            onPressed: () => context.push('/settings'),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 25.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${settingsProvider.locale.languageCode == 'fr' ? 'Salut,' : 'Hi,'} ${Provider.of<UserProvider>(context).username}", 
                        style: const TextStyle(color: Colors.white70, fontSize: 18)
                      ),
                      Text(
                        settingsProvider.locale.languageCode == 'fr' ? "Mes Événements" : "My Events",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Barre de Filtres
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 25),
                  child: Row(
                    children: [
                      _buildFilterChip(isFr ? "Tous" : "All", 0, eventProvider),
                      const SizedBox(width: 10),
                      _buildFilterChip(isFr ? "Professionnel" : "Work", 1, eventProvider),
                      const SizedBox(width: 10),
                      _buildFilterChip(isFr ? "Personnel" : "Personal", 2, eventProvider),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(45),
                        topRight: Radius.circular(45),
                      ),
                    ),
                    child: eventProvider.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : events.isEmpty
                            ? Center(child: Text(isFr ? "Aucun événement prévu" : "No events planned"))
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(25, 40, 25, 100),
                                itemCount: events.length,
                                itemBuilder: (context, index) {
                                  final event = events[index];
                                  return Dismissible(
                                    key: Key(event.id.toString()),
                                    direction: DismissDirection.horizontal, // Permet les deux sens
                                    onDismissed: (direction) {
                                      if (event.id != null) {
                                        eventProvider.deleteEvent(event.id!);
                                      }
                                    },
                                    background: Container(
                                      margin: const EdgeInsets.only(bottom: 18),
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade400,
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      child: const Icon(Icons.delete_sweep, color: Colors.white, size: 30),
                                    ),
                                    secondaryBackground: Container(
                                      margin: const EdgeInsets.only(bottom: 18),
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade400,
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      alignment: Alignment.centerRight,
                                      child: const Icon(Icons.delete_sweep, color: Colors.white, size: 30),
                                    ),
                                    child: _buildEventItem(event),
                                  );
                                },
                              ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildFilterChip(String label, int index, EventProvider provider) {
    final isSelected = provider.filterType == index;
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: () => provider.setFilter(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected 
              ? Colors.white 
              : (isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.2)),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected 
                ? Colors.white 
                : (isDark ? Colors.white.withOpacity(0.2) : Colors.white.withOpacity(0.5)),
            width: isDark ? 0.5 : 2,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            )
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[  
              Icon(
                index == 0 ? Icons.grid_view : (index == 1 ? Icons.work : Icons.person),
                color: const Color(0xFF7E57C2),
                size: 18,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF7E57C2) : Colors.white,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventItem(Event event) {
    final timeStr = DateFormat('HH:mm').format(event.date);
    final dateStr = DateFormat('dd MMM').format(event.date);
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: () => context.push('/event/${event.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: isDark ? Border.all(color: Colors.white.withOpacity(0.2), width: 0.5) : null,
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withOpacity(0.2) : const Color(0xFF9D7CF2).withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Row(
          children: [
            // Icône circulaire
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: event.isProfessional 
                    ? const Color(0xFF9D7CF2).withOpacity(0.15)
                    : const Color(0xFF4CAF50).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                event.isProfessional ? Icons.work_outline : Icons.person_outline,
                color: event.isProfessional ? const Color(0xFF9D7CF2) : const Color(0xFF4CAF50),
                size: 26,
              ),
            ),
            const SizedBox(width: 18),
            // Informations
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      fontSize: 17,
                      color: isDark ? Colors.white : const Color(0xFF2D2D2D),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, 
                        color: Colors.grey.shade500, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event.location, 
                          style: TextStyle(
                            color: Colors.grey.shade600, 
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const SizedBox(width: 8),
            // Actions (Partage)
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: event.isProfessional 
                        ? const Color(0xFF9D7CF2).withOpacity(0.1)
                        : const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      Text(
                        timeStr, 
                        style: TextStyle(
                          fontWeight: FontWeight.bold, 
                          fontSize: 14,
                          color: event.isProfessional 
                              ? const Color(0xFF9D7CF2)
                              : const Color(0xFF4CAF50),
                        ),
                      ),
                      Text(
                        dateStr, 
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 20),
                  onPressed: () {
                    final String shareText = "Rejoins-moi pour cet événement : ${event.title}\n"
                        "Lieu : ${event.location}\n"
                        "Date : ${DateFormat('dd MMM yyyy à HH:mm').format(event.date)}\n\n"
                        "Ouvrir dans EventEase : eventease:///event/${event.id}";
                    Share.share(shareText);
                  },
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Méthode pour compter les événements à venir (dans le futur) avec un rappel
  int _getUpcomingEventsCount(EventProvider provider) {
    final now = DateTime.now();
    final lastCheck = provider.lastNotificationCheck;

    int count = 0;
    for (var event in provider.events) {
      // 1. Rappel personnalisé
      if (event.reminderTime != null && event.reminderTime!.isAfter(now)) {
        if (lastCheck == null || event.reminderTime!.isAfter(lastCheck)) {
          count++;
        }
      }
      
      // 2. Rappel automatique 10 min
      final tenMinBefore = event.date.subtract(const Duration(minutes: 10));
      if (tenMinBefore.isAfter(now)) {
        if (lastCheck == null || tenMinBefore.isAfter(lastCheck)) {
          count++;
        }
      }

      // 3. Rappel au début (facultatif, si vous voulez qu'il apparaisse aussi dans la cloche)
      if (event.date.isAfter(now)) {
         if (lastCheck == null || event.date.isAfter(lastCheck)) {
           // count++; // On peut l'ajouter si on veut aussi voir l'heure précise dans la cloche
         }
      }
    }
    return count;
  }

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          const Icon(Icons.home, color: Color(0xFF7E57C2), size: 32),
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined, color: Colors.grey, size: 28),
            onPressed: () => context.go('/calendar'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.grey, size: 28),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
    );
  }
}