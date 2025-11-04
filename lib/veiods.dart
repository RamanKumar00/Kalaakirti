import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

class VideoItem {
  final String id;
  final String url;
  final String thumbnail;

  VideoItem({
    required this.id,
    required this.url,
    required this.thumbnail,
  });

  factory VideoItem.fromJson(Map<String, dynamic> json) {
    final files = json['video_files'] as List;
    files.sort((a, b) => b['width'].compareTo(a['width']));
    return VideoItem(
      id: json['id'].toString(),
      url: files.first['link'],
      thumbnail: json['image'],
    );
  }
}

class VideoPage extends StatefulWidget {
  final String query; 
  const VideoPage({super.key, this.query = "nature"});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  List<VideoItem> videos = [];
  int page = 1;
  bool isLoading = false;
  bool hasError = false;
  final ScrollController _scrollController = ScrollController();
  final String apiKey = 'RyEfo3FjOnqvTpmZa283llpDUgiZo2BNCSSDdg0r8aBchJued1OMbeRe';

  @override
  void initState() {
    super.initState();
    fetchVideos();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !isLoading) {
        page++;
        fetchVideos();
      }
    });
  }

  Future<void> fetchVideos() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final response = await http.get(
        Uri.parse('https://api.pexels.com/videos/search?query=${widget.query}&per_page=20&page=$page'),
        headers: {'Authorization': apiKey},
      );

      if (response.statusCode == 200) {
        Map data = jsonDecode(response.body);
        List videosJson = data['videos'];

        setState(() {
          videos.addAll(
            videosJson.map((json) => VideoItem.fromJson(json)).toList(),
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

  void openVideoPlayer(VideoItem video) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(video: video),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: videos.isEmpty && isLoading
            ? const Center(child: CircularProgressIndicator())
            : videos.isEmpty && hasError
                ? const Center(child: Text("Failed to load videos"))
                : GridView.builder(
                    controller: _scrollController,
                    itemCount: videos.length + (isLoading ? 1 : 0),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                      childAspectRatio: 16/9,
                    ),
                    itemBuilder: (context, index) {
                      if (index == videos.length) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final video = videos[index];
                      return GestureDetector(
                        onTap: () => openVideoPlayer(video),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Image.network(video.thumbnail, fit: BoxFit.cover),
                            const Icon(Icons.play_circle_fill,
                                color: Colors.white, size: 50),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class VideoPlayerScreen extends StatefulWidget {
  final VideoItem video;
  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller;
  bool isLoading = true;
  bool isPlaying = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.video.url))
      ..initialize().then((_) {
        setState(() => isLoading = false);
        _controller.play();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void togglePlayPause() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
        isPlaying = false;
      } else {
        _controller.play();
        isPlaying = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: isLoading
                ? const CircularProgressIndicator()
                : AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
          ),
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
    );
  }
}
