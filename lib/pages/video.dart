import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:tipian/pages/onboarding.dart'; // Ensure this points to your onboarding file

class VideoSplashScreen extends StatefulWidget {
  const VideoSplashScreen({super.key});

  @override
  State<VideoSplashScreen> createState() => _VideoSplashScreenState();
}

class _VideoSplashScreenState extends State<VideoSplashScreen> {
  late VideoPlayerController _controller;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    // Initialize the video from your assets folder
    _controller = VideoPlayerController.asset('assets/splash_video.mp4')
      ..initialize().then((_) {
        // Ensure the first frame is shown and play the video
        setState(() {});
        _controller.play();
      });

    // Listen for when the video finishes playing
    _controller.addListener(_checkVideoCompletion);
  }

  void _checkVideoCompletion() {
    if (_controller.value.isInitialized && !_hasNavigated) {
      // Route when the current position reaches the total duration of the video
      if (_controller.value.position >= _controller.value.duration) {
        _hasNavigated = true; // Prevent multiple routing calls
        _routeToNextScreen();
      }
    }
  }

  void _routeToNextScreen() {
    if (!mounted) return;

    // Push replacement removes the splash screen from the backstack
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const OnboardingScreen()),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_checkVideoCompletion);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Match the yellow background of your video to hide any safe-area borders
      backgroundColor: const Color(0xFFFDC02F),
      body: Center(
        child: _controller.value.isInitialized
            // SizedBox.expand forces the video to cover the screen bounds if needed
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit
                      .cover, // Adjust to BoxFit.contain if you don't want clipping
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            // Show a subtle loading indicator while the video parses into memory
            : const CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
