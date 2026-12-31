import 'dart:typed_data';

import 'package:fieldops/features/attachments/data/attachments_repository.dart';
import 'package:fieldops/features/attachments/domain/attachment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The list of an issue's photos, by issue id.
final issuePhotosProvider = FutureProvider.autoDispose
    .family<List<Attachment>, String>(
      (ref, issueId) =>
          ref.watch(attachmentsRepositoryProvider).getIssuePhotos(issueId),
    );

/// The list of a task's photos, by task id.
final taskPhotosProvider = FutureProvider.autoDispose
    .family<List<Attachment>, String>(
      (ref, taskId) =>
          ref.watch(attachmentsRepositoryProvider).getTaskPhotos(taskId),
    );

/// One photo's bytes, by attachment id.
final photoBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(attachmentsRepositoryProvider).getPhoto(id),
);