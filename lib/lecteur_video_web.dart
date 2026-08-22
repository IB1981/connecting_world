// ignore: avoid_web_libraries_in_flutter
import 'dart:ui_web' as ui;
import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

void registerWebVideoView(String viewId, String videoUrl) {
  final videoElement = html.VideoElement()
    ..src = videoUrl
    ..crossOrigin = 'anonymous'
    ..style.border = 'none'
    ..style.width = '100%'
    ..style.height = '100%'
    ..controls = true
    ..autoplay = false
    ..style.backgroundColor = 'black';

  ui.platformViewRegistry.registerViewFactory(viewId, (int id) => videoElement);
}

Widget buildWebPlatformView(String viewId, String videoUrl) {
  return HtmlElementView(viewType: viewId);
}
