import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:turnable_page/turnable_page.dart';

class MushafReaderScreen extends StatefulWidget {
  final int initialPage;

  const MushafReaderScreen({
    super.key,
    required this.initialPage,
  });

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  static const _lastPageKey = 'mushaf_last_page';

  final PageFlipController _controller = PageFlipController();

  int _page = 1;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, 604);
  }

  Future<void> _savePage(int page) async {
    _page = page.clamp(1, 604);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastPageKey, _page);

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadPage(int page) async {
    final raw = await rootBundle.loadString(
      'assets/mushaf/pages/page-${page.toString().padLeft(3, '0')}.json',
    );

    return jsonDecode(raw) as Map<String, dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9E4D8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE9E4D8),
        title: Text(
          'المصحف · صفحة $_page من 604',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'الصفحة السابقة',
            onPressed: () => _controller.previousPage(),
            icon: const Icon(Icons.chevron_right),
          ),
          IconButton(
            tooltip: 'الصفحة التالية',
            onPressed: () => _controller.nextPage(),
            icon: const Icon(Icons.chevron_left),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, outer) {
            final isWide = outer.maxWidth > outer.maxHeight;

            final pageAspect = isWide
                ? (outer.maxWidth / 2) / outer.maxHeight
                : outer.maxWidth / outer.maxHeight;

            return Column(
              children: [
                Expanded(
                  child: TurnablePage(
                    controller: _controller,
                    pageCount: 604,
                    pageViewMode: isWide
                        ? PageViewMode.double
                        : PageViewMode.single,
                    aspectRatio: pageAspect,
                    textDirection: TextDirection.rtl,
                    pageCacheExtent: 2,

                    // أزلنا const لأن FlipSettings ليس منشئاً ثابتاً.
                    settings: FlipSettings(
                      startPageIndex: widget.initialPage - 1,
                      flippingTime: 360,
                      drawShadow: true,
                      showCenterShadow: true,
                      enableEasing: true,
                      enableInertia: true,
                      cornerTriggerAreaSize: 0.25,
                      pageBackgroundColor: const Color(0xFFFFFDF6),
                    ),

                    semanticsValueBuilder: (index, count) =>
                        'صفحة ${index + 1} من $count',

                    onPageChanged: (leftIndex, rightIndex) {
                      _savePage(_controller.currentPageIndex + 1);
                    },

                    builder: (context, pageIndex, constraints) {
                      return FutureBuilder<Map<String, dynamic>>(
                        future: _loadPage(pageIndex + 1),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState !=
                              ConnectionState.done) {
                            return const ColoredBox(
                              color: Color(0xFFFFFDF6),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }

                          if (snapshot.hasError || !snapshot.hasData) {
                            return const ColoredBox(
                              color: Color(0xFFFFFDF6),
                              child: Center(
                                child: Text('تعذر تحميل الصفحة'),
                              ),
                            );
                          }

                          return MushafPage(
                            data: snapshot.data!,
                            pageNumber: pageIndex + 1,
                            size: constraints.biggest,
                          );
                        },
                      );
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Row(
                    children: [
                      Text(
                        '$_page / 604',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _controller.jumpToFirstPage(),
                        icon: const Icon(Icons.first_page),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _controller.jumpToLastPage(),
                        icon: const Icon(Icons.last_page),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class MushafPage extends StatelessWidget {
  final Map<String, dynamic> data;
  final int pageNumber;
  final Size size;

  const MushafPage({
    super.key,
    required this.data,
    required this.pageNumber,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final verses =
        (data['verses'] as List<dynamic>).cast<Map<String, dynamic>>();

    final words = <String, String>{};

    for (final verse in verses) {
      final surah = verse['surah_number'];
      final ayah = verse['ayah_number'];

      for (final word in (verse['words'] as List<dynamic>)) {
        words['$surah:$ayah:${word['word_index']}'] =
            word['text'] as String;
      }
    }

    final lines =
        (data['lines'] as List<dynamic>).cast<Map<String, dynamic>>();

    final horizontalPadding =
        (size.width * 0.055).clamp(8.0, 28.0);

    final fontSize =
        (size.width / 17.5).clamp(12.0, 27.0);

    return ColoredBox(
      color: const Color(0xFFFFFDF6),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          12,
          horizontalPadding,
          8,
        ),
        child: Column(
          children: [
            Container(
              height: 2,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Color(0xFFB89B62),
                    width: 1.2,
                  ),
                  bottom: BorderSide(
                    color: Color(0xFFB89B62),
                    width: 0.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: lines.map((line) {
                  if (line['type'] == 'surah-header') {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        line['text'] as String,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: fontSize * 0.92,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF72552C),
                        ),
                      ),
                    );
                  }

                  final tokens = line['tokens'] as List<dynamic>;

                  final text = tokens.map((token) {
                    final key =
                        '${token['s']}:${token['a']}:${token['w']}';

                    return words[key] ?? '';
                  }).where((word) => word.isNotEmpty).join('  ');

                  return Flexible(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: fontSize,
                            height: 1.35,
                            color: const Color(0xFF202018),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 7),

            Row(
              children: [
                const Expanded(
                  child: Divider(
                    color: Color(0xFFB89B62),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '$pageNumber',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF72552C),
                    ),
                  ),
                ),
                const Expanded(
                  child: Divider(
                    color: Color(0xFFB89B62),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
