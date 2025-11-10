import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _language = 'ja';
  bool _notificationsEnabled = true;
  String _mapStyle = 'standard';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _language = prefs.getString('language') ?? 'ja';
      _notificationsEnabled = prefs.getBool('notifications') ?? true;
      _mapStyle = prefs.getString('map_style') ?? 'standard';
    });
  }

  Future<void> _saveLanguage(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', value);
    setState(() => _language = value);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('言語設定を保存しました')),
    );
  }

  Future<void> _toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications', value);
    setState(() => _notificationsEnabled = value);
  }

  Future<void> _clearCache() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('キャッシュをクリア'),
        content: const Text('アプリのキャッシュをクリアしますか?\n訪問履歴は保持されます。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('キャッシュをクリアしました')),
              );
            },
            child: const Text('クリア'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('全データ削除'),
        content: const Text(
            'お気に入り、訪問履歴、設定をすべて削除します。\nこの操作は取り消せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('すべてのデータを削除しました')),
              );
              await _loadSettings();
            },
            child: const Text('削除'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('設定'),
      ),
      body: ListView(
        children: [
          _buildSectionTitle('一般'),
          _buildLanguageTile(),
          _buildSwitchTile(
            title: '通知',
            subtitle: 'おすすめスポットや新着情報の通知',
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
            icon: Icons.notifications,
          ),
          const Divider(),
          _buildSectionTitle('マップ'),
          _buildMapStyleTile(),
          const Divider(),
          _buildSectionTitle('データ管理'),
          _buildListTile(
            title: 'キャッシュをクリア',
            subtitle: '一時データを削除',
            icon: Icons.cleaning_services,
            onTap: _clearCache,
          ),
          _buildListTile(
            title: 'すべてのデータを削除',
            subtitle: 'お気に入りと履歴を削除',
            icon: Icons.delete_forever,
            iconColor: Colors.red,
            onTap: _clearAllData,
          ),
          const Divider(),
          _buildSectionTitle('アプリ情報'),
          _buildListTile(
            title: 'バージョン',
            subtitle: '1.0.0',
            icon: Icons.info,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.teal.shade700,
        ),
      ),
    );
  }

  Widget _buildListTile({
    required String title,
    String? subtitle,
    required IconData icon,
    Color? iconColor,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? Colors.teal),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: Colors.teal),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildLanguageTile() {
    return ListTile(
      leading: const Icon(Icons.language, color: Colors.teal),
      title: const Text('言語'),
      subtitle: Text(_getLanguageName(_language)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('言語を選択'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<String>(
                  title: const Text('日本語'),
                  value: 'ja',
                  groupValue: _language,
                  onChanged: (value) {
                    if (value != null) {
                      _saveLanguage(value);
                      Navigator.pop(context);
                    }
                  },
                ),
                RadioListTile<String>(
                  title: const Text('English'),
                  value: 'en',
                  groupValue: _language,
                  onChanged: (value) {
                    if (value != null) {
                      _saveLanguage(value);
                      Navigator.pop(context);
                    }
                  },
                ),
                RadioListTile<String>(
                  title: const Text('中文'),
                  value: 'zh',
                  groupValue: _language,
                  onChanged: (value) {
                    if (value != null) {
                      _saveLanguage(value);
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMapStyleTile() {
    return ListTile(
      leading: const Icon(Icons.map, color: Colors.teal),
      title: const Text('マップスタイル'),
      subtitle: Text(_getMapStyleName(_mapStyle)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('マップスタイルを選択'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<String>(
                  title: const Text('標準'),
                  value: 'standard',
                  groupValue: _mapStyle,
                  onChanged: (value) async {
                    if (value != null) {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('map_style', value);
                      setState(() => _mapStyle = value);
                      Navigator.pop(context);
                    }
                  },
                ),
                RadioListTile<String>(
                  title: const Text('衛星写真'),
                  value: 'satellite',
                  groupValue: _mapStyle,
                  onChanged: (value) async {
                    if (value != null) {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('map_style', value);
                      setState(() => _mapStyle = value);
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getLanguageName(String code) {
    switch (code) {
      case 'ja':
        return '日本語';
      case 'en':
        return 'English';
      case 'zh':
        return '中文';
      default:
        return '日本語';
    }
  }

  String _getMapStyleName(String style) {
    switch (style) {
      case 'standard':
        return '標準';
      case 'satellite':
        return '衛星写真';
      default:
        return '標準';
    }
  }
}