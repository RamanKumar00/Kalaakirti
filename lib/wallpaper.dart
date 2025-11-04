import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';

class Photo {
  final String id;
  final String photographer;
  final String imageMedium;
  final String imageLarge;

  Photo({
    required this.id,
    required this.photographer,
    required this.imageMedium,
    required this.imageLarge,
  });

  factory Photo.fromJson(Map<String, dynamic> json) {
    return Photo(
      id: json['id'].toString(),
      photographer: json['photographer'],
      imageMedium: json['src']['medium'],
      imageLarge: json['src']['large2x'],
    );
  }
}

class Wallpaper extends StatefulWidget {
  const Wallpaper({super.key});

  @override
  State<Wallpaper> createState() => _WallpaperState();
}

class _WallpaperState extends State<Wallpaper> {
  List<Photo> images = [];
  int page = 1;
  bool isLoading = false;
  bool hasError = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    fetchapi();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !isLoading) {
        page++;
        fetchapi();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  fetchapi() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final response = await http.get(
        Uri.parse('https://api.pexels.com/v1/curated?per_page=30&page=$page'),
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
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  void openFullScreen(Photo photo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Center(
                child: Hero(
                  tag: photo.id,
                  child: PhotoView(
                    imageProvider: NetworkImage(photo.imageLarge),
                  ),
                ),
              ),
              // Back button
              Positioned(
                top: 40,
                left: 20,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: images.isEmpty && isLoading
            ? const Center(child: CircularProgressIndicator())
            : images.isEmpty && hasError
                ? const Center(child: Text("Failed to load images"))
                : GridView.builder(
                    controller: _scrollController,
                    itemCount: images.length + (isLoading ? 1 : 0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                      childAspectRatio: 2 / 3,
                    ),
                    itemBuilder: (context, index) {
                      if (index == images.length) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      final photo = images[index];
                      return GestureDetector(
                        onTap: () => openFullScreen(photo),
                        child: Hero(
                          tag: photo.id,
                          child: CachedNetworkImage(
                            imageUrl: photo.imageMedium,
                            placeholder: (context, url) =>
                                Container(color: Colors.grey[300]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
