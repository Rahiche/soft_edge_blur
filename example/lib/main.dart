import 'package:flutter/material.dart';
import 'package:soft_edge_blur/soft_edge_blur.dart';

import 'showcase/showcase_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoftEdgeBlur.precacheShader();
  runApp(const SoftEdgeBlurDemoApp());
}

class SoftEdgeBlurDemoApp extends StatelessWidget {
  const SoftEdgeBlurDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'soft_edge_blur',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(
        useMaterial3: true,
      ).copyWith(scaffoldBackgroundColor: const Color(0xFF09090B)),
      home: const SoftEdgeShowcasePage(),
    );
  }
}
