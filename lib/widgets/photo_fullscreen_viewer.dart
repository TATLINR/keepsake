import 'package:flutter/material.dart';

import 'album_photo_image.dart';

enum PhotoAction { replace, remove }

/// Fotoğrafı yakınlaştırarak gösterir; seçilen işlemi çağırana döner.
class PhotoFullscreenViewer extends StatelessWidget {
  const PhotoFullscreenViewer({super.key, required this.source, this.caption});

  final String source;
  final String? caption;

  Future<void> _confirmRemove(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fotoğrafı kaldır'),
        content: const Text(
          'Fotoğraf albümden silinecek. Galerindeki aslı yerinde kalır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) navigator.pop(PhotoAction.remove);
  }

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    );
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          caption ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17),
        ),
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: SizedBox.expand(
          child: AlbumPhotoImage(
            source: source,
            fit: BoxFit.contain,
            maxSize: 2048,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton.icon(
              style: style,
              onPressed: () => Navigator.of(context).pop(PhotoAction.replace),
              icon: const Icon(Icons.swap_horiz_rounded),
              label: const Text('Değiştir'),
            ),
            TextButton.icon(
              style: style,
              onPressed: () => _confirmRemove(context),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Kaldır'),
            ),
          ],
        ),
      ),
    );
  }
}
