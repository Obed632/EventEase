import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/theme_provider.dart';

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          settingsProvider.locale.languageCode == 'fr' ? "Paramètres" : "Settings",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        children: [
          _buildSectionHeader(settingsProvider.locale.languageCode == 'fr' ? "APPARENCE" : "APPEARANCE"),
          _buildSettingCard(
            context,
            child: SwitchListTile(
              title: Text(
                settingsProvider.locale.languageCode == 'fr' ? "Mode Sombre" : "Dark Mode",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              value: themeProvider.isDarkMode,
              activeColor: const Color(0xFF7E57C2),
              onChanged: (bool value) {
                themeProvider.toggleTheme(value);
              },
              secondary: Icon(
                themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                color: const Color(0xFF7E57C2),
              ),
            ),
          ),
          
          const SizedBox(height: 25),
          _buildSectionHeader(settingsProvider.locale.languageCode == 'fr' ? "NOTIFICATIONS" : "NOTIFICATIONS"),
          _buildSettingCard(
            context,
            child: SwitchListTile(
              title: Text(
                settingsProvider.locale.languageCode == 'fr' ? "Rappels d'événements" : "Event Reminders",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(settingsProvider.locale.languageCode == 'fr' ? "Notifications avant le début" : "Notifications before start"),
              value: settingsProvider.notificationsEnabled,
              activeColor: const Color(0xFF7E57C2),
              onChanged: (val) {
                settingsProvider.setNotificationsEnabled(val);
              },
              secondary: const Icon(Icons.notifications_active_outlined, color: Color(0xFF7E57C2)),
            ),
          ),

          const SizedBox(height: 25),
          _buildSectionHeader(settingsProvider.locale.languageCode == 'fr' ? "PRÉFÉRENCES" : "PREFERENCES"),
          _buildSettingCard(
            context,
            child: ListTile(
              leading: const Icon(Icons.language, color: Color(0xFF7E57C2)),
              title: Text(
                settingsProvider.locale.languageCode == 'fr' ? "Langue" : "Language",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(settingsProvider.locale.languageCode == 'fr' ? "Français" : "English"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _showLanguageDialog(context, settingsProvider),
            ),
          ),

          const SizedBox(height: 25),
          _buildSectionHeader("SUPPORT"),
          _buildSettingCard(
            context,
            child: ListTile(
              leading: const Icon(Icons.help_outline, color: Color(0xFF7E57C2)),
              title: Text(
                settingsProvider.locale.languageCode == 'fr' ? "Aide & Support" : "Help & Support",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(settingsProvider.locale.languageCode == 'fr' ? "FAQ, Centre d'aide" : "FAQ, Help Center"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _showSupportInfo(context, settingsProvider),
            ),
          ),
          
          const SizedBox(height: 40),
          Center(
            child: Text(
              "Version 1.0.0",
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade600,
          fontSize: 13,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingCard(BuildContext context, {required Widget child}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  void _showLanguageDialog(BuildContext context, SettingsProvider settingsProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(settingsProvider.locale.languageCode == 'fr' ? "Choisir la langue" : "Choose Language"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption(context, settingsProvider, "Français", "fr"),
            _buildLanguageOption(context, settingsProvider, "English", "en"),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption(BuildContext context, SettingsProvider settingsProvider, String lang, String code) {
    final isSelected = settingsProvider.locale.languageCode == code;
    return ListTile(
      title: Text(lang),
      trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF7E57C2)) : null,
      onTap: () {
        settingsProvider.setLocale(code);
        Navigator.pop(context);
      },
    );
  }

  void _showSupportInfo(BuildContext context, SettingsProvider settingsProvider) {
    final isFr = settingsProvider.locale.languageCode == 'fr';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isFr ? "Aide & Support" : "Help & Support",
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _buildSupportItem(Icons.email_outlined, "Email", "support@eventease.com"),
            _buildSupportItem(Icons.public, isFr ? "Site web" : "Website", "www.eventease.com/help"),
            _buildSupportItem(Icons.chat_bubble_outline, "FAQ", isFr ? "Questions fréquentes" : "Frequently Asked Questions"),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF7E57C2)),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(value, style: TextStyle(color: Colors.grey.shade600)),
            ],
          )
        ],
      ),
    );
  }
}
