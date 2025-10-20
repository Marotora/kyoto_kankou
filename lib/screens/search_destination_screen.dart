import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:kyoto_tourism_app/secrets.dart'; // OpenRouteService APIキーを含む

class SearchDestinationScreen extends StatefulWidget {
  const SearchDestinationScreen({super.key});

  @override
  State<SearchDestinationScreen> createState() => _SearchDestinationScreenState();
}

class _SearchDestinationScreenState extends State<SearchDestinationScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;

  // OpenRouteService の Geocoding API を使用して地名検索を行う
  Future<void> _searchPlaces(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final Uri uri = Uri.https(
        'api.openrouteservice.org',
        '/geocode/search',
        {
          'text': query,
          'boundary.country': 'JP', // 日本国内に限定
          'focus.point.lat': '35.0116', // 京都付近にフォーカス
          'focus.point.lon': '135.7681',
        },
      );
      final String apiKey = openRouteServiceApiKey;

      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        final List<Map<String, dynamic>> features = List<Map<String, dynamic>>.from(data['features'] ?? []);
        
        setState(() {
          _searchResults = features;
        });
      } else {
        // エラー処理
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('検索に失敗しました。ステータスコード: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('検索中にエラーが発生しました: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('目的地を検索'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: '地名を入力',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => _searchPlaces(_searchController.text),
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _searchPlaces, // エンターキーでも検索
            ),
          ),
          _isLoading
              ? const LinearProgressIndicator()
              : Expanded(
                  child: ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final feature = _searchResults[index];
                      // ジオコーディングの結果は [経度, 緯度] の順
                      final List<double> coords = List<double>.from(feature['geometry']['coordinates']);
                      final LatLng latLng = LatLng(coords[1], coords[0]); 
                      final String name = feature['properties']['name'] ?? '名前なし';
                      final String label = feature['properties']['label'] ?? '住所不明';

                      return ListTile(
                        title: Text(name),
                        subtitle: Text(label),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          // MapScreenに座標を返し、目的地として設定させる
                          Navigator.pop(context, latLng);
                        },
                      );
                    },
                  ),
                ),
        ],
      ),
    );
  }
}
