import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/coloring_image.dart';
import '../../../data/repositories/coloring_repository.dart';

class AddCategoryResult {
  const AddCategoryResult({
    required this.categoryKey,
    required this.subcategory,
    required this.addedCount,
  });

  final String categoryKey;
  final String subcategory;
  final int addedCount;
}

class AddCategoryDialog extends StatefulWidget {
  const AddCategoryDialog({
    super.key,
    required this.repository,
    required this.initialCategoryKey,
    required this.initialSubcategory,
  });

  final ColoringRepository repository;
  final String initialCategoryKey;
  final String initialSubcategory;

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _subCtrl;
  final TextEditingController _urlsCtrl = TextEditingController();
  final TextEditingController _prefixCtrl = TextEditingController();
  final TextEditingController _startCtrl = TextEditingController(text: '1');
  final TextEditingController _endCtrl = TextEditingController(text: '10');
  final TextEditingController _extCtrl = TextEditingController(text: 'jpg');

  bool _isNumberEditor = false;
  bool _isUrlListMethod = true;
  int _parsedCount = 0;

  @override
  void initState() {
    super.initState();
    _categoryCtrl = TextEditingController(text: widget.initialCategoryKey);
    _subCtrl = TextEditingController(
      text: widget.initialSubcategory == 'ALL' ? '' : widget.initialSubcategory,
    );
    _isNumberEditor = widget.initialCategoryKey.toLowerCase().contains('number');

    for (final c in [
      _categoryCtrl,
      _subCtrl,
      _urlsCtrl,
      _prefixCtrl,
      _startCtrl,
      _endCtrl,
      _extCtrl,
    ]) {
      c.addListener(_recomputePreview);
    }
  }

  @override
  void dispose() {
    _categoryCtrl.dispose();
    _subCtrl.dispose();
    _urlsCtrl.dispose();
    _prefixCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    _extCtrl.dispose();
    super.dispose();
  }

  void _recomputePreview() {
    final count = _parseImages().length;
    if (count != _parsedCount) {
      setState(() => _parsedCount = count);
    }
  }

  String _effectiveCategoryKey() {
    var key = _categoryCtrl.text.trim().toLowerCase().replaceAll(' ', '_');
    if (_isNumberEditor && key.isNotEmpty && !key.contains('number')) {
      key = '${key}_number';
    }
    return key;
  }

  List<ColoringImage> _parseImages() {
    var sub = _subCtrl.text.trim();
    if (sub.isEmpty) {
      final rawCat = _categoryCtrl.text.trim();
      if (rawCat.isNotEmpty) {
        sub = rawCat[0].toUpperCase() + rawCat.substring(1);
      }
    }

    final result = <ColoringImage>[];
    if (_isUrlListMethod) {
      final tokens = _urlsCtrl.text
          .split(RegExp(r'[\n,]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty);
      for (final url in tokens) {
        result.add(
          ColoringImage(
            name: 'Custom_coloring_book',
            path: url,
            subcategory: sub,
          ),
        );
      }
    } else {
      final prefix = _prefixCtrl.text.trim();
      final start = int.tryParse(_startCtrl.text.trim()) ?? 1;
      final end = int.tryParse(_endCtrl.text.trim()) ?? 0;
      final ext = _extCtrl.text.trim().replaceFirst(RegExp(r'^\.'), '');
      if (prefix.isNotEmpty && end >= start && (end - start) <= 500) {
        for (var i = start; i <= end; i++) {
          final url = prefix.contains('{}')
              ? prefix.replaceAll('{}', '$i')
              : '$prefix$i.${ext.isEmpty ? 'jpg' : ext}';
          result.add(
            ColoringImage(
              name: 'Custom_coloring_book',
              path: url,
              subcategory: sub,
            ),
          );
        }
      }
    }
    return result;
  }

  Future<void> _addToGallery() async {
    final catKey = _effectiveCategoryKey();
    if (catKey.isEmpty) {
      _toast('Please enter a category name');
      return;
    }
    final images = _parseImages();
    if (images.isEmpty) {
      _toast('Please enter at least one valid image URL');
      return;
    }
    await widget.repository.addCustomImages(catKey, images);
    if (!mounted) return;
    final targetSub =
        images.first.subcategory.isNotEmpty ? images.first.subcategory : 'ALL';
    Navigator.of(context).pop(
      AddCategoryResult(
        categoryKey: catKey,
        subcategory: targetSub,
        addedCount: images.length,
      ),
    );
  }

  Future<void> _copyJson() async {
    final catKey = _effectiveCategoryKey();
    final images = _parseImages();
    if (catKey.isNotEmpty && images.isNotEmpty) {
      await widget.repository.addCustomImages(catKey, images);
    }
    final jsonStr = await widget.repository.exportCatalogJson();
    await Clipboard.setData(ClipboardData(text: jsonStr));
    _toast('📋 Full updated JSON copied to clipboard!');
  }

  Future<void> _shareJson() async {
    final catKey = _effectiveCategoryKey();
    final images = _parseImages();
    if (catKey.isNotEmpty && images.isNotEmpty) {
      await widget.repository.addCustomImages(catKey, images);
    }
    final jsonStr = await widget.repository.exportCatalogJson();
    final filePath = await widget.repository.writeTempJsonFile(jsonStr);
    if (filePath != null) {
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Updated images.json with Subcategories',
      );
    } else {
      await Share.share(jsonStr, subject: 'Updated images.json');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        decoration: BoxDecoration(
          color: const Color(0xF0111827),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x4D60A5FA), width: 1.5),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '✨ Add New Category to JSON',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x24FFFFFF),
                        border: Border.all(
                          color: const Color(0x50FFFFFF),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Add images to your gallery and export the updated JSON for GitHub.',
                style: TextStyle(fontSize: 12, color: Color(0xFFD1D5DB)),
              ),
              const SizedBox(height: 14),
              _label('Category Key / Name'),
              _inputField(
                controller: _categoryCtrl,
                hint: 'e.g. easy, hard, number, aliens',
              ),
              const SizedBox(height: 10),
              _label('Subcategory (optional)'),
              _inputField(
                controller: _subCtrl,
                hint: 'e.g. Midnight Heroes, Space, Animals',
              ),
              const SizedBox(height: 12),
              _label('Editor Type'),
              Row(
                children: [
                  Expanded(
                    child: _radioPill(
                      label: '🎨 Classic Paint',
                      selected: !_isNumberEditor,
                      onTap: () => setState(() => _isNumberEditor = false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _radioPill(
                      label: '🎯 Color By Number',
                      selected: _isNumberEditor,
                      onTap: () => setState(() => _isNumberEditor = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _label('How to add image URLs?'),
              Row(
                children: [
                  Expanded(
                    child: _radioPill(
                      label: '📝 URL List',
                      selected: _isUrlListMethod,
                      onTap: () {
                        setState(() => _isUrlListMethod = true);
                        _recomputePreview();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _radioPill(
                      label: '🔢 Pattern',
                      selected: !_isUrlListMethod,
                      onTap: () {
                        setState(() => _isUrlListMethod = false);
                        _recomputePreview();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_isUrlListMethod)
                _inputField(
                  controller: _urlsCtrl,
                  hint:
                      'Paste image URLs here (one URL per line or separated by comma)...',
                  maxLines: 4,
                )
              else ...[
                _inputField(
                  controller: _prefixCtrl,
                  hint: 'Prefix (e.g. https://.../c or https://.../img_{}.jpg)',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _inputField(
                        controller: _startCtrl,
                        hint: 'Start (1)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _inputField(
                        controller: _endCtrl,
                        hint: 'End (20)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _inputField(
                        controller: _extCtrl,
                        hint: 'Ext (jpg)',
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                'Ready: $_parsedCount image(s) parsed',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF34D399),
                ),
              ),
              const SizedBox(height: 14),
              // Primary gradient button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF06B6D4), Color(0xFF2563EB)],
                    ),
                    border: Border.all(color: const Color(0x80FFFFFF)),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _addToGallery,
                      child: const Center(
                        child: Text(
                          '🚀 Add Category to Gallery',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _secondaryGlassButton(
                      label: '📋 Copy JSON',
                      onTap: _copyJson,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _secondaryGlassButton(
                      label: '📤 Share JSON',
                      onTap: _shareJson,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Color(0xFF93C5FD),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 13, color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0x80FFFFFF), fontSize: 12),
        filled: true,
        fillColor: const Color(0x20FFFFFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x40FFFFFF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF60A5FA)),
        ),
      ),
    );
  }

  Widget _radioPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected ? const Color(0x443B82F6) : const Color(0x18FFFFFF),
          border: Border.all(
            color: selected ? const Color(0xFF60A5FA) : const Color(0x35FFFFFF),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _secondaryGlassButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 44,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0x24FFFFFF),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0x50FFFFFF), width: 1.2),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
