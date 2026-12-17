import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/repositories/coloring_repository.dart';

class FullScreenPreviewScreen extends StatelessWidget {
  const FullScreenPreviewScreen({
    super.key,
    required this.repository,
    required this.filePath,
  });

  final ColoringRepository repository;
  final String filePath;

  Future<void> _shareArtwork(BuildContext context) async {
    try {
      if (!kIsWeb && File(filePath).existsSync()) {
        await Share.shareXFiles(
          [XFile(filePath)],
          text:
              'Check out my artwork made with Midnight Heroes Coloring Book!',
        );
      } else {
        await Share.share(
          'Check out my artwork made with Midnight Heroes Coloring Book!',
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open share sheet: $e')),
        );
      }
    }
  }

  Future<void> _deleteArtwork(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Creation?'),
        content: const Text('Are you sure you want to delete this saved artwork?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await repository.deleteMasterpiece(filePath);
      if (context.mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (kIsWeb) {
      final bytes = repository.getWebMasterpieceBytes(filePath);
      preview = bytes != null
          ? Image.memory(bytes, fit: BoxFit.contain)
          : const Icon(Icons.image_not_supported, size: 64, color: Colors.grey);
    } else {
      preview = Image.file(
        File(filePath),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.broken_image, size: 64, color: Colors.grey),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F3),
      body: Column(
        children: [
          // Curved Header matching activity_full_screen.xml
          Container(
            height: 112,
            width: double.infinity,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/ic_header_bg.png'),
                fit: BoxFit.fill,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Share',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _deleteArtwork(context),
                      tooltip: 'Delete',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: preview,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
            child: SafeArea(
              top: false,
              child: GestureDetector(
                onTap: () => _shareArtwork(context),
                child: Container(
                  height: 54,
                  width: 220,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(27),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF37DD51), Color(0xFF1EB980)],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x4037DD51),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.share_rounded, color: Colors.white),
                      SizedBox(width: 10),
                      Text(
                        'Share Artwork',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
