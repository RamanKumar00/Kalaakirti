import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'services.dart';
import 'auth_service.dart';
import 'notification_service.dart';

// =============================================
// SETTINGS SCREEN
// =============================================
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AutoWallpaperSettings? _settings;
  NotificationSettings? _notificationSettings;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await AutoWallpaperService.getSettings();
    final notificationSettings = await NotificationService.getSettings();
    setState(() {
      _settings = settings;
      _notificationSettings = notificationSettings;
      _isLoading = false;
    });
  }

  Future<void> _saveSettings(AutoWallpaperSettings newSettings) async {
    setState(() => _settings = newSettings);
    await AutoWallpaperService.saveSettings(newSettings);
  }

  Future<void> _saveNotificationSettings(NotificationSettings newSettings) async {
    setState(() => _notificationSettings = newSettings);
    await NotificationService.saveSettings(newSettings);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: Stack(
        children: [
          // Background gradient
          Positioned(
            top: -150,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF6B4EE6).withOpacity(0.2),
                    const Color(0xFF6B4EE6).withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(),

                // Content
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF6B4EE6),
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Auto Wallpaper Section
                              _buildSectionTitle(
                                "Auto Wallpaper Changer",
                                Icons.autorenew_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildAutoWallpaperCard(),

                              const SizedBox(height: 32),

                              // Daily Notifications Section
                              _buildSectionTitle(
                                "Daily Notifications",
                                Icons.notifications_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildNotificationCard(),

                              const SizedBox(height: 32),

                              // Color Search Section
                              _buildSectionTitle(
                                "Search by Color",
                                Icons.palette_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildColorSearchCard(),

                              const SizedBox(height: 32),

                              // About Section
                              _buildSectionTitle(
                                "About",
                                Icons.info_outline_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildAboutCard(),

                              const SizedBox(height: 32),

                              // Account Section
                              _buildSectionTitle(
                                "Account",
                                Icons.person_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildAccountCard(),

                              const SizedBox(height: 100),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            "Settings",
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 14),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildAutoWallpaperCard() {
    if (_settings == null) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          // Enable Toggle
          _buildSettingRow(
            title: "Enable Auto Change",
            subtitle: "Automatically change wallpaper",
            trailing: Switch(
              value: _settings!.isEnabled,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                _saveSettings(_settings!.copyWith(isEnabled: value));
                if (value) {
                  Fluttertoast.showToast(
                    msg: "🔄 Auto wallpaper enabled!",
                    backgroundColor: const Color(0xFF6B4EE6),
                  );
                }
              },
              activeColor: const Color(0xFF6B4EE6),
            ),
          ),

          if (_settings!.isEnabled) ...[
            const Divider(color: Colors.white12, height: 32),

            // Interval Selection
            _buildSettingRow(
              title: "Change Interval",
              subtitle: _settings!.intervalText,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white38,
              ),
              onTap: () => _showIntervalPicker(),
            ),

            const Divider(color: Colors.white12, height: 32),

            // Location Selection
            _buildSettingRow(
              title: "Apply To",
              subtitle: _settings!.locationText,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white38,
              ),
              onTap: () => _showLocationPicker(),
            ),

            const Divider(color: Colors.white12, height: 32),

            // Source Selection
            _buildSettingRow(
              title: "Wallpaper Source",
              subtitle: _settings!.useFavorites ? "From Favorites" : _settings!.category,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white38,
              ),
              onTap: () => _showSourcePicker(),
            ),

            const SizedBox(height: 20),

            // Change Now Button
            GestureDetector(
              onTap: () async {
                HapticFeedback.mediumImpact();
                Fluttertoast.showToast(
                  msg: "🔄 Changing wallpaper...",
                  backgroundColor: const Color(0xFF2A2A3E),
                );
                await AutoWallpaperService.changeWallpaperNow(
                  location: _settings!.location,
                  category: _settings!.category,
                  useFavorites: _settings!.useFavorites,
                );
              },
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B4EE6).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    "Change Now",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationCard() {
    if (_notificationSettings == null) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          // Enable Toggle
          _buildSettingRow(
            title: "Daily Wallpaper Alert",
            subtitle: "Get notified about new wallpapers",
            trailing: Switch(
              value: _notificationSettings!.isEnabled,
              onChanged: (value) async {
                HapticFeedback.selectionClick();
                await _saveNotificationSettings(
                  _notificationSettings!.copyWith(isEnabled: value),
                );
                if (value) {
                  Fluttertoast.showToast(
                    msg: "🔔 Daily notifications enabled!",
                    backgroundColor: const Color(0xFF6B4EE6),
                  );
                }
              },
              activeColor: const Color(0xFF6B4EE6),
            ),
          ),

          if (_notificationSettings!.isEnabled) ...[
            const Divider(color: Colors.white12, height: 32),

            // Time Selection
            _buildSettingRow(
              title: "Notification Time",
              subtitle: _notificationSettings!.timeFormatted,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white38,
              ),
              onTap: () => _showTimePicker(),
            ),

            const SizedBox(height: 20),

            // Test Notification Button
            GestureDetector(
              onTap: () async {
                HapticFeedback.mediumImpact();
                await NotificationService.showInstantNotification();
                Fluttertoast.showToast(
                  msg: "📨 Test notification sent!",
                  backgroundColor: const Color(0xFF00FF88),
                  textColor: Colors.black,
                );
              },
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.send_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Text(
                      "Send Test Notification",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showTimePicker() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _notificationSettings!.timeOfDay,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF6B4EE6),
              onPrimary: Colors.white,
              surface: Color(0xFF1A1A2E),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF1A1A2E),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      HapticFeedback.selectionClick();
      await _saveNotificationSettings(
        _notificationSettings!.copyWith(
          hour: picked.hour,
          minute: picked.minute,
        ),
      );
      Fluttertoast.showToast(
        msg: "⏰ Notification time updated!",
        backgroundColor: const Color(0xFF6B4EE6),
      );
    }
  }

  Widget _buildSettingRow({
    required String title,
    required String subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  void _showIntervalPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildPickerSheet(
        title: "Change Interval",
        children: intervalOptions.map((option) {
          final isSelected = _settings!.intervalMinutes == option.minutes;
          return _buildPickerOption(
            title: option.label,
            isSelected: isSelected,
            onTap: () {
              Navigator.pop(context);
              _saveSettings(_settings!.copyWith(intervalMinutes: option.minutes));
            },
          );
        }).toList(),
      ),
    );
  }

  void _showLocationPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildPickerSheet(
        title: "Apply To",
        children: [
          _buildPickerOption(
            title: "Home Screen",
            icon: Icons.home_rounded,
            isSelected: _settings!.location == 1,
            onTap: () {
              Navigator.pop(context);
              _saveSettings(_settings!.copyWith(location: 1));
            },
          ),
          _buildPickerOption(
            title: "Lock Screen",
            icon: Icons.lock_rounded,
            isSelected: _settings!.location == 2,
            onTap: () {
              Navigator.pop(context);
              _saveSettings(_settings!.copyWith(location: 2));
            },
          ),
          _buildPickerOption(
            title: "Both Screens",
            icon: Icons.phone_android_rounded,
            isSelected: _settings!.location == 3,
            onTap: () {
              Navigator.pop(context);
              _saveSettings(_settings!.copyWith(location: 3));
            },
          ),
        ],
      ),
    );
  }

  void _showSourcePicker() {
    final categories = [
      'Trending', 'Nature', 'Cyberpunk', 'Abstract',
      'Anime', 'Minimal', 'Neon', 'Space'
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _buildPickerSheet(
        title: "Wallpaper Source",
        children: [
          _buildPickerOption(
            title: "From Favorites",
            icon: Icons.favorite_rounded,
            isSelected: _settings!.useFavorites,
            onTap: () {
              Navigator.pop(context);
              _saveSettings(_settings!.copyWith(useFavorites: true));
            },
          ),
          const Divider(color: Colors.white12, height: 24),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              "Or choose a category:",
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
            ),
          ),
          ...categories.map((cat) => _buildPickerOption(
            title: cat,
            isSelected: !_settings!.useFavorites && _settings!.category == cat,
            onTap: () {
              Navigator.pop(context);
              _saveSettings(_settings!.copyWith(
                useFavorites: false,
                category: cat,
              ));
            },
          )),
        ],
      ),
    );
  }

  Widget _buildPickerSheet({
    required String title,
    required List<Widget> children,
  }) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E).withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPickerOption({
    required String title,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF6B4EE6).withOpacity(0.2)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6B4EE6)
                : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white70, size: 22),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF6B4EE6),
                size: 22,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorSearchCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Tap a color to find matching wallpapers",
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: ColorSearchService.availableColors.map((colorOption) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(context, colorOption);
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colorOption.color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorOption.color.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      colorOption.name[0],
                      style: TextStyle(
                        color: colorOption.name == 'White' ||
                                colorOption.name == 'Yellow'
                            ? Colors.black54
                            : Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.wallpaper_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Kalaakriti",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Version 1.0.0",
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            "Premium wallpaper app powered by Pexels API. Discover stunning wallpapers from talented photographers around the world.",
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard() {
    final user = AuthService.currentUser;
    final displayName = AuthService.userDisplayName ?? 'User';
    final email = AuthService.userEmail ?? '';
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          // User Info
          if (user != null) ...[
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: Text(
                      (displayName.isNotEmpty
                              ? displayName[0]
                              : email.isNotEmpty ? email[0] : 'U')
                          .toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],

          // Logout Button
          GestureDetector(
            onTap: () async {
              HapticFeedback.mediumImpact();
              
              // Show confirmation dialog
              final shouldLogout = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: const Color(0xFF1A1A2E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text(
                    'Logout',
                    style: TextStyle(color: Colors.white),
                  ),
                  content: const Text(
                    'Are you sure you want to logout?',
                    style: TextStyle(color: Colors.white70),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        'Logout',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ],
                ),
              );

              if (shouldLogout == true) {
                await AuthService.signOut();
                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                }
                Fluttertoast.showToast(
                  msg: "Logged out successfully",
                  backgroundColor: const Color(0xFF6B4EE6),
                );
              }
            },
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.redAccent.withOpacity(0.3),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Text(
                    "Logout",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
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
}
