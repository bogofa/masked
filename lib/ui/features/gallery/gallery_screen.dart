import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../data/models/category_item.dart';
import '../../../data/models/coloring_image.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../../data/services/ads_service.dart';
import '../../../data/services/category_unlock_service.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../classic_editor/classic_editor_screen.dart';
import '../number_editor/number_editor_screen.dart';
import 'add_category_dialog.dart';
import 'category_unlock_sheet.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({
    super.key,
    required this.repository,
    required this.initialMode,
    this.unlockService,
  });

  final ColoringRepository repository;
  final ColoringMode initialMode;
  final CategoryUnlockService? unlockService;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final PageController _sliderController = PageController();
  Timer? _sliderTimer;
  int _sliderPage = 0;

  static const _featuredAssets = [
    'assets/images/slider.png',
    'assets/images/slider2.png',
    'assets/images/slider3.png',
  ];

  bool _loading = true;
  late String _currentCategoryKey;
  String _currentSubcategory = 'ALL';

  Map<String, List<ColoringImage>> _catalog = {};
  List<ColoringImage> _masterList = [];
  List<ColoringImage> _filteredList = [];
  List<CategoryChipItem> _chips = [];

  late final CategoryUnlockService _unlockService;
  Map<String, int> _unlockProgress = {};
  String _freeSub = '';

  // Cache local progress paths for card previews
  final Map<String, String?> _progressPathCache = {};
  int _progressRefreshToken = 0;

  @override
  void initState() {
    super.initState();
    _unlockService = widget.unlockService ?? CategoryUnlockService();
    _currentCategoryKey = widget.initialMode.keyName;
    _startAutoSlider();
    _loadCatalog();
  }

  void _startAutoSlider() {
    _sliderTimer?.cancel();
    _sliderTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!_sliderController.hasClients) return;
      _sliderPage = (_sliderPage + 1) % _featuredAssets.length;
      _sliderController.animateToPage(
        _sliderPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _sliderController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    setState(() => _loading = true);
    try {
      final catalog = await widget.repository.getCatalog();
      if (!mounted) return;
      _catalog = catalog;
      await _refreshUnlockProgressFor(_currentCategoryKey);
      if (!mounted) return;
      _selectCategory(_currentCategoryKey);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshUnlockProgressFor(String categoryKey) async {
    final modeList = _catalog[categoryKey] ?? const <ColoringImage>[];
    final freeSub = CategoryUnlockService.freeSubcategoryFor(modeList);
    final keys = <String>{};
    for (final img in modeList) {
      if (CategoryUnlockService.isLockable(img, freeSub)) {
        keys.add(CategoryUnlockService.keyFor(categoryKey, img.subcategory));
      }
    }
    final loaded = keys.isEmpty
        ? <String, int>{}
        : await _unlockService.progressFor(keys);
    _freeSub = freeSub;
    _unlockProgress = loaded;
  }

  int _progressForSub(String subcategory) {
    final key = CategoryUnlockService.keyFor(_currentCategoryKey, subcategory);
    return _unlockProgress[key] ?? 0;
  }

  bool _isImageLocked(ColoringImage image) {
    if (!CategoryUnlockService.isLockable(image, _freeSub)) {
      return false;
    }
    return _progressForSub(image.subcategory) <
        CategoryUnlockService.requiredViews;
  }

  bool get _isNumberMode =>
      _currentCategoryKey.toLowerCase().contains('number');

  String get _headerTitle {
    switch (_currentCategoryKey.toLowerCase()) {
      case 'easy':
        return 'Classic Easy';
      case 'hard':
        return 'Classic Hard';
      case 'number':
        return 'Color By Number';
      default:
        return _formatTitle(_currentCategoryKey);
    }
  }

  String _formatTitle(String raw) {
    return raw
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  String _emojiForSubcategory(String sub) {
    final lower = sub.toLowerCase();
    if (lower.contains('hero') || lower.contains('midnight')) return '🦸';
    if (lower.contains('emblem') || lower.contains('badge')) return '🛡️';
    if (lower.contains('night') || lower.contains('moon')) return '🌙';
    if (lower.contains('space') || lower.contains('rocket')) return '🚀';
    if (lower.contains('robot') || lower.contains('tech')) return '🤖';
    if (lower.contains('magic') || lower.contains('castle')) return '✨';
    if (lower.contains('dino')) return '🦖';
    if (lower.contains('animal') || lower.contains('cat')) return '🐾';
    if (lower.contains('vehicle') || lower.contains('car')) return '🚗';
    if (lower.contains('number')) return '🎯';
    return '🎨';
  }

  void _selectCategory(String categoryKey, {String? preferredSubcategory}) {
    _currentCategoryKey = categoryKey;
    _masterList = List<ColoringImage>.from(_catalog[categoryKey] ?? []);
    _freeSub = CategoryUnlockService.freeSubcategoryFor(_masterList);

    final distinctSubs = <String>[];
    final seen = <String>{};
    for (final img in _masterList) {
      final sub = img.subcategory.trim();
      if (sub.isNotEmpty && seen.add(sub.toLowerCase())) {
        distinctSubs.add(sub);
      }
    }

    if (preferredSubcategory != null) {
      _currentSubcategory = preferredSubcategory;
    } else if (_currentSubcategory != 'ALL' &&
        !distinctSubs.any(
          (s) => s.toLowerCase() == _currentSubcategory.toLowerCase(),
        )) {
      _currentSubcategory = 'ALL';
    }

    final chips = <CategoryChipItem>[];
    if (distinctSubs.isNotEmpty) {
      chips.add(
        CategoryChipItem(
          id: 'ALL',
          displayName: 'All',
          iconEmoji: '🌟',
          count: _masterList.length,
          isSelected: _currentSubcategory == 'ALL',
        ),
      );
      for (final sub in distinctSubs) {
        final subImages = _masterList
            .where((img) => img.subcategory.toLowerCase() == sub.toLowerCase())
            .toList();
        final lockable = subImages.any(
          (img) => CategoryUnlockService.isLockable(img, _freeSub),
        );
        final progress = _progressForSub(sub);
        final locked =
            lockable && progress < CategoryUnlockService.requiredViews;
        chips.add(
          CategoryChipItem(
            id: sub,
            displayName: _formatTitle(sub),
            iconEmoji: _emojiForSubcategory(sub),
            count: subImages.length,
            isSelected:
                sub.toLowerCase() == _currentSubcategory.toLowerCase(),
            isLocked: locked,
            unlockProgress: progress,
          ),
        );
      }
    } else {
      for (final entry in _catalog.entries) {
        chips.add(
          CategoryChipItem(
            id: entry.key,
            displayName: _formatTitle(entry.key),
            iconEmoji: _emojiForSubcategory(entry.key),
            count: entry.value.length,
            isSelected:
                entry.key.toLowerCase() == _currentCategoryKey.toLowerCase(),
          ),
        );
      }
    }
    chips.add(
      const CategoryChipItem(
        id: '__ADD__',
        displayName: '+ Subcategory',
        iconEmoji: '➕',
        isAddButton: true,
      ),
    );

    _chips = chips;
    _applyFilter();
  }

  void _applyFilter() {
    if (_currentSubcategory == 'ALL' || _masterList.every((e) => e.subcategory.isEmpty)) {
      _filteredList = List<ColoringImage>.from(_masterList);
    } else {
      _filteredList = _masterList
          .where(
            (e) =>
                e.subcategory.toLowerCase() ==
                _currentSubcategory.toLowerCase(),
          )
          .toList();
    }
    setState(() {});
  }

  Future<void> _onChipTapped(CategoryChipItem item) async {
    if (item.isAddButton) {
      await _showAddCategoryDialog();
      return;
    }

    final hasSubcategories = _masterList.any((e) => e.subcategory.isNotEmpty);
    if (hasSubcategories) {
      _currentSubcategory = item.id;
      _chips = _chips
          .map(
            (c) => c.copyWith(
              isSelected: !c.isAddButton &&
                  c.id.toLowerCase() == item.id.toLowerCase(),
            ),
          )
          .toList();
      _applyFilter();
      if (item.isLocked) {
        await _openUnlockSheet(item.id, item.displayName);
      }
    } else {
      await _refreshUnlockProgressFor(item.id);
      if (!mounted) return;
      _selectCategory(item.id);
    }
  }

  Future<void> _openUnlockSheet(String subcategory, String displayTitle) async {
    await CategoryUnlockSheet.show(
      context,
      unlockService: _unlockService,
      categoryKey: _currentCategoryKey,
      subcategory: subcategory,
      displayTitle: displayTitle,
      initialProgress: _progressForSub(subcategory),
    );
    await _refreshUnlockProgressFor(_currentCategoryKey);
    if (!mounted) return;
    _selectCategory(
      _currentCategoryKey,
      preferredSubcategory: _currentSubcategory,
    );
  }

  Future<void> _showAddCategoryDialog() async {
    final result = await showDialog<AddCategoryResult>(
      context: context,
      builder: (_) => AddCategoryDialog(
        repository: widget.repository,
        initialCategoryKey: _currentCategoryKey,
        initialSubcategory: _currentSubcategory,
      ),
    );
    if (result != null && mounted) {
      _catalog = await widget.repository.getCatalog();
      await _refreshUnlockProgressFor(result.categoryKey);
      if (!mounted) return;
      _selectCategory(
        result.categoryKey,
        preferredSubcategory: result.subcategory,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "🎉 Added ${result.addedCount} image(s) to '${result.categoryKey}' (${result.subcategory})!",
            ),
          ),
        );
      }
    }
  }

  Future<void> _openEditor(ColoringImage image) async {
    if (_isImageLocked(image)) {
      await _openUnlockSheet(
        image.subcategory,
        _formatTitle(image.subcategory),
      );
      return;
    }

    final route = MaterialPageRoute(
      builder: (_) => _isNumberMode
          ? NumberEditorScreen(
              repository: widget.repository,
              image: image,
            )
          : ClassicEditorScreen(
              repository: widget.repository,
              image: image,
            ),
    );
    await Navigator.of(context).push(route);
    await AdsService.instance.maybeShowInterstitial();
    // Refresh local progress thumbnails when coming back from editor.
    _progressPathCache.remove(image.id);
    if (mounted) {
      setState(() => _progressRefreshToken++);
    }
  }

  Future<String?> _resolveProgressPath(String imageId) async {
    if (_progressPathCache.containsKey(imageId)) {
      return _progressPathCache[imageId];
    }
    final path = await widget.repository.getProgressFilePath(imageId);
    _progressPathCache[imageId] = path;
    return path;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StudioBackdrop(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Collapsing Header + Featured Carousel
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    children: [
                      // Header Row
                      Row(
                        children: [
                          GlassCircleButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () => Navigator.of(context).pop(),
                            tooltip: 'Back',
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  _headerTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x22FFFFFF),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0x50FFFFFF),
                                    ),
                                  ),
                                  child: Text(
                                    '✨ ${_filteredList.length} EXCLUSIVE ARTWORKS',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.lavenderText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GlassCircleButton(
                            icon: Icons.add_rounded,
                            onTap: _showAddCategoryDialog,
                            tooltip: 'Add Category',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Featured Carousel (160dp height matching activity_bg_image_list.xml)
                      SizedBox(
                        height: 158,
                        child: PageView.builder(
                          controller: _sliderController,
                          onPageChanged: (idx) => _sliderPage = idx,
                          itemCount: _featuredAssets.length,
                          itemBuilder: (_, idx) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: const Color(0x20FFFFFF),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: const Color(0x50FFFFFF),
                                    width: 1.5,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.asset(
                                    _featuredAssets[idx],
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Pinned Horizontal Category/Subcategory Chip Bar
              SliverPersistentHeader(
                pinned: true,
                delegate: _ChipBarHeaderDelegate(
                  child: Container(
                    color: const Color(0xCC140626),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: _chips.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) => _CategoryChipWidget(
                        item: _chips[idx],
                        onTap: () => _onChipTapped(_chips[idx]),
                      ),
                    ),
                  ),
                ),
              ),
              // Grid of Artworks
              if (_loading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.neonCyan),
                  ),
                )
              else if (_filteredList.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'No artworks in this category yet.',
                      style: TextStyle(color: AppTheme.subtleLavender),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.62,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final image = _filteredList[index];
                        return _GalleryImageCard(
                          key: ValueKey('${image.id}_$_progressRefreshToken'),
                          image: image,
                          isNew: index == 0 || index == 1,
                          grayscalePreview: _isNumberMode,
                          locked: _isImageLocked(image),
                          progressPathFuture: _resolveProgressPath(image.id),
                          onTap: () => _openEditor(image),
                        );
                      },
                      childCount: _filteredList.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  _ChipBarHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 58;

  @override
  double get maxExtent => 58;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) =>
      child;

  @override
  bool shouldRebuild(covariant _ChipBarHeaderDelegate oldDelegate) => true;
}

class _CategoryChipWidget extends StatelessWidget {
  const _CategoryChipWidget({
    required this.item,
    required this.onTap,
  });

  final CategoryChipItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    BoxDecoration decoration;
    if (item.isAddButton) {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
        ),
        border: Border.all(color: const Color(0x99FFFFFF), width: 1.5),
      );
    } else if (item.isSelected) {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6FB1FC),
            Color(0xFF4364F7),
            Color(0xFF0052D4),
          ],
        ),
        border: Border.all(color: const Color(0xB3FFFFFF), width: 1.5),
      );
    } else {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0x26FFFFFF),
        border: Border.all(color: const Color(0x40FFFFFF)),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: item.isSelected ? 1.03 : 1.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: decoration,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.iconEmoji, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(
                item.displayName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: item.isSelected || item.isAddButton
                      ? Colors.white
                      : const Color(0xFFD1D5DB),
                ),
              ),
              if (!item.isAddButton) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: item.isLocked
                        ? const Color(0xD9F59E0B)
                        : const Color(0x33000000),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.isLocked
                        ? '🔒 ${item.unlockProgress}/${CategoryUnlockService.requiredViews}'
                        : '${item.count}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: item.isLocked ? Colors.black87 : Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GalleryImageCard extends StatelessWidget {
  const _GalleryImageCard({
    super.key,
    required this.image,
    required this.isNew,
    required this.grayscalePreview,
    required this.locked,
    required this.progressPathFuture,
    required this.onTap,
  });

  final ColoringImage image;
  final bool isNew;
  final bool grayscalePreview;
  final bool locked;
  final Future<String?> progressPathFuture;
  final VoidCallback onTap;

  static const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x26FFFFFF),
              Color(0x18FFFFFF),
              Color(0x12EA81FC),
            ],
          ),
          border: Border.all(color: const Color(0x4DFFFFFF), width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: const Color(0xFFF8F3FF)),
              FutureBuilder<String?>(
                future: progressPathFuture,
                builder: (_, snapshot) {
                  final localPath = snapshot.data;
                  Widget imgWidget;
                  if (!kIsWeb && localPath != null && File(localPath).existsSync()) {
                    imgWidget = Image.file(
                      File(localPath),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    );
                  } else if (image.path.startsWith('assets/')) {
                    imgWidget = Image.asset(
                      image.path,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.black38,
                          size: 32,
                        ),
                      ),
                    );
                  } else {
                    imgWidget = Image.network(
                      image.path,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppTheme.neonBlue,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.black38,
                          size: 32,
                        ),
                      ),
                    );
                  }
                  if (grayscalePreview && localPath == null) {
                    return ColorFiltered(
                      colorFilter: _grayscaleFilter,
                      child: imgWidget,
                    );
                  }
                  return imgWidget;
                },
              ),
              if (isNew)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE91E63), Color(0xFF9C27B0)],
                      ),
                      border: Border.all(color: const Color(0x80FFFFFF)),
                    ),
                    child: const Text(
                      '✨ NEW',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              if (locked)
                Positioned.fill(
                  child: Container(
                    color: const Color(0x8C000000),
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC1B0A33),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFF59E0B),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('🔒', style: TextStyle(fontSize: 22)),
                          SizedBox(height: 2),
                          Text(
                            'Watch 3 videos',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
