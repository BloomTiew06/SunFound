import 'package:flutter/material.dart';

import '../widgets/report_image.dart';

/// Arguments for the full-screen gallery route.
class GalleryArgs {
  final List<String> paths;
  final int initialIndex;
  final String title;

  const GalleryArgs({
    required this.paths,
    this.initialIndex = 0,
    this.title = '',
  });
}

/// Full-screen, swipeable, pinch-to-zoom image viewer.
///
/// Uses a [PageView] for swiping between a report's photos and an
/// [InteractiveViewer] per page for pinch/double-tap zoom.
class ImageGalleryScreen extends StatefulWidget {
  final GalleryArgs args;

  const ImageGalleryScreen({super.key, required this.args});

  @override
  State<ImageGalleryScreen> createState() => _ImageGalleryScreenState();
}

class _ImageGalleryScreenState extends State<ImageGalleryScreen> {
  late final PageController _controller = PageController(
    initialPage: widget.args.initialIndex,
  );
  late int _index = widget.args.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paths = widget.args.paths;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          paths.length > 1
              ? '${_index + 1} of ${paths.length}'
              : widget.args.title,
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: paths.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => _ZoomableImage(path: paths[i]),
            ),
          ),
          if (paths.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < paths.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _index ? Colors.white : Colors.white38,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One gallery page: pinch to zoom, double-tap to toggle 1x/2.5x.
class _ZoomableImage extends StatefulWidget {
  final String path;

  const _ZoomableImage({required this.path});

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom(TapDownDetails details) {
    final zoomedIn = _transform.value.getMaxScaleOnAxis() > 1.1;
    if (zoomedIn) {
      _transform.value = Matrix4.identity();
      return;
    }
    // Zoom in around the tapped point.
    final position = details.localPosition;
    _transform.value = Matrix4.identity()
      ..translateByDouble(-position.dx * 1.5, -position.dy * 1.5, 0, 1)
      ..scaleByDouble(2.5, 2.5, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: _toggleZoom,
      onDoubleTap: () {},
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 4,
        child: Center(
          child: ReportImage(
            path: widget.path,
            fit: BoxFit.contain,
            iconSize: 80,
          ),
        ),
      ),
    );
  }
}
