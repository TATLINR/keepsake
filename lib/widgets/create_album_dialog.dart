import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/album_models.dart';
import '../state/album_controller.dart';
import '../theme/album_themes.dart';
import 'album_photo_image.dart';
import 'sticker_art.dart';
import 'sticker_picker.dart';

Future<AlbumFormResult?> showCreateAlbumSheet(BuildContext context) =>
    _showSheet(context, const CreateAlbumDialog());

Future<void> showEditAlbumSheet(
  BuildContext context,
  AlbumController controller,
  Album album,
) async {
  final result = await _showSheet(
    context,
    CreateAlbumDialog(
      initialTitle: album.title,
      initialStyle: album.themeStyle,
      initialCoverPhotoPath: album.customCoverPhotoPath,
      initialSpineSticker: album.spineSticker,
      isEditing: true,
    ),
  );
  if (result == null) return;
  await controller.updateAlbumMeta(
    album.id,
    title: result.title,
    themeStyle: result.themeStyle,
    coverPhotoFile: result.coverPhotoFile,
    removeCoverPhoto: result.removeCoverPhoto,
    spineSticker: result.spineSticker,
    clearSpineSticker: result.clearSpineSticker,
  );
}

Future<AlbumFormResult?> _showSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<AlbumFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => child,
    );

class AlbumFormResult {
  const AlbumFormResult({
    required this.title,
    required this.themeStyle,
    this.coverPhotoFile,
    this.removeCoverPhoto = false,
    this.spineSticker,
    this.clearSpineSticker = false,
  });

  final String title;
  final AlbumThemeStyle themeStyle;
  final XFile? coverPhotoFile;
  final bool removeCoverPhoto;
  final String? spineSticker;
  final bool clearSpineSticker;
}

class CreateAlbumDialog extends StatefulWidget {
  const CreateAlbumDialog({
    super.key,
    this.initialTitle = '',
    this.initialStyle = AlbumThemeStyle.polaroid,
    this.initialCoverPhotoPath,
    this.initialSpineSticker,
    this.isEditing = false,
  });

  final String initialTitle;
  final AlbumThemeStyle initialStyle;
  final String? initialCoverPhotoPath;
  final String? initialSpineSticker;
  final bool isEditing;

  @override
  State<CreateAlbumDialog> createState() => _CreateAlbumDialogState();
}

class _CreateAlbumDialogState extends State<CreateAlbumDialog> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _titleController;
  late AlbumThemeStyle _selectedStyle;
  String? _selectedSticker;

  XFile? _pickedCoverFile;
  Uint8List? _pickedCoverBytes;
  bool _removeExistingCover = false;
  bool _isPickingCover = false;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _selectedStyle = widget.initialStyle;
    _selectedSticker = widget.initialSpineSticker;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverPhoto(ImageSource source) async {
    if (_isPickingCover) return;
    setState(() => _isPickingCover = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2048,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        setState(() {
          _pickedCoverFile = picked;
          _pickedCoverBytes = bytes;
          _removeExistingCover = false;
        });
      }
    } catch (e) {
      debugPrint('Kapak fotoğrafı seçilemedi: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kapak fotoğrafı eklenemedi. Tekrar dene.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingCover = false);
      }
    }
  }

  Future<void> _pickSticker() async {
    final art = await showStickerPicker(context);
    if (art != null && mounted) setState(() => _selectedSticker = art);
  }

  void _clearCoverPhoto() {
    setState(() {
      _pickedCoverFile = null;
      _pickedCoverBytes = null;
      _removeExistingCover = true;
    });
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() {
        _titleError = 'Lütfen kapak için bir isim yazın.';
      });
      return;
    }

    Navigator.of(context).pop(
      AlbumFormResult(
        title: title,
        themeStyle: _selectedStyle,
        coverPhotoFile: _pickedCoverFile,
        removeCoverPhoto: _removeExistingCover,
        spineSticker: _selectedSticker,
        clearSpineSticker: _selectedSticker == null,
      ),
    );
  }

  bool get _hasAnyCoverPhoto {
    if (_pickedCoverBytes != null) return true;
    if (!_removeExistingCover &&
        widget.initialCoverPhotoPath != null &&
        widget.initialCoverPhotoPath!.isNotEmpty) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final palette = AlbumThemes.paletteFor(_selectedStyle);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.isEditing
                  ? 'Albüm Kapağını Düzenle'
                  : 'Yeni Albüm Oluştur',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Playfair',
                  ),
            ),
            const SizedBox(height: 16),
            // Kapak fotoğrafı seçimi
            Text(
              'Kapak Fotoğrafı',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _isPickingCover
                  ? null
                  : () => _pickCoverPhoto(ImageSource.gallery),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 165,
                decoration: BoxDecoration(
                  color: palette.bookCoverColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.borderColor),
                ),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    // Kitap sırtı önizlemesi
                    Container(
                      width: 12,
                      decoration: BoxDecoration(
                        color: palette.spineColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: palette.pageColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: palette.pageColor.withValues(alpha: 0.85),
                            width: 1.5,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _buildCoverPreview(palette),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _isPickingCover
                      ? null
                      : () => _pickCoverPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Kapak Fotoğrafı Seç'),
                ),
                OutlinedButton.icon(
                  onPressed: _isPickingCover
                      ? null
                      : () => _pickCoverPhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Kamera'),
                ),
                if (_hasAnyCoverPhoto)
                  TextButton.icon(
                    onPressed: _clearCoverPhoto,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Kaldır'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (_titleError != null && value.trim().isNotEmpty) {
                  setState(() => _titleError = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Kapak İsmi',
                hintText: 'Örn. Yaz Tatili 2026',
                errorText: _titleError,
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            Text(
              'Kitap sırtındaki çıkartma',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (_selectedSticker case final sticker?) ...[
                  StickerArt(sticker, size: 48),
                  const SizedBox(width: 12),
                ],
                OutlinedButton(
                  onPressed: _pickSticker,
                  child: Text(_selectedSticker == null ? 'Seç' : 'Değiştir'),
                ),
                if (_selectedSticker != null)
                  TextButton(
                    onPressed: () => setState(() => _selectedSticker = null),
                    child: const Text('Kaldır'),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Albüm Tarzı',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 10),
            ...AlbumThemeStyle.values.map((style) {
              final stylePalette = AlbumThemes.paletteFor(style);
              final isSelected = _selectedStyle == style;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _selectedStyle = style),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? stylePalette.canvasColor
                          : const Color(0xFFFFFDF9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? stylePalette.accentColor
                            : const Color(0xFFE2D6C5),
                        width: isSelected ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: stylePalette.bookCoverColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: stylePalette.accentColor,
                              width: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                style.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                style.description,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black.withValues(alpha: 0.62),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check_circle,
                            color: stylePalette.accentColor,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child:
                  Text(widget.isEditing ? 'Kapağı Kaydet' : 'Albümü Oluştur'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverPreview(AlbumStylePalette palette) {
    if (_pickedCoverBytes != null) {
      return Image.memory(_pickedCoverBytes!, fit: BoxFit.cover);
    }
    if (!_removeExistingCover &&
        widget.initialCoverPhotoPath != null &&
        widget.initialCoverPhotoPath!.isNotEmpty) {
      return AlbumPhotoImage(
        source: widget.initialCoverPhotoPath!,
        fit: BoxFit.cover,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            palette.defaultCoverAsset,
            fit: BoxFit.cover,
          ),
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.35),
          ),
          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 30,
                  color: Colors.white,
                ),
                SizedBox(height: 6),
                Text(
                  'Varsayılan kapak\n(değiştirmek için dokun)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
