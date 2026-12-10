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

  // تحويل الأرقام الإنجليزية إلى أرقام عربية.
  String _arabicNumber(int number) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';

    return number.toString().split('').map((digit) {
      return arabicDigits[int.parse(digit)];
    }).join();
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
    // إزاحة صورة الصفحة فقط، دون تحريك الإطار.
    final double pageOffset = isWide
        ? size.height * 0.035
        : size.height * 0.025;

    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: const Color(0xFFFFFDF6),
          ),

          // صورة صفحة المصحف.
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.07,
              ),
              child: ClipRect(
                child: Transform.translate(
                  offset: Offset(0, pageOffset),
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
            ),
          ),

          // الإطار ثابت ولا يتغير موضعه.
          Positioned(
            top: MediaQuery.of(context).padding.top,
            left: 0,
            right: 0,
            bottom: 0,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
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

                // رقم الصفحة داخل أيقونة الختمة.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: size.height * 0.012,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: size.width * 0.012,
                        vertical: size.height * 0.002,
                      ),
                      child: Text(
                        _arabicNumber(_page),
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isWide
                              ? size.width * 0.025
                              : size.width * 0.035,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF173D55),
                          shadows: const [
                            Shadow(
                              color: Colors.white,
                              blurRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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

          return TurnablePage(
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
          );
        },
      ),
    );
  }
}
