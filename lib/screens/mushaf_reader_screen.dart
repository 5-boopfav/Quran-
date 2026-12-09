Import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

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
  State<MushafReaderScreen> createState() =>
      _MushafReaderScreenState();
}

class _MushafReaderScreenState
    extends State<MushafReaderScreen> {
  static const _lastPageKey = 'mushaf_last_page';

  final PageFlipController _controller = PageFlipController();

  final Map<int, Future<Map<String, dynamic>>> _pageFutures = {};

  int _page = 1;

  @override
  void initState() {
    super.initState();

    _page = widget.initialPage.clamp(1, 604);

    _preloadAround(_page - 1);
  }

  Future<Map<String, dynamic>> _loadPage(int page) async {
    final raw = await rootBundle.loadString(
      'assets/mushaf/pages/page-${page.toString().padLeft(3, '0')}.json',
    );

    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _getPage(int page) {
    final safePage = page.clamp(1, 604);

    return _pageFutures.putIfAbsent(
      safePage,
      () => _loadPage(safePage),
    );
  }

  // الصفحات التي تتوفر لها صور PNG.
  bool _hasMushafImage(int pageNumber) {
    return pageNumber >= 110 && pageNumber <= 118;
  }

  void _preloadAround(int index) {
    for (int offset = -4; offset <= 5; offset++) {
      final page = index + offset + 1;

      if (page < 1 || page > 604) {
        continue;
      }

      // لا نحمّل JSON للصفحات التي تعتمد على الصور.
      if (_hasMushafImage(page)) {
        continue;
      }

      final future = _getPage(page);

      unawaited(
        future.then<void>(
          (_) {},
          onError: (Object error) {},
        ),
      );
    }
  }

  void _handlePageTurn(FlipDirection direction) {
    final currentIndex = _controller.currentPageIndex;

    _preloadAround(currentIndex);
  }

  Future<void> _savePage(int page) async {
    _page = page.clamp(1, 604);

    if (mounted) {
      setState(() {});
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_lastPageKey, _page);

    _preloadAround(_page - 1);
  }

  // عرض صورة المصحف مباشرة.
  Widget _buildMushafImage(
    int pageNumber,
    Size size,
  ) {
    return SizedBox.expand(
      child: ColoredBox(
        color: const Color(0xFFFFFDF6),
        child: Image.asset(
          'assets/mushaf/images/$pageNumber.png',
          fit: BoxFit.contain,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Text(
                'تعذر عرض صورة الصفحة',
                style: TextStyle(
                  color: Color(0xFF72552C),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF6),

      body: LayoutBuilder(
        builder: (context, outer) {
          final width = outer.maxWidth;
          final height = outer.maxHeight;

          final isWide = width > height;

          final pageAspect = width / height;

          return Stack(
            fit: StackFit.expand,
            children: [
              TurnablePage(
                controller: _controller,
                pageCount: 604,

                pageViewMode: isWide
                    ? PageViewMode.double
                    : PageViewMode.single,

                aspectRatio: pageAspect,

                textDirection: TextDirection.rtl,

                pageCacheExtent: 5,

                settings: FlipSettings(
                  startPageIndex: widget.initialPage - 1,
                  flippingTime: 360,
                  drawShadow: true,
                  showCenterShadow: true,
                  enableEasing: true,
                  enableInertia: true,
                  cornerTriggerAreaSize: 0.25,
                  pageBackgroundColor:
                      const Color(0xFFFFFDF6),
                ),

                onPageTurn: _handlePageTurn,

                semanticsValueBuilder: (index, count) {
                  return 'صفحة ${index + 1} من $count';
                },

                onPageChanged: (leftIndex, rightIndex) {
                  _savePage(
                    _controller.currentPageIndex + 1,
                  );
                },

                builder: (context, pageIndex, constraints) {
                  final pageNumber = pageIndex + 1;

                  // الصفحات 110 إلى 118 تعتمد على الصور فقط.
                  if (_hasMushafImage(pageNumber)) {
                    return _buildMushafImage(
                      pageNumber,
                      constraints.biggest,
                    );
                  }

                  // بقية الصفحات تستمر باستخدام JSON.
                  return FutureBuilder<Map<String, dynamic>>(
                    future: _getPage(pageNumber),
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

                      if (snapshot.hasError ||
                          !snapshot.hasData) {
                        return const ColoredBox(
                          color: Color(0xFFFFFDF6),
                          child: Center(
                            child: Text('تعذر تحميل الصفحة'),
                          ),
                        );
                      }

                      return MushafPage(
                        data: snapshot.data!,
                        pageNumber: pageNumber,
                        size: constraints.biggest,
                      );
                    },
                  );
                },
              ),

              // الشريط العلوي.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: _buildTopBar(),
                ),
              ),

              // الشريط السفلي.
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  top: false,
                  child: _buildBottomBar(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE9E4D8)
            .withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'رجوع',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back),
          ),

          Expanded(
            child: Text(
              'المصحف · صفحة $_page من 604',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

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
    );
  }

  Widget _buildBottomBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 5),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE9E4D8)
            .withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
      ),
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
        (data['verses'] as List<dynamic>)
            .cast<Map<String, dynamic>>();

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
        (data['lines'] as List<dynamic>)
            .cast<Map<String, dynamic>>();

    final lineCount = math.max(lines.length, 1);

    final horizontalPadding = (size.width * 0.045)
        .clamp(5.0, 24.0)
        .toDouble();

    final verticalPadding = (size.height * 0.018)
        .clamp(5.0, 16.0)
        .toDouble();

    final availableTextHeight = math.max(
      1.0,
      size.height - verticalPadding * 2 - 45,
    );

    final fontByWidth = size.width / 17.5;

    final fontByHeight =
        availableTextHeight / (lineCount * 1.65);

    final fontSize = math.min(
      fontByWidth,
      fontByHeight,
    ).clamp(10.0, 32.0).toDouble();

    return ColoredBox(
      color: const Color(0xFFFFFDF6),

      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          verticalPadding,
          horizontalPadding,
          verticalPadding,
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

            const SizedBox(height: 5),

            Expanded(
              child: Column(
                children: lines.map((line) {
                  final isHeader =
                      line['type'] == 'surah-header';

                  if (isHeader) {
                    return Expanded(
                      flex: 2,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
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
                        ),
                      ),
                    );
                  }

                  final tokens =
                      line['tokens'] as List<dynamic>;

                  final text = tokens.map((token) {
                    final key =
                        '${token['s']}:${token['a']}:${token['w']}';

                    return words[key] ?? '';
                  }).where((word) => word.isNotEmpty).join('  ');

                  return Expanded(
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

            const SizedBox(height: 5),

            Row(
              children: [
                const Expanded(
                  child: Divider(
                    color: Color(0xFFB89B62),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                  ),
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
