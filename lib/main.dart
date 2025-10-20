import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // Firebase CLIで生成されるファイル

import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/ar_screen.dart';
import 'screens/settings_screen.dart'; // 仮で設定画面も

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebaseの初期化
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const KyotoTourismApp());
}

class KyotoTourismApp extends StatelessWidget {
  const KyotoTourismApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '京都市観光案内アプリ',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const MainAppWrapper(), // タブバーを持つメインのラッパーウィジェット
      routes: {
        // 必要に応じて追加のルートを定義
      },
    );
  }
}

// タブバーを持つメインのラッパーウィジェット
class MainAppWrapper extends StatefulWidget {
  const MainAppWrapper({super.key});

  @override
  State<MainAppWrapper> createState() => _MainAppWrapperState();
}

class _MainAppWrapperState extends State<MainAppWrapper> {
  int _selectedIndex = 0;

  // タブで表示する画面のリスト
  static final List<Widget> _widgetOptions = <Widget>[
    const Text('ホーム画面のコンテンツ'), 
    const MapScreen(), // 3Dマップとルート案内
    const ARScreen(),   // AR機能
    const Text('設定画面のコンテンツ'), // 設定など（仮）
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'ホーム',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'マップ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'AR',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: '設定',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.teal[800],
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed, // アイテム数が多い場合に固定する
      ),
    );
  }
}
