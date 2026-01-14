import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:wallpaper_manager_flutter/wallpaper_manager_flutter.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

// =============================================
// DOWNLOAD SERVICE - Save wallpapers to gallery
// =============================================
class DownloadService {
  static final Dio _dio = Dio();

  static Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      // For Android 13+ (API 33+), we need photos permission
      var photosStatus = await Permission.photos.status;
      if (!photosStatus.isGranted) {
        photosStatus = await Permission.photos.request();
      }
      
      // For older Android, request storage
      var storageStatus = await Permission.storage.status;
      if (!storageStatus.isGranted) {
        storageStatus = await Permission.storage.request();
      }
      
      return photosStatus.isGranted || storageStatus.isGranted;
    }
    return true;
  }

  static Future<bool> downloadToGallery({
    required String imageUrl,
    required String fileName,
    Function(int, int)? onProgress,
  }) async {
    try {
      // Request permissions
      final hasPermission = await requestPermissions();
      if (!hasPermission) {
        Fluttertoast.showToast(
          msg: "Storage permission denied",
          backgroundColor: Colors.redAccent,
        );
        return false;
      }

      // Show downloading toast
      Fluttertoast.showToast(
        msg: "📥 Downloading wallpaper...",
        toastLength: Toast.LENGTH_LONG,
        backgroundColor: const Color(0xFF2A2A3E),
        textColor: Colors.white,
      );

      // Get temp directory
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/Kalaakriti_$fileName.jpg';
      
      // Download image to temp file
      await _dio.download(
        imageUrl,
        filePath,
        onReceiveProgress: onProgress,
      );

      // Save to gallery using Gal
      await Gal.putImage(filePath, album: 'Kalaakriti');

      HapticFeedback.heavyImpact();
      Fluttertoast.showToast(
        msg: "✅ Saved to gallery!",
        toastLength: Toast.LENGTH_SHORT,
        backgroundColor: const Color(0xFF00FF88),
        textColor: Colors.black,
      );
      
      // Clean up temp file
      try {
        await File(filePath).delete();
      } catch (_) {}
      
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: "❌ Download failed. Please try again.",
        backgroundColor: Colors.redAccent,
      );
      return false;
    }
  }
}

// =============================================
// COLOR SEARCH SERVICE - Search by color
// =============================================
class ColorSearchService {
  // Pexels API supported colors
  static const List<ColorOption> availableColors = [
    ColorOption(name: 'Red', hex: '#FF0000', apiValue: 'red'),
    ColorOption(name: 'Orange', hex: '#FFA500', apiValue: 'orange'),
    ColorOption(name: 'Yellow', hex: '#FFFF00', apiValue: 'yellow'),
    ColorOption(name: 'Green', hex: '#00FF00', apiValue: 'green'),
    ColorOption(name: 'Turquoise', hex: '#40E0D0', apiValue: 'turquoise'),
    ColorOption(name: 'Blue', hex: '#0000FF', apiValue: 'blue'),
    ColorOption(name: 'Violet', hex: '#EE82EE', apiValue: 'violet'),
    ColorOption(name: 'Pink', hex: '#FFC0CB', apiValue: 'pink'),
    ColorOption(name: 'Brown', hex: '#8B4513', apiValue: 'brown'),
    ColorOption(name: 'Black', hex: '#000000', apiValue: 'black'),
    ColorOption(name: 'Gray', hex: '#808080', apiValue: 'gray'),
    ColorOption(name: 'White', hex: '#FFFFFF', apiValue: 'white'),
  ];

  static String buildColorSearchUrl(String color, int page) {
    return 'https://api.pexels.com/v1/search?query=wallpaper&color=$color&per_page=20&page=$page';
  }
}

class ColorOption {
  final String name;
  final String hex;
  final String apiValue;

  const ColorOption({
    required this.name,
    required this.hex,
    required this.apiValue,
  });

  Color get color {
    String hexColor = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }
}

// =============================================
// AUTO WALLPAPER SERVICE - Manual change
// =============================================
class AutoWallpaperService {
  static const String _keyEnabled = 'auto_wallpaper_enabled';
  static const String _keyInterval = 'auto_wallpaper_interval';
  static const String _keyLocation = 'auto_wallpaper_location';
  static const String _keyCategory = 'auto_wallpaper_category';
  static const String _keyUseFavorites = 'auto_wallpaper_use_favorites';

  // Initialize - just a placeholder now (no background tasks)
  static Future<void> initialize() async {
    // No background service initialization needed
  }

  static Future<AutoWallpaperSettings> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AutoWallpaperSettings(
      isEnabled: prefs.getBool(_keyEnabled) ?? false,
      intervalMinutes: prefs.getInt(_keyInterval) ?? 60,
      location: prefs.getInt(_keyLocation) ?? 1, // 1=Home, 2=Lock, 3=Both
      category: prefs.getString(_keyCategory) ?? 'Trending',
      useFavorites: prefs.getBool(_keyUseFavorites) ?? false,
    );
  }

  static Future<void> saveSettings(AutoWallpaperSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, settings.isEnabled);
    await prefs.setInt(_keyInterval, settings.intervalMinutes);
    await prefs.setInt(_keyLocation, settings.location);
    await prefs.setString(_keyCategory, settings.category);
    await prefs.setBool(_keyUseFavorites, settings.useFavorites);
    
    // Note: Background auto-change requires native setup
    // For now, users can use "Change Now" button
    if (settings.isEnabled) {
      Fluttertoast.showToast(
        msg: "Use 'Change Now' to change wallpaper manually",
        backgroundColor: const Color(0xFF6B4EE6),
      );
    }
  }

  static Future<void> changeWallpaperNow({
    required int location,
    required String category,
    required bool useFavorites,
  }) async {
    try {
      String imageUrl;

      Fluttertoast.showToast(
        msg: "🔄 Finding new wallpaper...",
        backgroundColor: const Color(0xFF2A2A3E),
        textColor: Colors.white,
      );

      if (useFavorites) {
        // Get random favorite
        final favorites = await _getFavorites();
        if (favorites.isEmpty) {
          Fluttertoast.showToast(
            msg: "No favorites found. Add some wallpapers first!",
            backgroundColor: Colors.orange,
          );
          return;
        }
        final randomIndex = DateTime.now().millisecondsSinceEpoch % favorites.length;
        imageUrl = favorites[randomIndex]['imageOriginal'];
      } else {
        // Fetch random from API
        final randomPage = (DateTime.now().millisecondsSinceEpoch % 50) + 1;
        String url;
        if (category == 'Trending') {
          url = 'https://api.pexels.com/v1/curated?per_page=1&page=$randomPage';
        } else {
          url = 'https://api.pexels.com/v1/search?query=${category.toLowerCase()}&per_page=1&page=$randomPage';
        }

        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Authorization': 'RyEfo3FjOnqvTpmZa283llpDUgiZo2BNCSSDdg0r8aBchJued1OMbeRe',
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final photos = data['photos'] as List;
          if (photos.isEmpty) return;
          imageUrl = photos[0]['src']['original'];
        } else {
          return;
        }
      }

      // Download and set wallpaper
      final file = await DefaultCacheManager().getSingleFile(imageUrl);
      await WallpaperManagerFlutter().setWallpaper(file, location);

      HapticFeedback.heavyImpact();
      Fluttertoast.showToast(
        msg: "🎨 Wallpaper changed!",
        backgroundColor: const Color(0xFF00FF88),
        textColor: Colors.black,
      );
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Failed to change wallpaper",
        backgroundColor: Colors.redAccent,
      );
    }
  }

  static Future<List<Map<String, dynamic>>> _getFavorites() async {
    try {
      await Hive.initFlutter();
      final box = await Hive.openBox<String>('favorites');
      final favorites = <Map<String, dynamic>>[];
      
      for (var json in box.values) {
        favorites.add(jsonDecode(json));
      }
      
      return favorites;
    } catch (e) {
      return [];
    }
  }
}

class AutoWallpaperSettings {
  final bool isEnabled;
  final int intervalMinutes;
  final int location; // 1=Home, 2=Lock, 3=Both
  final String category;
  final bool useFavorites;

  AutoWallpaperSettings({
    required this.isEnabled,
    required this.intervalMinutes,
    required this.location,
    required this.category,
    required this.useFavorites,
  });

  AutoWallpaperSettings copyWith({
    bool? isEnabled,
    int? intervalMinutes,
    int? location,
    String? category,
    bool? useFavorites,
  }) {
    return AutoWallpaperSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      location: location ?? this.location,
      category: category ?? this.category,
      useFavorites: useFavorites ?? this.useFavorites,
    );
  }

  String get intervalText {
    if (intervalMinutes < 60) return '$intervalMinutes minutes';
    if (intervalMinutes == 60) return '1 hour';
    if (intervalMinutes < 1440) return '${intervalMinutes ~/ 60} hours';
    if (intervalMinutes == 1440) return '1 day';
    return '${intervalMinutes ~/ 1440} days';
  }

  String get locationText {
    switch (location) {
      case 1: return 'Home Screen';
      case 2: return 'Lock Screen';
      case 3: return 'Both Screens';
      default: return 'Home Screen';
    }
  }
}

// =============================================
// INTERVAL OPTIONS FOR AUTO WALLPAPER
// =============================================
class IntervalOption {
  final String label;
  final int minutes;

  const IntervalOption(this.label, this.minutes);
}

const List<IntervalOption> intervalOptions = [
  IntervalOption('15 minutes', 15),
  IntervalOption('30 minutes', 30),
  IntervalOption('1 hour', 60),
  IntervalOption('2 hours', 120),
  IntervalOption('6 hours', 360),
  IntervalOption('12 hours', 720),
  IntervalOption('Daily', 1440),
];
