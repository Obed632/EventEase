import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart'; // Pour ouvrir l'itinéraire externe
import '../models/event.dart';
import '../providers/event_provider.dart';
import '../providers/settings_provider.dart';
import 'package:share_plus/share_plus.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;

  const EventDetailsScreen({super.key, required this.eventId});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  Event? _event;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadEvent();
  }

  Future<void> _loadEvent() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      final event = await eventProvider.getEventById(widget.eventId);
      
      if (mounted) {
        if (event != null) {
          setState(() {
            _event = event;
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = "Événement introuvable";
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = "Erreur lors du chargement : $e";
          _isLoading = false;
        });
      }
    }
  }

  void _shareEvent() {
    if (_event == null) return;
    
    // Format compatible avec la plupart des navigateurs et applications de messagerie
    final String deepLink = "eventease://event/${_event!.id}";
    final String intentUrl = "intent://event/${_event!.id}#Intent;scheme=eventease;package=com.example.flutter_application_1;end";
    
    // Version texte pour expliquer comment faire
    final String shareText = "📅 Événement : ${_event!.title}\n"
        "📍 Lieu : ${_event!.location}\n"
        "⏰ Date : ${DateFormat('dd MMM yyyy à HH:mm').format(_event!.date)}\n\n"
        "🔗 LIENS D'OUVERTURE :\n"
        "1. Direct : $deepLink\n"
        "2. Android (Chrome) : $intentUrl\n\n"
        "💡 Si les liens ne sont pas cliquables, copiez-collez le deuxième lien dans la barre d'adresse de CHROME.";
    
    Share.share(shareText);
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final isFr = settingsProvider.locale.languageCode == 'fr';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_event == null) {
      return Scaffold(
        appBar: AppBar(title: Text(isFr ? "Détails" : "Details")),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error ?? (isFr ? "Événement non trouvé" : "Event not found")),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/home'),
                child: Text(isFr ? "Retour à l'accueil" : "Back to Home"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(_event!.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _event!.isProfessional ? const Color(0xFF9D7CF2) : const Color(0xFF4CAF50),
                      _event!.isProfessional ? const Color(0xFF7E57C2) : const Color(0xFF388E3C),
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(
                    _event!.isProfessional ? Icons.work : Icons.person,
                    size: 80,
                    color: Colors.white.withOpacity(0.3),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share),
                onPressed: _shareEvent,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(
                    Icons.calendar_today,
                    isFr ? "Date et Heure" : "Date and Time",
                    DateFormat('EEEE dd MMMM yyyy, HH:mm', isFr ? 'fr' : 'en').format(_event!.date),
                    isDark,
                  ),
                  const SizedBox(height: 20),
                  _buildInfoRow(
                    Icons.location_on,
                    isFr ? "Lieu" : "Location",
                    _event!.location,
                    isDark,
                  ),
                  const SizedBox(height: 20),
                  if (_event!.latitude != null && _event!.longitude != null) ...[
                    Stack(
                      children: [
                        Container(
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: GoogleMap(
                              initialCameraPosition: CameraPosition(
                                target: LatLng(_event!.latitude!, _event!.longitude!),
                                zoom: 15,
                              ),
                              markers: {
                                Marker(
                                  markerId: const MarkerId('event_loc'),
                                  position: LatLng(_event!.latitude!, _event!.longitude!),
                                ),
                              },
                              liteModeEnabled: false, 
                              zoomControlsEnabled: false,
                              scrollGesturesEnabled: false, 
                              rotateGesturesEnabled: false,
                              tiltGesturesEnabled: false,
                              myLocationButtonEnabled: false, 
                              mapToolbarEnabled: false, // On utilise notre propre bouton
                            ),
                          ),
                        ),
                        // Bouton Itinéraire superposé
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: FloatingActionButton.extended(
                            heroTag: "directions_btn", // Unique tag
                            onPressed: () async {
                              final lat = _event!.latitude!;
                              final lng = _event!.longitude!;
                              // URL universelle pour Google Maps (Android/iOS/Web)
                              final Uri url = Uri.parse("https://www.google.com/maps/dir/?api=1&destination=$lat,$lng");
                              if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(isFr ? "Impossible d'ouvrir la carte" : "Could not launch maps"))
                                  );
                                }
                              }
                            },
                            label: Text(isFr ? "Itinéraire" : "Directions"),
                            icon: const Icon(Icons.directions),
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  _buildInfoRow(
                    Icons.description,
                    isFr ? "Description" : "Description",
                    _event!.description.isEmpty ? (isFr ? "Aucune description" : "No description") : _event!.description,
                    isDark,
                  ),
                  const SizedBox(height: 20),
                  _buildInfoRow(
                    Icons.category,
                    isFr ? "Type" : "Type",
                    _event!.isProfessional 
                        ? (isFr ? "Professionnel" : "Professional")
                        : (isFr ? "Personnel" : "Personal"),
                    isDark,
                  ),
                  if (_event!.guests.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildInfoRow(
                      Icons.people,
                      isFr ? "Invités" : "Guests",
                      _event!.guests.map((g) => g['username'] ?? g['email']).join(", "),
                      isDark,
                    ),
                  ],
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _event!.isProfessional ? const Color(0xFF9D7CF2) : const Color(0xFF4CAF50),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      icon: const Icon(Icons.edit),
                      onPressed: () => context.push('/add_event', extra: _event),
                      label: Text(isFr ? "Modifier l'événement" : "Edit Event"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF7E57C2), size: 24),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
