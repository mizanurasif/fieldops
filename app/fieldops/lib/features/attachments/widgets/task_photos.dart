import 'package:fieldops/features/attachments/presentation/attachment_providers.dart';
import 'package:fieldops/features/attachments/widgets/photo_gallery.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Loads and shows a task's photos.
class TaskPhotos extends ConsumerWidget {
  const TaskPhotos({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PhotoGallery(
      photos: ref.watch(taskPhotosProvider(taskId)),
      onRetry: () => ref.invalidate(taskPhotosProvider(taskId)),
    );
  }
}
