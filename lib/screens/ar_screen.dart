// lib/screens/ar_screen.dart

import 'package:flutter/material.dart';
import 'package:ar_flutter_plugin/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/widgets/ar_view.dart';

class ARScreen extends StatefulWidget {
  const ARScreen({super.key});

  @override
  State<ARScreen> createState() => _ARScreenState();
}

class _ARScreenState extends State<ARScreen> {
  // late の変数は、ARViewのコールバックで値がセットされます
  late ARSessionManager arSessionManager;
  late ARObjectManager arObjectManager;

  @override
  void dispose() {
    // セッションマネージャーが初期化済みであれば解放
    if (arSessionManager != null) {
      arSessionManager.dispose();
    }
    super.dispose();
  }

  // ★★★ onARViewCreated の修正 ★★★
  // dynamic 型を使って型エラーを回避
  void onARViewCreated(ARSessionManager arSessionManager, ARObjectManager arObjectManager, dynamic arAnchorManager, dynamic arHitTestManager) {
    this.arSessionManager = arSessionManager;
    this.arObjectManager = arObjectManager;

   
    
  }
  

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('AR 観光ガイド'),
    ),
    body: ARView(
      onARViewCreated: onARViewCreated,
    ),
  );
}
}