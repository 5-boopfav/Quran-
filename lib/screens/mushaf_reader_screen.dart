import 'dart:async';

import 'package:flutter/material.dart';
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
      'assets/mushaf/images/1252512524.png';

  final PageFlipController _controller = PageFlipController();

  int _page = 1;

  final Map<int, Future<void>> _imagePreloads = {};

  @override
  void initState() {
    super.initState();

    _page = widget.initialPage.clamp(1, _totalPages);

    _preloadAround(_page - 1);
  }

  String _imagePath(int pageNumber) {
    return 'assets/mushaf/images/$pageNumber.png';
  }

  Future<void> _preloadImage(int pageNumber) {
    final safePage = pageNumber.clamp(1, _totalPages);

    return _imagePreloads.putIfAbsent(
      safePage,
      () async {
        await precacheImage(
          AssetImage(_imagePath(safePage)),
          context,
        );
      },
    );
  }

  void _preloadAround(int index) {
    for (int offset = -4; offset <= 5; offset++) {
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
    _preloadAround(_controller.currentPageIndex);
  }

  Future<void> _savePage(int page) async {
    _page = page.clamp(1, _totalPages);

    if (mounted) {
      setState(() {});
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_lastPageKey, _page);

    _preloadAround(_page - 1);
  }

  Widget _buildMushafImage(
    int pageNumber,
    Size size,
    bool isWide,
  ) {
    final horizontalPadding = size.width * 0.07;

    final verticalPadding = isWide
        ? size.height * 0.09
        : 0.0;

    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: const Color(0xFFFFFDF6),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                verticalPadding,
                horizontalPadding,
                verticalPadding,
              ),
              child: SizedBox.expand(
                child: Image.asset(
                  _imagePath(pageNumber),
                  fit: BoxFit.fill,
                  alignment: Alignment.center,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) {
                    debugPrint(
                      'تعذر تحميل صورة الصفحة $pageNumber: $error',
                    );

                    return Center(
                      child: Text(
                        'تعذر تحميل صورة الصفحة $pageNumber',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF72552C),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // إطار المصحف مع ترك مساحة أعلى شريط الإشعارات.
          Positioned(
            top: MediaQuery.of(context).padding.top,
            left: 0,
            right: 0,
            bottom: 0,
            child: Image.asset(
              _framePath,
              fit: BoxFit.fill,
              alignment: Alignment.center,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) {
                debugPrint(
                  'تعذر تحميل إطار المصحف: $error',
                );

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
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
                pageCount: _totalPages,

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

                  return _buildMushafImage(
                    pageNumber,
                    constraints.biggest,
                    isWide,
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
            '$_page / $_totalPages',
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
