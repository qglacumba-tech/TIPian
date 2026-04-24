// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:tipian/core/app_colors.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final TransformationController _controller = TransformationController();
  TapDownDetails? _tapDetails;
  double _scale = 1.0;

  void _handleDoubleTap() {
    _scale = _scale == 1.0 ? 2.5 : 1.0;
    final position = _tapDetails?.localPosition;
    if (position != null) {
      _controller.value = Matrix4.identity()
        ..translate(-position.dx * (_scale - 1), -position.dy * (_scale - 1))
        ..scale(_scale);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        elevation: 2,
        backgroundColor: AppColors.appBar(context),
        centerTitle: true,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Container(height: 4, color: const Color(0xFFFFC107)),
            ),
            const SizedBox(width: 10),
            Text(
              'T.I.P. Map',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(height: 4, color: const Color(0xFFFFC107)),
            ),
          ],
        ),
      ),
      body: Center(
        child: GestureDetector(
          onDoubleTapDown: (details) => _tapDetails = details,
          onDoubleTap: _handleDoubleTap,
          child: InteractiveViewer(
            transformationController: _controller,
            panEnabled: true,
            minScale: 1,
            maxScale: 5,
            child: Container(
              padding: const EdgeInsets.all(10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset('assets/map.jpg', fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
