import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import '../models/event.dart';
import '../providers/event_provider.dart';
import '../services/notification_service.dart';
import '../providers/settings_provider.dart';
import 'location_picker_screen.dart';

class AddEventScreen extends StatefulWidget {
  final Event? event;
  const AddEventScreen({super.key, this.event});

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  DateTime? _reminderDate;
  TimeOfDay? _reminderTime;
  bool _isProfessional = false;
  final _guestController = TextEditingController();
  List<Map<String, String>> _guests = [];
  bool _isSearchingGuest = false;
  LatLng? _selectedLatLng;

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      final e = widget.event!;
      _titleController.text = e.title;
      _descController.text = e.description;
      _locationController.text = e.location;
      _selectedDate = e.date;
      _selectedTime = TimeOfDay.fromDateTime(e.date);
      _isProfessional = e.isProfessional;
      _guests = List<Map<String, String>>.from(e.guests);
      if (e.latitude != null && e.longitude != null) {
        _selectedLatLng = LatLng(e.latitude!, e.longitude!);
      }
      
      if (e.reminderTime != null) {
        _reminderDate = e.reminderTime;
        _reminderTime = TimeOfDay.fromDateTime(e.reminderTime!);
      }
    }
  }

  Future<void> _addGuest() async {
    final email = _guestController.text.trim().toLowerCase();
    if (email.isEmpty) return;

    if (_guests.any((g) => g['email'] == email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isFr ? "Déjà ajouté" : "Already added"))
      );
      return;
    }

    setState(() => _isSearchingGuest = true);
    
    try {
      final user = await Provider.of<EventProvider>(context, listen: false).findUserByEmail(email);
      
      if (user != null) {
        setState(() {
          _guests.add({
            "email": user['email']!,
            "uid": user['uid']!,
            "username": user['username']!,
          });
          _guestController.clear();
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isFr ? "Utilisateur non trouvé" : "User not found"))
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isFr ? "Erreur : ${e.toString()}" : "Error: ${e.toString()}"))
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSearchingGuest = false);
      }
    }
  }

  bool get isFr => Provider.of<SettingsProvider>(context, listen: false).locale.languageCode == 'fr';

  @override
  Widget build(BuildContext context) {
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final isFr = settingsProvider.locale.languageCode == 'fr';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.event == null 
            ? (isFr ? "Nouvel Événement" : "New Event")
            : (isFr ? "Modifier Événement" : "Edit Event"), 
          style: const TextStyle(color: Colors.white)
        ),
        backgroundColor: const Color(0xFF7E57C2),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildInputCard(
                icon: Icons.edit,
                label: isFr ? "TITRE" : "TITLE",
                child: TextFormField(
                  controller: _titleController,
                  validator: (value) => value!.isEmpty ? (isFr ? 'Champ requis' : 'Required field') : null,
                  decoration: InputDecoration(
                    hintText: isFr ? "Nom de l'événement" : "Event name", 
                    border: InputBorder.none
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildInputCard(
                icon: Icons.description,
                label: isFr ? "DESCRIPTION" : "DESCRIPTION",
                child: TextFormField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: isFr ? "Détails..." : "Details...", 
                    border: InputBorder.none
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildInputCard(
                icon: Icons.location_on,
                label: isFr ? "LOCALISATION" : "LOCATION",
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _locationController,
                        validator: (value) => value!.isEmpty ? (isFr ? 'Champ requis' : 'Required field') : null,
                        decoration: InputDecoration(
                          hintText: isFr ? "Où cela se passe-t-il ?" : "Where is it happening?", 
                          border: InputBorder.none
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.map, color: Color(0xFF7E57C2)),
                      onPressed: () async {
                        final LatLng? result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => LocationPickerScreen(
                              initialLocation: _selectedLatLng,
                            ),
                          ),
                        );
                        
                        if (result != null) {
                          setState(() {
                            _selectedLatLng = result;
                          });
                          
                          // Géocodage inverse pour remplir l'adresse
                          try {
                            List<Placemark> placemarks = await placemarkFromCoordinates(
                              result.latitude,
                              result.longitude,
                            );
                            if (placemarks.isNotEmpty) {
                              final place = placemarks.first;
                              final address = "${place.street}, ${place.locality}";
                              _locationController.text = address;
                            }
                          } catch (e) {
                            debugPrint("Erreur géocodage: $e");
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildInputCard(
                      icon: Icons.calendar_today,
                      label: isFr ? "DATE" : "DATE",
                      child: InkWell(
                        onTap: () async {
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => _selectedDate = picked);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildInputCard(
                      icon: Icons.access_time,
                      label: isFr ? "HEURE" : "TIME",
                      child: InkWell(
                        onTap: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: _selectedTime,
                          );
                          if (picked != null) setState(() => _selectedTime = picked);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(_selectedTime.format(context)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              
              // Rappel personnalisé
                _buildInputCard(
                icon: Icons.notifications_active,
                label: isFr ? "RAPPEL PERSONNALISÉ" : "CUSTOM REMINDER",
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(isFr ? "Planifier un rappel ?" : "Schedule a reminder?"),
                      value: _reminderDate != null,
                      onChanged: (val) {
                        setState(() {
                          if (val) {
                            _reminderDate = _selectedDate;
                            _reminderTime = TimeOfDay(
                              hour: (_selectedTime.hour - 1 + 24) % 24, 
                              minute: _selectedTime.minute
                            );
                          } else {
                            _reminderDate = null;
                            _reminderTime = null;
                          }
                        });
                      },
                      activeColor: const Color(0xFF7E57C2),
                    ),
                    if (_reminderDate != null)
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                DateTime? picked = await showDatePicker(
                                  context: context,
                                  initialDate: _reminderDate!,
                                  firstDate: DateTime.now(),
                                  lastDate: _selectedDate,
                                );
                                if (picked != null) setState(() => _reminderDate = picked);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Text(DateFormat('dd/MM/yyyy').format(_reminderDate!)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                TimeOfDay? picked = await showTimePicker(
                                  context: context,
                                  initialTime: _reminderTime!,
                                );
                                if (picked != null) setState(() => _reminderTime = picked);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Text(_reminderTime!.format(context)),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              
              // Switch Pro/Perso
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Theme.of(context).brightness == Brightness.dark ? Border.all(color: Colors.white.withOpacity(0.2), width: 0.5) : null,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
                child: SwitchListTile(
                  title: Text(
                    isFr ? "Professionnel ?" : "Professional?",
                    style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black),
                  ),
                  value: _isProfessional,
                  activeColor: const Color(0xFF7E57C2),
                  onChanged: (val) => setState(() => _isProfessional = val),
                  secondary:  Icon(
                    _isProfessional ? Icons.work : Icons.person,
                    color: _isProfessional ? Colors.deepPurple : Colors.green,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // SECTION INVITÉS
              _buildInputCard(
                icon: Icons.people_outline,
                label: isFr ? "INVITÉS" : "GUESTS",
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _guestController,
                            decoration: InputDecoration(
                              hintText: isFr ? "Email de l'invité" : "Guest email",
                              border: InputBorder.none,
                            ),
                            keyboardType: TextInputType.emailAddress,
                          ),
                        ),
                        if (_isSearchingGuest)
                          const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 2))
                        else
                          IconButton(
                            icon: const Icon(Icons.add_circle, color: Color(0xFF7E57C2)),
                            onPressed: _addGuest,
                          ),
                      ],
                    ),
                    if (_guests.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        children: _guests.map((guest) => Chip(
                          label: Text(guest['username'] ?? guest['email']!, style: const TextStyle(fontSize: 12)),
                          onDeleted: () => setState(() => _guests.remove(guest)),
                          deleteIconColor: Colors.red,
                          backgroundColor: const Color(0xFFB8A9E8).withOpacity(0.3),
                        )).toList(),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7E57C2),
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                onPressed: _saveEvent,
                child: Text(
                  widget.event == null 
                    ? (isFr ? "ENREGISTRER" : "SAVE") 
                    : (isFr ? "MODIFIER" : "UPDATE"), 
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveEvent() {
    if (_formKey.currentState!.validate()) {
      // Combiner date et heure de l'événement
      final DateTime eventDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      // Combiner date et heure du rappel
      DateTime? finalReminderTime;
      if (_reminderDate != null && _reminderTime != null) {
        finalReminderTime = DateTime(
          _reminderDate!.year,
          _reminderDate!.month,
          _reminderDate!.day,
          _reminderTime!.hour,
          _reminderTime!.minute,
        );
      }

      final newEvent = Event(
        id: widget.event?.id,
        title: _titleController.text,
        description: _descController.text,
        location: _locationController.text,
        date: eventDateTime,
        isProfessional: _isProfessional,
        reminderTime: finalReminderTime,
        guests: _guests,
        latitude: _selectedLatLng?.latitude,
        longitude: _selectedLatLng?.longitude,
      );

      // Sauvegarder via Provider (qui gère automatiquement les notifications)
      if (widget.event == null) {
        Provider.of<EventProvider>(context, listen: false).addEvent(newEvent);
      } else {
        Provider.of<EventProvider>(context, listen: false).updateEvent(newEvent);
      }

      context.pop(); // Retourner à l'accueil
    }
  }

  Widget _buildInputCard({required IconData icon, required String label, required Widget child}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isDark ? Border.all(color: Colors.white.withOpacity(0.2), width: 0.5) : null,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF9D7CF2), size: 20),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          child,
        ],
      ),
    );
  }
}