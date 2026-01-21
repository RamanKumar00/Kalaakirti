import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:share_plus/share_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:wallpaper_manager_flutter/wallpaper_manager_flutter.dart';
import 'services.dart';
import 'settings_screen.dart';

// =============================================
// FAVORITES SERVICE (Hive-based)
// =============================================
class FavoritesService {
  static const String _boxName = 'favorites';
  static Box<String>? _box;

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<String>(_boxName);
  }

  static bool isFavorite(String photoId) {
    return _box?.containsKey(photoId) ?? false;
  }

  static Future<void> addFavorite(Photo photo) async {
    final json = jsonEncode({
      'id': photo.id,
      'photographer': photo.photographer,
      'imageMedium': photo.imageMedium,
      'imageLarge': photo.imageLarge,
      'imageOriginal': photo.imageOriginal,
      'avgColor': photo.avgColor,
    });
    await _box?.put(photo.id, json);
  }

  static Future<void> removeFavorite(String photoId) async {
    await _box?.delete(photoId);
  }

  static Future<void> toggleFavorite(Photo photo) async {
    if (isFavorite(photo.id)) {
      await removeFavorite(photo.id);
    } else {
      await addFavorite(photo);
    }
  }

  static List<Photo> getAllFavorites() {
    final favorites = <Photo>[];
    _box?.values.forEach((json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      favorites.add(Photo(
        id: map['id'],
        photographer: map['photographer'],
        imageMedium: map['imageMedium'],
        imageLarge: map['imageLarge'],
        imageOriginal: map['imageOriginal'],
        avgColor: map['avgColor'] ?? '#1a1a2e',
      ));
    });
    return favorites;
  }
}

// =============================================
// PHOTO MODEL
// =============================================
class Photo {
  final String id;
  final String photographer;
  final String imageMedium;
  final String imageLarge;
  final String imageOriginal;
  final String avgColor;

  Photo({
    required this.id,
    required this.photographer,
    required this.imageMedium,
    required this.imageLarge,
    required this.imageOriginal,
    this.avgColor = '#1a1a2e',
  });

  factory Photo.fromJson(Map<String, dynamic> json) {
    return Photo(
      id: json['id'].toString(),
      photographer: json['photographer'],
      imageMedium: json['src']['medium'],
      imageLarge: json['src']['large2x'],
      imageOriginal: json['src']['original'] ?? json['src']['large2x'],
      avgColor: json['avg_color'] ?? '#1a1a2e',
    );
  }

  Color get dominantColor {
    String hex = avgColor.replaceAll('#', '');
    if (hex.length == 6) {
      return Color(int.parse('FF$hex', radix: 16));
    }
    return const Color(0xFF1a1a2e);
  }

  // Get shareable URL (Pexels photo page)
  String get shareUrl => 'https://www.pexels.com/photo/$id/';
}

// =============================================
// HOME SCREEN - MAIN WIDGET
// =============================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<Photo> images = [];
  int page = 1;
  int _initialRandomPage = 1; // Random starting page for variety
  bool isLoading = false;
  bool hasError = false;
  bool _favoritesInitialized = false;
  final ScrollController _scrollController = ScrollController();

  late AnimationController _ambientController;
  late AnimationController _pulseController;

  final List<Map<String, dynamic>> categories = [
    {'name': 'Trending', 'icon': Icons.trending_up_rounded},
    {'name': 'Nature', 'icon': Icons.park_rounded},
    {'name': 'Cyberpunk', 'icon': Icons.blur_on_rounded},
    {'name': 'Abstract', 'icon': Icons.auto_awesome_rounded},
    {'name': 'Anime', 'icon': Icons.animation_rounded},
    {'name': 'Minimal', 'icon': Icons.crop_square_rounded},
    {'name': 'Neon', 'icon': Icons.light_mode_rounded},
    {'name': 'Space', 'icon': Icons.rocket_launch_rounded},
  ];
  String selectedCategory = 'Trending';
  String? _currentColorFilter;

  @override
  void initState() {
    super.initState();

    // Set random starting page (1-20) for variety each time app opens
    _initialRandomPage = Random().nextInt(20) + 1;
    page = _initialRandomPage;

    // Initialize favorites service
    _initFavorites();

    // Ambient animation for background effects
    _ambientController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat(reverse: true);

    // Pulse animation for glow effects
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    fetchApi();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 400 &&
          !isLoading) {
        page++;
        fetchApi();
      }
    });
  }

  Future<void> _initFavorites() async {
    await FavoritesService.init();
    if (mounted) {
      setState(() {
        _favoritesInitialized = true;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _ambientController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> fetchApi({bool newCategory = false, String? colorFilter}) async {
    if (newCategory) {
      setState(() {
        images.clear();
        page = 1;
        isLoading = true;
        hasError = false;
      });
    } else {
      if (images.isEmpty) {
        setState(() {
          isLoading = true;
          hasError = false;
        });
      }
    }

    try {
      String url;
      
      // If color filter is provided, use color search
      if (colorFilter != null || _currentColorFilter != null) {
        final color = colorFilter ?? _currentColorFilter!;
        url = 'https://api.pexels.com/v1/search?query=wallpaper&color=$color&per_page=20&page=$page';
      } else if (selectedCategory == 'Trending') {
        url = 'https://api.pexels.com/v1/curated?per_page=20&page=$page';
      } else if (selectedCategory.startsWith('Color:')) {
        // Already handled by color filter above
        url = 'https://api.pexels.com/v1/curated?per_page=20&page=$page';
      } else {
        url =
            'https://api.pexels.com/v1/search?query=${selectedCategory.toLowerCase()}&per_page=20&page=$page';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization':
              'RyEfo3FjOnqvTpmZa283llpDUgiZo2BNCSSDdg0r8aBchJued1OMbeRe',
        },
      );

      if (response.statusCode == 200) {
        Map result = jsonDecode(response.body);
        List photosJson = result['photos'];
        setState(() {
          images.addAll(
            photosJson.map((json) => Photo.fromJson(json)).toList(),
          );
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    }
  }

  void _openFavoritesPage() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            FavoritesScreen(
          onPhotoTap: (photo) => openFullScreen(photo),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void openFullScreen(Photo photo) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            WallpaperDetailScreen(
          photo: photo,
          onFavoriteChanged: () {
            setState(() {}); // Refresh to update favorite states
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.1),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Animated Background Gradient Meshes
          _buildAnimatedBackground(),

          // Main Content
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Glassmorphic Header
                _buildGlassHeader(),

                const SizedBox(height: 8),

                // Category Pills
                _buildCategoryPills(),

                const SizedBox(height: 16),

                // Vertical Scrolling Wallpaper Cards
                Expanded(
                  child: _buildWallpaperList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, child) {
        return Stack(
          children: [
            // Top-left purple mesh
            Positioned(
              top: -200 + (50 * _ambientController.value),
              left: -200 + (30 * _ambientController.value),
              child: Container(
                width: 500,
                height: 500,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF6B4EE6).withOpacity(0.25),
                      const Color(0xFF6B4EE6).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom-right cyan mesh
            Positioned(
              bottom: -250 + (40 * _ambientController.value),
              right: -200 + (50 * _ambientController.value),
              child: Container(
                width: 550,
                height: 550,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF00D9FF).withOpacity(0.2),
                      const Color(0xFF00D9FF).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            // Center pink accent
            Positioned(
              top: MediaQuery.of(context).size.height * 0.4,
              left: MediaQuery.of(context).size.width * 0.3,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFF006E).withOpacity(0.12),
                      const Color(0xFFFF006E).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGlassHeader() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFFFFFFFF), Color(0xFFB4B4B4)],
                      ).createShader(bounds),
                      child: const Text(
                        "Kalaakriti",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Live Wallpapers",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildGlassIconButton(Icons.palette_rounded, () {
                      _showColorSearchSheet();
                    }),
                    const SizedBox(width: 10),
                    _buildGlassIconButton(Icons.search_rounded, () {
                      _showSearchDialog();
                    }),
                    const SizedBox(width: 10),
                    _buildGlassIconButton(Icons.settings_rounded, () {
                      _openSettings();
                    }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSettings() async {
    HapticFeedback.lightImpact();
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const SettingsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
      ),
    );

    // If a color was returned, search by that color
    if (result != null && result is ColorOption) {
      _searchByColor(result);
    }
  }

  void _showColorSearchSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => ColorSearchBottomSheet(
        onColorSelected: (colorOption) {
          Navigator.pop(context);
          _searchByColor(colorOption);
        },
      ),
    );
  }

  void _searchByColor(ColorOption colorOption) {
    HapticFeedback.mediumImpact();
    setState(() {
      selectedCategory = 'Color: ${colorOption.name}';
      _currentColorFilter = colorOption.apiValue;
    });
    fetchApi(newCategory: true, colorFilter: colorOption.apiValue);
    
    Fluttertoast.showToast(
      msg: "🎨 Searching ${colorOption.name} wallpapers...",
      backgroundColor: colorOption.color,
      textColor: colorOption.name == 'White' || colorOption.name == 'Yellow' 
          ? Colors.black 
          : Colors.white,
    );
  }

  void _showSearchDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SearchBottomSheet(
        onSearch: (query) {
          Navigator.pop(context);
          setState(() {
            selectedCategory = query;
            _currentColorFilter = null;
          });
          fetchApi(newCategory: true);
        },
      ),
    );
  }


  Widget _buildGlassIconButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
          ),
        ),
        child: Icon(icon, color: Colors.white70, size: 22),
      ),
    );
  }

  Widget _buildCategoryPills() {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category['name'] == selectedCategory;

          return GestureDetector(
            onTap: () {
              if (!isSelected) {
                HapticFeedback.selectionClick();
                setState(() {
                  selectedCategory = category['name'];
                });
                fetchApi(newCategory: true);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.only(right: 10),
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 20 : 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isSelected ? null : Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : Colors.white.withOpacity(0.08),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF6B4EE6).withOpacity(0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    category['icon'],
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withOpacity(0.6),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    category['name'],
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withOpacity(0.7),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWallpaperList() {
    if (images.isEmpty && isLoading) {
      return _buildLoadingState();
    }

    if (images.isEmpty && hasError) {
      return _buildErrorState();
    }

    return RefreshIndicator(
      onRefresh: _refreshWallpapers,
      color: const Color(0xFF6B4EE6),
      backgroundColor: const Color(0xFF1A1A2E),
      strokeWidth: 3,
      displacement: 60,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        itemCount: images.length + (isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == images.length) {
            return _buildLoadingIndicator();
          }

          final photo = images[index];
          return AnimatedWallpaperCard(
            photo: photo,
            index: index,
            onTap: () => openFullScreen(photo),
            pulseAnimation: _pulseController,
            isFavorite: _favoritesInitialized
                ? FavoritesService.isFavorite(photo.id)
                : false,
            onFavoriteToggle: () async {
              await FavoritesService.toggleFavorite(photo);
              setState(() {});
              _showFavoriteToast(FavoritesService.isFavorite(photo.id));
            },
            onShare: () => _shareWallpaper(photo),
          );
        },
      ),
    );
  }

  Future<void> _refreshWallpapers() async {
    HapticFeedback.mediumImpact();
    
    // Generate new random starting page for fresh content
    _initialRandomPage = Random().nextInt(20) + 1;
    
    setState(() {
      images.clear();
      page = _initialRandomPage;
      hasError = false;
    });

    // Add a small delay for visual feedback
    await Future.delayed(const Duration(milliseconds: 300));
    
    await fetchApi(newCategory: true);
    
    Fluttertoast.showToast(
      msg: "✨ Fresh wallpapers loaded!",
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: const Color(0xFF6B4EE6),
      textColor: Colors.white,
    );
  }

  void _showFavoriteToast(bool isFavorite) {
    Fluttertoast.showToast(
      msg: isFavorite ? "Added to favorites ❤️" : "Removed from favorites",
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isFavorite
          ? const Color(0xFF6B4EE6)
          : const Color(0xFF2A2A3E),
      textColor: Colors.white,
    );
  }

  Future<void> _shareWallpaper(Photo photo) async {
    HapticFeedback.lightImpact();
    try {
      await Share.share(
        '🎨 Check out this amazing wallpaper by ${photo.photographer}!\n\n${photo.shareUrl}\n\nDownload Kalaakriti for more stunning wallpapers!',
        subject: 'Amazing Wallpaper by ${photo.photographer}',
      );
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Failed to share wallpaper",
        backgroundColor: Colors.redAccent,
      );
    }
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                const Color(0xFF6B4EE6).withOpacity(0.8),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Loading wallpapers...",
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              color: Colors.white38,
              size: 36,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Failed to load wallpapers",
            style: TextStyle(
              color: Colors.white54,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => fetchApi(newCategory: true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6B4EE6).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Text(
                "Try Again",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Center(
        child: SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(
              const Color(0xFF6B4EE6).withOpacity(0.7),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================
// SEARCH BOTTOM SHEET
// =============================================
class SearchBottomSheet extends StatefulWidget {
  final Function(String) onSearch;

  const SearchBottomSheet({super.key, required this.onSearch});

  @override
  State<SearchBottomSheet> createState() => _SearchBottomSheetState();
}

class _SearchBottomSheetState extends State<SearchBottomSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E).withOpacity(0.9),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Title
                const Text(
                  "Search Wallpapers",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 20),

                // Search Input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: InputDecoration(
                      hintText: "Try 'mountains', 'ocean', 'city'...",
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 15,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 18,
                      ),
                    ),
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty) {
                        widget.onSearch(value.trim());
                      }
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Search Button
                GestureDetector(
                  onTap: () {
                    if (_controller.text.trim().isNotEmpty) {
                      widget.onSearch(_controller.text.trim());
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6B4EE6).withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        "Search",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================
// COLOR SEARCH BOTTOM SHEET
// =============================================
class ColorSearchBottomSheet extends StatelessWidget {
  final Function(ColorOption) onColorSelected;

  const ColorSearchBottomSheet({super.key, required this.onColorSelected});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E).withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.palette_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Search by Color",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                "Tap a color to find matching wallpapers",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 28),

              // Color Grid
              Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: ColorSearchService.availableColors.map((colorOption) {
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onColorSelected(colorOption);
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: colorOption.color,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.25),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colorOption.color.withOpacity(0.5),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            colorOption.name.length > 5 
                                ? colorOption.name.substring(0, 5) 
                                : colorOption.name,
                            style: TextStyle(
                              color: colorOption.name == 'White' ||
                                      colorOption.name == 'Yellow'
                                  ? Colors.black87
                                  : Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================
// FAVORITES SCREEN
// ==============================================
class FavoritesScreen extends StatefulWidget {
  final Function(Photo) onPhotoTap;

  const FavoritesScreen({super.key, required this.onPhotoTap});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Photo> favorites = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  void _loadFavorites() {
    setState(() {
      favorites = FavoritesService.getAllFavorites();
    });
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
            right: -150,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFF006E).withOpacity(0.2),
                    const Color(0xFFFF006E).withOpacity(0.0),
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
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        "Favorites",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        "${favorites.length} items",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                // Favorites Grid
                Expanded(
                  child: favorites.isEmpty
                      ? _buildEmptyState()
                      : GridView.builder(
                          padding: const EdgeInsets.all(20),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: 0.7,
                          ),
                          itemCount: favorites.length,
                          itemBuilder: (context, index) {
                            final photo = favorites[index];
                            return GestureDetector(
                              onTap: () => widget.onPhotoTap(photo),
                              onLongPress: () {
                                _showRemoveDialog(photo);
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 15,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      CachedNetworkImage(
                                        imageUrl: photo.imageMedium,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        left: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withOpacity(0.8),
                                              ],
                                            ),
                                          ),
                                          child: Text(
                                            photo.photographer,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.black.withOpacity(0.4),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.favorite_rounded,
                                            color: Color(0xFFFF006E),
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.favorite_border_rounded,
              color: Colors.white24,
              size: 48,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "No favorites yet",
            style: TextStyle(
              color: Colors.white54,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Tap the heart icon to save wallpapers",
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveDialog(Photo photo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          "Remove from favorites?",
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          "Remove ${photo.photographer}'s wallpaper from your favorites?",
          style: TextStyle(color: Colors.white.withOpacity(0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.white.withOpacity(0.6)),
            ),
          ),
          TextButton(
            onPressed: () async {
              await FavoritesService.removeFavorite(photo.id);
              Navigator.pop(context);
              _loadFavorites();
            },
            child: const Text(
              "Remove",
              style: TextStyle(color: Color(0xFFFF006E)),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================
// ANIMATED WALLPAPER CARD
// =============================================
class AnimatedWallpaperCard extends StatefulWidget {
  final Photo photo;
  final int index;
  final VoidCallback onTap;
  final AnimationController pulseAnimation;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onShare;

  const AnimatedWallpaperCard({
    super.key,
    required this.photo,
    required this.index,
    required this.onTap,
    required this.pulseAnimation,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onShare,
  });

  @override
  State<AnimatedWallpaperCard> createState() => _AnimatedWallpaperCardState();
}

class _AnimatedWallpaperCardState extends State<AnimatedWallpaperCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _hoverController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration:
          Duration(milliseconds: 400 + (widget.index * 50).clamp(0, 300)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.identity()..scale(_isPressed ? 0.97 : 1.0),
          margin: const EdgeInsets.only(bottom: 20),
          child: Stack(
            children: [
              // Glow Effect Behind Card
              AnimatedBuilder(
                animation: widget.pulseAnimation,
                builder: (context, child) {
                  final pulseValue =
                      0.3 + (widget.pulseAnimation.value * 0.3);
                  return Positioned.fill(
                    child: Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: widget.photo.dominantColor
                                .withOpacity(pulseValue * 0.4),
                            blurRadius: 40,
                            spreadRadius: 5,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Main Card
              Container(
                height: 280,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 25,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Wallpaper Image
                      Hero(
                        tag: 'wallpaper_${widget.photo.id}',
                        child: CachedNetworkImage(
                          imageUrl: widget.photo.imageLarge,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              _buildShimmerPlaceholder(),
                          errorWidget: (context, url, error) => Container(
                            color: const Color(0xFF1a1a2e),
                            child: const Icon(Icons.broken_image_rounded,
                                color: Colors.white24, size: 40),
                          ),
                        ),
                      ),

                      // Gradient Overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.transparent,
                              Colors.black.withOpacity(0.3),
                              Colors.black.withOpacity(0.85),
                            ],
                            stops: const [0.0, 0.4, 0.7, 1.0],
                          ),
                        ),
                      ),

                      // Top Action Buttons
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Row(
                          children: [
                            // Share Button
                            _buildActionButton(
                              icon: Icons.share_rounded,
                              onTap: widget.onShare,
                            ),
                            const SizedBox(width: 8),
                            // Favorite Button
                            _buildActionButton(
                              icon: widget.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              onTap: widget.onFavoriteToggle,
                              isActive: widget.isFavorite,
                            ),
                          ],
                        ),
                      ),

                      // Glassmorphic Info Panel
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.12),
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Info Section
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          widget.photo.photographer,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF6B4EE6)
                                                    .withOpacity(0.3),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                "4K",
                                                style: TextStyle(
                                                  color: Color(0xFFB4A0FF),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(
                                              Icons.touch_app_rounded,
                                              color:
                                                  Colors.white.withOpacity(0.5),
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              "Tap to preview",
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.5),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Preview Indicator
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF6B4EE6),
                                          Color(0xFF9B4DCA)
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF6B4EE6)
                                              .withOpacity(0.4),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Animated Live Indicator
                      Positioned(
                        top: 16,
                        left: 16,
                        child: _buildLiveIndicator(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? const Color(0xFFFF006E) : Colors.white,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.linear,
      builder: (context, value, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-2 + 4 * value, -0.5),
              end: Alignment(-1 + 4 * value, 0.5),
              colors: const [
                Color(0xFF1a1a2e),
                Color(0xFF2a2a4e),
                Color(0xFF1a1a2e),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLiveIndicator() {
    return AnimatedBuilder(
      animation: widget.pulseAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF00FF88),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00FF88).withOpacity(
                          0.3 + widget.pulseAnimation.value * 0.4),
                      blurRadius: 6,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                "LIVE",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// =============================================
// WALLPAPER DETAIL SCREEN
// =============================================
class WallpaperDetailScreen extends StatefulWidget {
  final Photo photo;
  final VoidCallback? onFavoriteChanged;

  const WallpaperDetailScreen({
    super.key,
    required this.photo,
    this.onFavoriteChanged,
  });

  @override
  State<WallpaperDetailScreen> createState() => _WallpaperDetailScreenState();
}

class _WallpaperDetailScreenState extends State<WallpaperDetailScreen> {
  late bool _isFavorite;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    _isFavorite = FavoritesService.isFavorite(widget.photo.id);
  }

  void _showApplyWallpaperSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ApplyWallpaperBottomSheet(
        photo: widget.photo,
        onApply: _applyWallpaper,
      ),
    );
  }

  Future<void> _applyWallpaper(int location) async {
    Navigator.pop(context); // Close bottom sheet
    
    setState(() {
      _isApplying = true;
    });

    // Show loading toast
    Fluttertoast.showToast(
      msg: "Downloading wallpaper...",
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: const Color(0xFF2A2A3E),
      textColor: Colors.white,
    );

    try {
      // Download the image file
      var file = await DefaultCacheManager().getSingleFile(widget.photo.imageOriginal);
      
      // Apply wallpaper based on location
      // location: 1 = Home Screen, 2 = Lock Screen, 3 = Both
      await WallpaperManagerFlutter().setWallpaper(file, location);

      String locationText = '';
      switch (location) {
        case 1:
          locationText = 'Home Screen';
          break;
        case 2:
          locationText = 'Lock Screen';
          break;
        case 3:
          locationText = 'Home & Lock Screen';
          break;
      }

      HapticFeedback.heavyImpact();
      Fluttertoast.showToast(
        msg: "✨ Wallpaper applied to $locationText!",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFF00FF88),
        textColor: Colors.black,
      );
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Failed to apply wallpaper. Please try again.",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.redAccent,
        textColor: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isApplying = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite() async {
    HapticFeedback.lightImpact();
    await FavoritesService.toggleFavorite(widget.photo);
    setState(() {
      _isFavorite = !_isFavorite;
    });
    widget.onFavoriteChanged?.call();

    Fluttertoast.showToast(
      msg: _isFavorite ? "Added to favorites ❤️" : "Removed from favorites",
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor:
          _isFavorite ? const Color(0xFF6B4EE6) : const Color(0xFF2A2A3E),
      textColor: Colors.white,
    );
  }

  Future<void> _shareWallpaper() async {
    HapticFeedback.lightImpact();
    try {
      await Share.share(
        '🎨 Check out this amazing wallpaper by ${widget.photo.photographer}!\n\n${widget.photo.shareUrl}\n\nDownload Kalaakriti for more stunning wallpapers!',
        subject: 'Amazing Wallpaper by ${widget.photo.photographer}',
      );
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Failed to share wallpaper",
        backgroundColor: Colors.redAccent,
      );
    }
  }

  Future<void> _downloadWallpaper() async {
    HapticFeedback.lightImpact();
    await DownloadService.downloadToGallery(
      imageUrl: widget.photo.imageOriginal,
      fileName: '${widget.photo.photographer}_${widget.photo.id}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full Screen Image
          Positioned.fill(
            child: Hero(
              tag: 'wallpaper_${widget.photo.id}',
              child: PhotoView(
                imageProvider:
                    CachedNetworkImageProvider(widget.photo.imageLarge),
                minScale: PhotoViewComputedScale.covered,
                maxScale: PhotoViewComputedScale.covered * 2,
                initialScale: PhotoViewComputedScale.covered,
                loadingBuilder: (context, event) => Container(
                  color: const Color(0xFF0A0A0F),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF6B4EE6),
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Top Action Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGlassButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.pop(context),
                ),
                Row(
                  children: [
                    _buildGlassButton(
                      icon: Icons.download_rounded,
                      onTap: _downloadWallpaper,
                    ),
                    const SizedBox(width: 10),
                    _buildGlassButton(
                      icon: Icons.share_rounded,
                      onTap: _shareWallpaper,
                    ),
                    const SizedBox(width: 10),
                    _buildGlassButton(
                      icon: _isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      onTap: _toggleFavorite,
                      isActive: _isFavorite,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bottom Glass Panel
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Photographer Info
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.person_rounded,
                                color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.photo.photographer,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Photographer • 4K Resolution",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00FF88).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified_rounded,
                                    color: Color(0xFF00FF88), size: 14),
                                SizedBox(width: 4),
                                Text(
                                  "HD",
                                  style: TextStyle(
                                    color: Color(0xFF00FF88),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Apply Button
                      GestureDetector(
                        onTap: _isApplying ? null : _showApplyWallpaperSheet,
                        child: Container(
                          width: double.infinity,
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6B4EE6).withOpacity(0.5),
                                blurRadius: 25,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.wallpaper_rounded,
                                    color: Colors.white, size: 22),
                                SizedBox(width: 12),
                                Text(
                                  "Apply Wallpaper",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Icon(
              icon,
              color: isActive ? const Color(0xFFFF006E) : Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================
// APPLY WALLPAPER BOTTOM SHEET
// =============================================
class ApplyWallpaperBottomSheet extends StatelessWidget {
  final Photo photo;
  final Function(int) onApply;

  const ApplyWallpaperBottomSheet({
    super.key,
    required this.photo,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E).withOpacity(0.95),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Preview Image
                Container(
                  height: 120,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: photo.dominantColor.withOpacity(0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CachedNetworkImage(
                      imageUrl: photo.imageMedium,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

                // Title
                const Text(
                  "Apply Wallpaper",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  "Choose where to set this wallpaper",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 28),

                // Options
                _buildOptionButton(
                  context: context,
                  icon: Icons.home_rounded,
                  title: "Home Screen",
                  subtitle: "Set as your home screen wallpaper",
                  onTap: () => onApply(1),
                  gradient: const [Color(0xFF6B4EE6), Color(0xFF9B4DCA)],
                ),

                const SizedBox(height: 12),

                _buildOptionButton(
                  context: context,
                  icon: Icons.lock_rounded,
                  title: "Lock Screen",
                  subtitle: "Set as your lock screen wallpaper",
                  onTap: () => onApply(2),
                  gradient: const [Color(0xFF00D9FF), Color(0xFF0099CC)],
                ),

                const SizedBox(height: 12),

                _buildOptionButton(
                  context: context,
                  icon: Icons.phone_android_rounded,
                  title: "Both Screens",
                  subtitle: "Set for home and lock screen",
                  onTap: () => onApply(3),
                  gradient: const [Color(0xFFFF006E), Color(0xFFCC0055)],
                ),

                const SizedBox(height: 20),

                // Cancel Button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: double.infinity,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        "Cancel",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required List<Color> gradient,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.08),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: gradient[0].withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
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
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withOpacity(0.3),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
