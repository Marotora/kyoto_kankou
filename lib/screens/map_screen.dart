// lib/screens/map_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart';
import 'package:kyoto_tourism_app/screens/spot_detail_screen.dart';
import 'package:kyoto_tourism_app/screens/search_destination_screen.dart'; // 検索画面のインポート
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:kyoto_tourism_app/secrets.dart';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? _currentLocation;
  final MapController _mapController = MapController();

  // 観光地データを保持するリスト
  List<Marker> _touristSpotMarkers = [];
  LatLng? _destinationLocation; // 目的地の緯度経度
  List<LatLng> _routePoints = []; // ルートの座標リスト
  bool _isLoadingRoute = false; // ルート読み込み中フラグ

  // ★追加: 交通手段を保存する変数
  // 利用可能なプロファイル: 'driving-car', 'foot-walking', 'public-transport'
  String _travelMode = 'driving-car'; // デフォルトは車

  @override
  void initState() {
    super.initState();
    _determinePosition();
    _loadTouristSpots(); // 観光地データを読み込む
  }

  // ★修正: メソッドの構文エラーを修正し、クラス内に正しく配置
  
  // マップを長押しして目的地を設定する
  void _setDestinationFromTap(LatLng latLng) {
    if (_currentLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('現在地が取得できていません。')),
      );
      return;
    }

    // 目的地を設定し、UIを更新
    setState(() {
      _destinationLocation = latLng;
      _routePoints = []; // 以前のルートをクリア
    });

    // ルート検索を開始 (選択中の交通手段で)
    _getRoute(latLng, _travelMode);

    // ユーザーへのフィードバック
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('タップした場所を目的地に設定しました。')),
    );
  }

  // 検索画面に遷移する
  Future<void> _navigateToSearch() async {
    final LatLng? selectedDestination = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SearchDestinationScreen(), // 検索画面に遷移
      ),
    );

    if (selectedDestination != null) {
      setState(() {
        _destinationLocation = selectedDestination; // 目的地をセット
        _routePoints = []; // 既存のルートをクリア
      });
      // 目的地に地図を移動させる
      _mapController.move(_destinationLocation!, 15.0);

      // ユーザーにルート検索ボタンを押してもらうための通知
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('目的地が地図上に設定されました。「ルートを表示」ボタンを押してください。')),
      );
    }
  }


  Future<void> _determinePosition() async {
    // ... (このメソッドは変更なし)
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('位置情報サービスが無効です。有効にしてください。')),
      );
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('位置情報へのアクセスが拒否されました。')),
        );
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('位置情報へのアクセスが永久に拒否されています。設定から変更してください。')),
      );
      return Future.error(
          'Location permissions are permanently denied, we cannot request permissions.');
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _mapController.move(_currentLocation!, 15.0);
      });
      print('現在地 (緯度, 経度): ${_currentLocation!.latitude}, ${_currentLocation!.longitude}');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('現在地の取得に失敗しました: $e')),
      );
    }
  }

  // 観光地データをFirestoreから読み込むメソッド
  Future<void> _loadTouristSpots() async {
    // ... (このメソッドは変更なし)
    try {
      final querySnapshot =
          await FirebaseFirestore.instance.collection('tourist_spots').get();
      final List<Marker> markers = [];
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        // TouristSpot オブジェクトを作成
        final spot = TouristSpot.fromFirestore(data, doc.id); // ドキュメントIDも渡す

        markers.add(
          Marker(
            point: LatLng(spot.latitude, spot.longitude),
            width: 100, // マーカーの幅
            height: 100, // マーカーの高さ
            child: GestureDetector(
              // マーカーをタップ可能にする
              onTap: () async {
                // 詳細画面に遷移する処理
                final LatLng? destination = await Navigator.push(
                  // await を追加し、戻り値を受け取る
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        SpotDetailScreen(spot: spot), // TouristSpot オブジェクトを渡す
                  ),
                );
                // 詳細画面から目的地が返された場合
                if (destination != null) {
                  setState(() {
                    _destinationLocation = destination; // 目的地を設定
                    _routePoints = []; // 新しいルートのために既存のルートをクリア
                  });
                  // ★修正: ルート取得を開始する（現在の交通モードで）
                  _getRoute(destination, _travelMode); 
                }
              },

              child: Column(
                children: [
                  const Icon(Icons.location_pin, color: Colors.red, size: 40), // ピンのアイコン
                  Text(
                    spot.name,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      backgroundColor: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis, // 長い名前は省略
                  ),
                ],
              ),
            ),
          ),
        );
      }
      setState(() {
        _touristSpotMarkers = markers;
      });
    } catch (e) {
      print('観光地データの読み込みに失敗しました: $e'); // デバッグ用にエラーを出力
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('観光地データの読み込みに失敗しました: ${e.toString()}')),
      );
    }
  }

  // ★修正: メソッドのシグネチャ（引数）を変更
  Future<void> _getRoute(LatLng destination, String travelMode) async {
    if (_currentLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('現在地が取得できていません。')),
      );
      return;
    }

    print('目的地 (緯度, 経度): ${destination.latitude}, ${destination.longitude}');
    print('移動手段: $travelMode'); // デバッグ用

    setState(() {
      _isLoadingRoute = true; // ルート読み込み中
      _routePoints = []; // 以前のルートをクリアする
    });

    try {
      // ★修正: URLのパス部分を動的に変更
      final Uri uri = Uri.https(
          'api.openrouteservice.org',
          '/v2/directions/$travelMode', // 'driving-car' だった部分を $travelMode に変更
          {
            'geometry': 'true',
            'geometry_simplify': 'false',
          });
      // secrets.dart から API キーを取得
      final String apiKey = openRouteServiceApiKey;

      final Map<String, dynamic> body = {
        "coordinates": [
          [_currentLocation!.longitude, _currentLocation!.latitude], // 経度, 緯度
          [destination.longitude, destination.latitude] // 経度, 緯度
        ]
      };

      final response = await http.post(
        uri,
        headers: {
          'Authorization': apiKey,
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data.containsKey('routes') &&
            data['routes'] is List &&
            data['routes'].isNotEmpty) {
          final routeData = data['routes'][0];
          final List<LatLng> parsedCoordinates = [];

          // 1. GeoJSON形式（Map with 'coordinates' key）の処理
          if (routeData.containsKey('geometry') &&
              routeData['geometry'] is Map &&
              (routeData['geometry'] as Map).containsKey('coordinates')) {
            final List<dynamic> geometryCoords =
                (routeData['geometry'] as Map)['coordinates'];

            for (var coord in geometryCoords) {
              if (coord is List &&
                  coord.length == 2 &&
                  coord[0] is num &&
                  coord[1] is num) {
                // GeoJSON形式は [経度, 緯度] の順 -> LatLngでは [緯度, 経度]
                parsedCoordinates
                    .add(LatLng(coord[1].toDouble(), coord[0].toDouble()));
              }
            }

            // 2. エンコードポリライン文字列形式（String）の処理
          } else if (routeData.containsKey('geometry') &&
              routeData['geometry'] is String) {
            final polylineString = routeData['geometry'] as String;
            List<PointLatLng> decodedPoints =
                PolylinePoints.decodePolyline(polylineString);

            for (var point in decodedPoints) {
              parsedCoordinates.add(LatLng(point.latitude, point.longitude));
            }
          }

          // 座標データが存在する場合の最終処理
          if (parsedCoordinates.isNotEmpty) {
            setState(() {
              _routePoints = parsedCoordinates;
              // 現在地と目的地を含むようにズームレベルを調整
              final bounds = LatLngBounds(_currentLocation!, destination);
              _mapController.fitCamera(CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.all(50.0),
              ));
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ルートが表示されました。')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ルート座標が見つかりませんでした。')),
            );
          }
        } else {
          print('Error: "routes" field is missing or not a List/empty in response.');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('APIレスポンスにルート情報が見つかりません。')),
          );
        }
      } else {
        print('OpenRouteService API エラー: ${response.statusCode}');
        print('エラー詳細: ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('ルートの取得に失敗しました。ステータスコード: ${response.statusCode}')),
        );
      }
    } catch (e) {
      print('ルート取得中に例外が発生しました: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ルート取得中にエラーが発生しました: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoadingRoute = false; // ルート読み込み完了（成功/失敗にかかわらず）
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final LatLng kyotoCenter = LatLng(35.008, 135.768);

    return Scaffold(
      appBar: AppBar(
        title: const Text('マップ & ルート案内 (OSM)'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation ?? kyotoCenter,
              initialZoom: _currentLocation != null ? 15.0 : 12.0,
              minZoom: 5.0,
              maxZoom: 18.0,
              // ★修正: onLongPress (地図の長押し) を追加
              onLongPress: (tapPosition, latLng) {
                _setDestinationFromTap(latLng);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kyototourismapp.kyoto_tourism_app',
                subdomains: const ['a', 'b', 'c'],
              ),
              // 現在地マーカー
              if (_currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 80,
                      height: 80,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              // 目的地マーカー
              if (_destinationLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _destinationLocation!,
                      width: 80,
                      height: 80,
                      child: const Icon(
                        Icons.flag, // 旗のアイコン
                        color: Colors.green, // 目的地の色
                        size: 40,
                      ),
                    ),
                  ],
                ),
              // 観光地マーカーレイヤー
              // ★修正: (赤い画面エラー対策)
              if (_touristSpotMarkers.isNotEmpty)
                MarkerLayer(
                  markers: _touristSpotMarkers,
                ),
              // PolylineLayer
              // ★修正: (赤い画面エラー対策)
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: Colors.blue,
                      strokeWidth: 5.0,
                    ),
                  ],
                ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  
                  // ★★★ 交通手段の選択ボタン ★★★
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'driving-car',
                        icon: Icon(Icons.directions_car),
                        label: Text('車'),
                      ),
                      ButtonSegment(
                        value: 'public-transport',
                        icon: Icon(Icons.directions_bus),
                        label: Text('公共交通'),
                      ),
                      ButtonSegment(
                        value: 'foot-walking',
                        icon: Icon(Icons.directions_walk),
                        label: Text('徒歩'),
                      ),
                    ],
                    selected: {_travelMode}, // 現在選択中のモード
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() {
                        // 選択されたモードを更新
                        _travelMode = newSelection.first; 
                      });
                    },
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const SizedBox(height: 16), // ボタン間のスペースを調整
                  
                  // ★★★ ここから下のボタン群 ★★★
                  ElevatedButton(
                    onPressed: () {
                      _determinePosition();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('現在地を更新しました。')),
                      );
                    },
                    child: const Text('現在地を更新'),
                  ),
                  const SizedBox(height: 8),

                  // 目的地を検索ボタン
                  ElevatedButton(
                    onPressed: _navigateToSearch, // 検索画面に遷移
                    child: const Text('目的地を検索'),
                  ),
                  const SizedBox(height: 8),

                  // ルートを表示ボタン (目的地が設定されている場合のみ表示)
                  if (_destinationLocation != null)
                    ElevatedButton(
                      onPressed: _isLoadingRoute
                          ? null
                          : () => _getRoute(_destinationLocation!, _travelMode), // _travelMode を渡す
                      child: _isLoadingRoute
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('ルートを表示'),
                    ),
                  const SizedBox(height: 8),
                  
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      _currentLocation == null
                          ? '現在地を読み込み中...'
                          : '現在地: ${_currentLocation!.latitude.toStringAsFixed(4)}, ${_currentLocation!.longitude.toStringAsFixed(4)}',
                      style: const TextStyle(fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
