import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user add up to [maxPhotos] photos and remove them again. The
/// parent keeps the list; this widget only reports changes.
class PhotoPickerField extends StatelessWidget {
  const PhotoPickerField({
    required this.photos,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  static const maxPhotos = 3;

  final List<Uint8List> photos;
  final bool enabled;
  final ValueChanged<List<Uint8List>> onChanged;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600, // Shrinks the photo, so it uploads faster.
        imageQuality: 85,
      );
      if (file == null) return; // The user closed the picker.
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      onChanged([...photos, bytes]);
    } on PlatformException {
      // For example: camera access was denied, or there is no camera.
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't open the camera or gallery")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = enabled && photos.length < maxPhotos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Photos (${photos.length} of $maxPhotos)',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (photos.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final photo in photos)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        photo,
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton.filledTonal(
                        onPressed: enabled
                            ? () => onChanged([
                                for (final p in photos)
                                  if (p != photo) p,
                              ])
                            : null,
                        icon: const Icon(Icons.close, size: 16),
                        tooltip: 'Remove photo',
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: canAdd
                  ? () => _pick(context, ImageSource.camera)
                  : null,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Camera'),
            ),
            OutlinedButton.icon(
              onPressed: canAdd
                  ? () => _pick(context, ImageSource.gallery)
                  : null,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Gallery'),
            ),
          ],
        ),
      ],
    );
  }
}
