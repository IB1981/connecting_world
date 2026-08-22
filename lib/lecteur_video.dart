import 'package:flutter/material.dart';

import 'lecteur_video_fake.dart'
    if (dart.library.js_util) 'lecteur_video_web.dart';

class LecteurVideoWidget extends StatefulWidget {
  final String videoUrl;

  const LecteurVideoWidget({super.key, required this.videoUrl});

  @override
  State<LecteurVideoWidget> createState() => _LecteurVideoWidgetState();
}

class _LecteurVideoWidgetState extends State<LecteurVideoWidget> {
  late String _viewId;
  late String _urlPropre;

  @override
  void initState() {
    super.initState();
    _urlPropre = widget.videoUrl.trim();
    if (_urlPropre.startsWith('"') && _urlPropre.endsWith('"')) {
      _urlPropre = _urlPropre.substring(1, _urlPropre.length - 1);
    }

    _viewId = 'video-player-${DateTime.now().millisecondsSinceEpoch}';
    registerWebVideoView(_viewId, _urlPropre);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool estGrandEcran = constraints.maxWidth > 700;

        return Center(
          child: Container(
            constraints: BoxConstraints(
              maxWidth: estGrandEcran ? 800 : double.infinity,
            ),
            height: estGrandEcran ? 450 : 250,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: buildWebPlatformView(_viewId, _urlPropre),
          ),
        );
      },
    );
  }
}
