import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/mushaf_reader_screen.dart';

class MushafTab extends StatefulWidget {
  const MushafTab({super.key});

  @override
  State<MushafTab> createState() => _MushafTabState();
}

class _MushafTabState extends State<MushafTab> {
  static const _lastPageKey = 'mushaf_last_page';
  List<Map<String, dynamic>> surahs = [];
  int lastPage = 1;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = await rootBundle.loadString('assets/mushaf/meta.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    if (!mounted) return;
    setState(() {
      surahs = decoded.cast<Map<String, dynamic>>();
      lastPage = prefs.getInt(_lastPageKey) ?? 1;
      loading = false;
    });
  }

  Future<void> _openReader({int? page}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafReaderScreen(initialPage: page ?? lastPage),
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => lastPage = prefs.getInt(_lastPageKey) ?? lastPage);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('المصحف الشريف',
                                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
                            SizedBox(height: 4),
                            Text('مصحف المدينة المنورة · 604 صفحات',
                                style: TextStyle(color: Colors.black54)),
                          ],
                        ),
                      ),
                      Icon(Icons.menu_book, size: 38, color: Theme.of(context).colorScheme.primary),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Card(
                    elevation: 0,
                    color: const Color(0xFFE8F0E9),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF176B5B),
                        child: Icon(Icons.bookmark, color: Colors.white),
                      ),
                      title: const Text('متابعة القراءة', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('آخر موضع وصلت إليه: صفحة $lastPage'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                      onTap: () => _openReader(),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('السور', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    itemCount: surahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final surah = surahs[index];
                      final number = surah['id'] as int;
                      final startPage = surah['start_page'] as int;
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: const Color(0xFFE8F0E9),
                          child: Text('$number', style: const TextStyle(fontSize: 12)),
                        ),
                        title: Text(surah['name'] as String,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                        subtitle: Text('${surah['total_verses']} آية'),
                        trailing: Text('ص $startPage', style: const TextStyle(color: Colors.black54)),
                        onTap: () => _openReader(page: startPage),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
