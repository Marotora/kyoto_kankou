import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart';
import 'package:latlong2/latlong.dart';

class TourCourseScreen extends StatefulWidget {
  const TourCourseScreen({super.key});

  @override
  State<TourCourseScreen> createState() => _TourCourseScreenState();
}

class _TourCourseScreenState extends State<TourCourseScreen> {
  List<TouristSpot> _allSpots = [];
  List<TouristSpot> _selectedSpots = [];
  bool _isLoading = true;
  String _selectedTheme = 'custom';

  // テーマ別おすすめコース
  final Map<String, Map<String, dynamic>> _themeCourses = {
    'historical': {
      'name': '歴史探訪コース',
      'icon': Icons.temple_buddhist,
      'color': Colors.brown,
      'description': '京都の歴史的建造物を巡る',
      'duration': '4-5時間',
    },
    'nature': {
      'name': '自然満喫コース',
      'icon': Icons.park,
      'color': Colors.green,
      'description': '庭園と自然の美しさを楽しむ',
      'duration': '3-4時間',
    },
    'culture': {
      'name': '文化体験コース',
      'icon': Icons.brush,
      'color': Colors.purple,
      'description': '伝統文化と芸術に触れる',
      'duration': '5-6時間',
    },
    'photo': {
      'name': 'インスタ映えコース',
      'icon': Icons.photo_camera,
      'color': Colors.pink,
      'description': '写真撮影に最適なスポット',
      'duration': '3-4時間',
    },
    'custom': {
      'name': 'カスタムコース',
      'icon': Icons.tune,
      'color': Colors.teal,
      'description': '自分だけのコースを作成',
      'duration': '自由',
    },
  };

  @override
  void initState() {
    super.initState();
    _loadSpots();
  }

  Future<void> _loadSpots() async {
    setState(() => _isLoading = true);
    
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('tourist_spots')
          .get();
      
      setState(() {
        _allSpots = querySnapshot.docs
            .map((doc) => TouristSpot.fromFirestore(doc.data(), doc.id))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print('スポットの読み込みに失敗: $e');
      setState(() => _isLoading = false);
    }
  }

  void _toggleSpotSelection(TouristSpot spot) {
    setState(() {
      if (_selectedSpots.contains(spot)) {
        _selectedSpots.remove(spot);
      } else {
        if (_selectedSpots.length < 5) {
          _selectedSpots.add(spot);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('最大5箇所まで選択できます')),
          );
        }
      }
    });
  }

  List<TouristSpot> _optimizeRoute(List<TouristSpot> spots, LatLng? startLocation) {
    if (spots.isEmpty) return [];
    if (spots.length == 1) return spots;

    // 簡易的な最近傍法による巡回セールスマン問題の近似解
    List<TouristSpot> optimized = [];
    List<TouristSpot> remaining = List.from(spots);
    
    // 開始地点に最も近いスポットを選択
    if (startLocation != null) {
      TouristSpot? nearest;
      double minDistance = double.infinity;
      
      for (var spot in remaining) {
        final distance = _calculateDistance(
          startLocation.latitude,
          startLocation.longitude,
          spot.latitude,
          spot.longitude,
        );
        if (distance < minDistance) {
          minDistance = distance;
          nearest = spot;
        }
      }
      
      if (nearest != null) {
        optimized.add(nearest);
        remaining.remove(nearest);
      }
    } else {
      // 開始地点がない場合は最初のスポットから開始
      optimized.add(remaining.first);
      remaining.removeAt(0);
    }

    // 残りのスポットを最近傍法で追加
    while (remaining.isNotEmpty) {
      final current = optimized.last;
      TouristSpot? nearest;
      double minDistance = double.infinity;
      
      for (var spot in remaining) {
        final distance = _calculateDistance(
          current.latitude,
          current.longitude,
          spot.latitude,
          spot.longitude,
        );
        if (distance < minDistance) {
          minDistance = distance;
          nearest = spot;
        }
      }
      
      if (nearest != null) {
        optimized.add(nearest);
        remaining.remove(nearest);
      }
    }
    
    return optimized;
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) * math.cos(_toRadians(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * math.pi / 180;
  }

  double _calculateTotalDistance(List<TouristSpot> spots) {
    if (spots.length < 2) return 0;
    
    double total = 0;
    for (int i = 0; i < spots.length - 1; i++) {
      total += _calculateDistance(
        spots[i].latitude,
        spots[i].longitude,
        spots[i + 1].latitude,
        spots[i + 1].longitude,
      );
    }
    return total;
  }

  String _estimateTime(List<TouristSpot> spots) {
    if (spots.isEmpty) return '0分';
    
    // 各スポット1時間 + 移動時間（1kmあたり15分）
    final visitTime = spots.length * 60;
    final distance = _calculateTotalDistance(spots);
    final travelTime = (distance * 15).round();
    final totalMinutes = visitTime + travelTime;
    
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    
    if (hours > 0) {
      return '$hours時間${minutes}分';
    } else {
      return '$minutes分';
    }
  }

  void _showOptimizedRoute() {
    if (_selectedSpots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('スポットを選択してください')),
      );
      return;
    }

    final optimized = _optimizeRoute(_selectedSpots, null);
    final distance = _calculateTotalDistance(optimized);
    final time = _estimateTime(optimized);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.teal.shade700,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white54,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '最適化されたルート',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStatChip(
                        Icons.location_on,
                        '${optimized.length}箇所',
                        Colors.white,
                      ),
                      const SizedBox(width: 12),
                      _buildStatChip(
                        Icons.route,
                        '${distance.toStringAsFixed(1)}km',
                        Colors.white,
                      ),
                      const SizedBox(width: 12),
                      _buildStatChip(
                        Icons.access_time,
                        time,
                        Colors.white,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: optimized.length,
                itemBuilder: (context, index) {
                  final spot = optimized[index];
                  final isLast = index == optimized.length - 1;
                  
                  return Column(
                    children: [
                      _buildRouteSpotCard(spot, index + 1),
                      if (!isLast)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              const SizedBox(width: 40),
                              Icon(Icons.arrow_downward, color: Colors.grey.shade400),
                              const SizedBox(width: 8),
                              Text(
                                '${_calculateDistance(
                                  spot.latitude,
                                  spot.longitude,
                                  optimized[index + 1].latitude,
                                  optimized[index + 1].longitude,
                                ).toStringAsFixed(1)}km',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  // マップ画面でルートを表示
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('マップでルートを確認してください')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text('マップで確認'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteSpotCard(TouristSpot spot, int order) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.teal.shade700,
          child: Text(
            '$order',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          spot.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          spot.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('観光コース'),
        actions: [
          if (_selectedSpots.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                setState(() => _selectedSpots.clear());
              },
              icon: const Icon(Icons.clear, color: Colors.white),
              label: const Text('クリア', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildThemeSelector(),
                _buildSelectedSpotsBar(),
                Expanded(child: _buildSpotsList()),
              ],
            ),
      floatingActionButton: _selectedSpots.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showOptimizedRoute,
              icon: const Icon(Icons.route),
              label: Text('ルート作成 (${_selectedSpots.length})'),
              backgroundColor: Colors.teal.shade700,
            )
          : null,
    );
  }

  Widget _buildThemeSelector() {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _themeCourses.length,
        itemBuilder: (context, index) {
          final themeKey = _themeCourses.keys.elementAt(index);
          final theme = _themeCourses[themeKey]!;
          final isSelected = _selectedTheme == themeKey;
          
          return GestureDetector(
            onTap: () {
              setState(() => _selectedTheme = themeKey);
            },
            child: Container(
              width: 100,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? theme['color'] : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? theme['color'] : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    theme['icon'],
                    color: isSelected ? Colors.white : theme['color'],
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    theme['name'],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedSpotsBar() {
    if (_selectedSpots.isEmpty) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.teal.shade50,
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.teal.shade700, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_selectedSpots.length}箇所選択中 (最大5箇所)',
              style: TextStyle(
                color: Colors.teal.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpotsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _allSpots.length,
      itemBuilder: (context, index) {
        final spot = _allSpots[index];
        final isSelected = _selectedSpots.contains(spot);
        final selectionIndex = _selectedSpots.indexOf(spot);
        
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: ListTile(
            leading: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    spot.imageUrl,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 60,
                      height: 60,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.image),
                    ),
                  ),
                ),
                if (isSelected)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.teal.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '${selectionIndex + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              spot.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              spot.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Checkbox(
              value: isSelected,
              onChanged: (value) => _toggleSpotSelection(spot),
              activeColor: Colors.teal.shade700,
            ),
            onTap: () => _toggleSpotSelection(spot),
          ),
        );
      },
    );
  }
}

// 数学関数用のインポート（pubspec.yamlに追加不要）
import 'dart:math' as math;