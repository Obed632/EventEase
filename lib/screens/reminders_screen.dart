import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../providers/event_provider.dart';
import '../providers/settings_provider.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({Key? key}) : super(key: key);

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  DateTime? _initialLastCheck;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<EventProvider>(context, listen: false);
    _initialLastCheck = provider.lastNotificationCheck;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      provider.markNotificationsAsRead();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _handleRefresh(BuildContext context) async {
    await Provider.of<EventProvider>(context, listen: false).loadEvents();
  }

  String _formatDateTime(DateTime dateTime, bool isFr) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);
    
    if (difference.inDays == 0) {
      return (isFr ? 'Aujourd\'hui à ' : 'Today at ') + DateFormat('HH:mm').format(dateTime);
    } else if (difference.inDays == 1) {
      return (isFr ? 'Demain à ' : 'Tomorrow at ') + DateFormat('HH:mm').format(dateTime);
    } else {
      return DateFormat('dd/MM/yyyy ${isFr ? 'à' : 'at'} HH:mm').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFr = Provider.of<SettingsProvider>(context).locale.languageCode == 'fr';
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isFr ? 'Mes Rappels' : 'My Reminders'),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<EventProvider>(
        builder: (context, provider, child) {
          final now = DateTime.now();
          final upcomingEvents = provider.events.where((event) {
            if (event.reminderTime == null) return false;
            if (!event.reminderTime!.isAfter(now)) return false;
            if (_initialLastCheck != null) {
              return event.reminderTime!.isAfter(_initialLastCheck!);
            }
            return true;
          }).toList();

          upcomingEvents.sort((a, b) => a.reminderTime!.compareTo(b.reminderTime!));

          return Container(
            width: double.infinity,
            height: double.infinity,
            color: isDark ? const Color(0xFF121212) : Colors.deepPurple.shade50,
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : upcomingEvents.isEmpty
                    ? _buildEmptyState(isDark, isFr)
                    : RefreshIndicator(
                        onRefresh: () => _handleRefresh(context),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: upcomingEvents.length,
                          itemBuilder: (context, index) {
                            final event = upcomingEvents[index];
                            return _buildReminderCard(event, isDark, isFr);
                          },
                        ),
                      ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, bool isFr) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 100,
            color: isDark ? Colors.white24 : Colors.grey.shade400,
          ),
          const SizedBox(height: 24),
          Text(
            isFr ? 'Aucun nouveau rappel' : 'No new reminders',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isFr 
              ? 'Les rappels déjà consultés\nne sont plus affichés ici.'
              : 'Already viewed reminders\nare no longer displayed here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white54 : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard(Event event, bool isDark, bool isFr) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isDark ? Border.all(color: Colors.white.withOpacity(0.2), width: 0.5) : null,
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.2) : Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: event.categoryColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    event.isProfessional ? Icons.work_outline : Icons.person_outline,
                    color: event.categoryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.isProfessional 
                            ? (isFr ? 'Professionnel' : 'Work') 
                            : (isFr ? 'Personnel' : 'Personal'),
                        style: TextStyle(
                          fontSize: 12,
                          color: event.categoryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.notifications_active,
                  color: Colors.amber.shade700,
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(
                  Icons.alarm,
                  size: 20,
                  color: Colors.deepPurple.shade400,
                ),
                const SizedBox(width: 8),
                Text(
                  '${isFr ? 'Rappel' : 'Reminder'}: ${_formatDateTime(event.reminderTime!, isFr)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? const Color(0xFFB8A9E8) : Colors.deepPurple.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.event,
                  size: 20,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 8),
                Text(
                  '${isFr ? 'Événement' : 'Event'}: ${DateFormat('dd/MM/yyyy ${isFr ? 'à' : 'at'} HH:mm').format(event.date)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                  ),
                ),
              ],
            ),
            if (event.location.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      event.location,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white60 : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (event.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                event.description,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
