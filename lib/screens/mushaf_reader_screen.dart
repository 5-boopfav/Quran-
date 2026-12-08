import 'dart:async';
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
  State<MushafReaderScreen> createState() =>
      _MushafReaderScreenState();
}

class _MushafReaderScreenState
    extends State<MushafReaderScreen> {
  static const int _totalPages = 604;

  static const _lastPageKey = 'mushaf_last_page';

  static const _framePath =
      'assets/mushaf/images/bahmad_mushaf_frame.png';

  static const _pageImageFolder =
      'assets/mushaf/images/';

  final PageFlipController _controller =
      PageFlipController();

  int _page = 1;

  bool _metadataReady = false;

  String? _metadataError;

  final Map<int, String> _surahNames = {};

  final Map<int, Map<String, int>> _pageStarts = {};

  final Map<int, Future<void>> _imagePreloads = {};

  static const List<List<int>> _juzStarts = [
    [1, 1, 1],
    [2, 2, 142],
    [3, 2, 253],
    [4, 3, 93],
    [5, 4, 24],
    [6, 4, 148],
    [7, 5, 82],
    [8, 6, 111],
    [9, 7, 88],
    [10, 8, 41],
    [11, 9, 93],
    [12, 11, 6],
    [13, 12, 53],
    [14, 15, 1],
    [15, 17, 1],
    [16, 18, 75],
    [17, 21, 1],
    [18, 23, 1],
    [19, 25, 21],
    [20, 27, 56],
    [21, 29, 46],
    [22, 33, 31],
    [23, 36, 28],
    [24, 39, 32],
    [25, 41, 47],
    [26, 46, 1],
    [27, 51, 31],
    [28, 58, 1],
    [29, 67, 1],
    [30, 78, 1],
  ];

  @override
  void initState() {
    super.initState();

    _page = widget.initialPage.clamp(1, _totalPages);

    _loadMetadata();

    _preloadAround(_page - 1);
  }

  // تحميل بيانات السور وبدايات الصفحات
  Future<void> _loadMetadata() async {
    try {
      final metaRaw = await rootBundle.loadString(
        'assets/mushaf/meta.json',
      );

      final pageRaw = await rootBundle.loadString(
        'assets/mushaf/verse-to-page.json',
      );

      final meta = jsonDecode(metaRaw);

      final pageData = jsonDecode(pageRaw);

      final List<dynamic> surahs;

      if (meta is List) {
        surahs = meta;
      } else if (meta is Map && meta['surahs'] is List) {
        surahs = meta['surahs'] as List<dynamic>;
      } else {
        throw Exception(
          'تنسيق meta.json غير معروف',
        );
      }

      // قراءة أسماء السور باستخدام رقم السورة
      for (final item in surahs) {
        if (item is! Map) continue;

        final id = _toInt(item['id']);

        final name = item['name']?.toString();

        if (id != null && name != null) {
          _surahNames[id] = name;
        }
      }

      final List<dynamic> entries;

      if (pageData is List) {
        entries = pageData;
      } else if (pageData is Map &&
          pageData['pages'] is List) {
        entries = pageData['pages'] as List<dynamic>;
      } else {
        throw Exception(
          'تنسيق verse-to-page.json غير معروف',
        );
      }

      // التحقق من عدد عناصر الصفحات
      if (entries.length != _totalPages) {
        throw Exception(
          'عدد عناصر verse-to-page.json هو '
          '${entries.length} بدلاً من $_totalPages',
        );
      }

      _pageStarts.clear();

      // العنصر الأول يمثل الصفحة الأولى
      // العنصر الثاني يمثل الصفحة الثانية
      // وهكذا حتى الصفحة 604
      for (int index = 0; index < entries.length; index++) {
        final item = entries[index];

        if (item is! Map) {
          throw Exception(
            'بيانات الصفحة ${index + 1} غير صحيحة',
          );
        }

        final surah = _toInt(item['surah']);

        final ayah = _toInt(item['ayah']);

        if (surah == null || ayah == null) {
          throw Exception(
            'بيانات السورة أو الآية غير صحيحة '
            'في الصفحة ${index + 1}',
          );
        }

        if (!_surahNames.containsKey(surah)) {
          throw Exception(
            'رقم السورة $surah غير موجود في meta.json',
          );
        }

        _pageStarts[index + 1] = {
          'surah': surah,
          'ayah': ayah,
        };
      }

      if (_pageStarts.length != _totalPages) {
        throw Exception(
          'لم يتم تحميل جميع بدايات الصفحات',
        );
      }

      if (!mounted) return;

      setState(() {
        _metadataReady = true;
        _metadataError = null;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'خطأ تحميل بيانات المصحف: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      if (!mounted) return;

      setState(() {
        _metadataReady = false;
        _metadataError = error.toString();
      });
    }
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;

    if (value is num) return value.toInt();

    return int.tryParse(
      value?.toString() ?? '',
    );
  }

  // تحديد رقم الجزء من بداية الصفحة
  int _getJuzNumber(int pageNumber) {
    final start = _pageStarts[pageNumber];

    if (start == null) return 1;

    final surah = start['surah']!;

    final ayah = start['ayah']!;

    int result = 1;

    for (final item in _juzStarts) {
      final juz = item[0];

      final startSurah = item[1];

      final startAyah = item[2];

      final isAfterOrEqual =
          surah > startSurah ||
          (surah == startSurah &&
              ayah >= startAyah);

      if (isAfterOrEqual) {
        result = juz;
      } else {
        break;
      }
    }

    return result;
  }

  // استخراج اسم السورة باستخدام رقمها
  String _getSurahName(int pageNumber) {
    final start = _pageStarts[pageNumber];

    if (start == null) return '';

    final surahNumber = start['surah'];

    return _surahNames[surahNumber] ?? '';
  }

  // مسار صورة الصفحة
  String _getPageImagePath(int pageNumber) {
    return '$_pageImageFolder$pageNumber.png';
  }

  // تحميل صورة الصفحة مسبقاً
  Future<void> _preloadImage(int pageNumber) {
    final safePage = pageNumber.clamp(
      1,
      _totalPages,
    );

    return _imagePreloads.putIfAbsent(
      safePage,
      () async {
        await precacheImage(
          AssetImage(
            _getPageImagePath(safePage),
          ),
          context,
        );
      },
    );
  }

  // تحميل الصفحات المجاورة
  void _preloadAround(int index) {
    for (int offset = -3; offset <= 4; offset++) {
      final page = index + offset + 1;

      if (page < 1 || page > _totalPages) {
        continue;
      }

      unawaited(
        _preloadImage(page).catchError((_) {}),
      );
    }
  }

  void _handlePageTurn(FlipDirection direction) {
    _preloadAround(
      _controller.currentPageIndex,
    );
  }

  // حفظ آخر صفحة
  Future<void> _savePage(int page) async {
    _page = page.clamp(1, _totalPages);

    if (mounted) {
      setState(() {});
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(
      _lastPageKey,
      _page,
    );

    _preloadAround(_page - 1);
  }

  // رسالة خطأ تحميل الصورة
  Widget _buildImageError(String message) {
    return ColoredBox(
      color: const Color(0xFFFFFDF6),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF72552C),
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  // بناء صفحة المصحف
  Widget _buildMushafImage(
    int pageNumber,
    Size size,
  ) {
    final surahName = _getSurahName(pageNumber);

    final juzNumber = _getJuzNumber(pageNumber);

    return SizedBox.expand(
      child: ColoredBox(
        color: const Color(0xFFFFFDF6),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // صورة صفحة المصحف
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  size.width * 0.071,
                  size.height * 0.060,
                  size.width * 0.069,
                  size.height * 0.045,
                ),
                child: Image.asset(
                  _getPageImagePath(pageNumber),
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    debugPrint(
                      'خطأ صورة الصفحة $pageNumber: $error',
                    );

                    return _buildImageError(
                      'تعذر تحميل صورة الصفحة $pageNumber',
                    );
                  },
                ),
              ),
            ),

            // إطار المصحف فوق صورة الصفحة
            Positioned.fill(
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.screen,
                ),
                child: Image.asset(
                  _framePath,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    debugPrint(
                      'خطأ تحميل إطار المصحف: $error',
                    );

                    return _buildImageError(
                      'تعذر تحميل إطار المصحف',
                    );
                  },
                ),
              ),
            ),

            // اسم السورة
            Positioned(
              left: size.width * 0.105,
              top: size.height * 0.012,
              width: size.width * 0.185,
              height: size.height * 0.035,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    surahName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF315C68),
                    ),
                  ),
                ),
              ),
            ),

            // رقم الجزء
            Positioned(
              right: size.width * 0.105,
              top: size.height * 0.012,
              width: size.width * 0.185,
              height: size.height * 0.035,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'الجزء $juzNumber',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF315C68),
                    ),
                  ),
                ),
              ),
            ),

            // رقم الصفحة
            Positioned(
              left: size.width * 0.43,
              bottom: size.height * 0.006,
              width: size.width * 0.14,
              height: size.height * 0.030,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$pageNumber',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF315C68),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // شاشة خطأ بيانات المصحف
  Widget _buildMetadataError() {
    return ColoredBox(
      color: const Color(0xFFFFFDF6),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 42,
                color: Colors.brown,
              ),

              const SizedBox(height: 12),

              const Text(
                'تعذر تحميل بيانات المصحف',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF72552C),
                ),
              ),

              const SizedBox(height: 10),

              Text(
                _metadataError ?? 'خطأ غير معروف',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.brown,
                ),
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _metadataError = null;
                  });

                  _loadMetadata();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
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
              // محرك تقليب الصفحات
              if (_metadataError != null)
                _buildMetadataError()
              else
                TurnablePage(
                  controller: _controller,

                  pageCount: _totalPages,

                  pageViewMode: isWide
                      ? PageViewMode.double
                      : PageViewMode.single,

                  aspectRatio: pageAspect,

                  textDirection: TextDirection.rtl,

                  pageCacheExtent: 5,

                  settings: FlipSettings(
                    startPageIndex:
                        widget.initialPage - 1,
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

                  semanticsValueBuilder: (
                    index,
                    count,
                  ) {
                    return 'صفحة ${index + 1} من $count';
                  },

                  onPageChanged: (
                    leftIndex,
                    rightIndex,
                  ) {
                    _savePage(
                      _controller.currentPageIndex + 1,
                    );
                  },

                  builder: (
                    context,
                    pageIndex,
                    constraints,
                  ) {
                    final pageNumber = pageIndex + 1;

                    if (!_metadataReady) {
                      return const ColoredBox(
                        color: Color(0xFFFFFDF6),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    return _buildMushafImage(
                      pageNumber,
                      constraints.biggest,
                    );
                  },
                ),

              // الشريط العلوي
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: _buildTopBar(),
                ),
              ),

              // الشريط السفلي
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

  // الشريط العلوي
  Widget _buildTopBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        8,
        4,
        8,
        0,
      ),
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
            onPressed: () {
              Navigator.maybePop(context);
            },
            icon: const Icon(Icons.arrow_back),
          ),

          Expanded(
            child: Text(
              'المصحف · صفحة $_page من $_totalPages',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          IconButton(
            tooltip: 'الصفحة السابقة',
            onPressed: () {
              _controller.previousPage();
            },
            icon: const Icon(Icons.chevron_right),
          ),

          IconButton(
            tooltip: 'الصفحة التالية',
            onPressed: () {
              _controller.nextPage();
            },
            icon: const Icon(Icons.chevron_left),
          ),
        ],
      ),
    );
  }

  // الشريط السفلي
  Widget _buildBottomBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        12,
        0,
        12,
        5,
      ),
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
            '$_page / $_totalPages',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const Spacer(),

          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () {
              _controller.jumpToFirstPage();
            },
            icon: const Icon(Icons.first_page),
          ),

          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () {
              _controller.jumpToLastPage();
            },
            icon: const Icon(Icons.last_page),
          ),
        ],
      ),
    );
  }
}
