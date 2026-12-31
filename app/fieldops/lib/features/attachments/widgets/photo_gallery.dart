import 'package:fieldops/features/attachments/domain/attachment.dart';
import 'package:fieldops/features/attachments/presentation/attachment_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Photos as thumbnails, for issues and tasks. Tap one to see it larger.
class PhotoGallery extends StatelessWidget {
  const PhotoGallery({required this.photos, required this.onRetry, super.key});

  final AsyncValue<List<Attachment>> photos;

  /// Loads the list again after an error.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return photos.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Row(
        children: [
          const Expanded(child: Text("Couldn't load the photos")),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
      data: (photos) => photos.isEmpty
          ? const Text('No photos')
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final photo in photos) _Thumbnail(photoId: photo.id),
              ],
            ),
    );
  }
}

class _Thumbnail extends ConsumerWidget {
  const _Thumbnail({required this.photoId});

  final String photoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(photoBytesProvider(photoId));

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 96,
        height: 96,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: bytes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => IconButton(
            onPressed: () => ref.invalidate(photoBytesProvider(photoId)),
            icon: const Icon(Icons.refresh),
            tooltip: 'Try again',
          ),
          data: (bytes) => GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              // InteractiveViewer adds pinch to zoom.
              builder: (_) =>
                  Dialog(child: InteractiveViewer(child: Image.memory(bytes))),
            ),
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}
