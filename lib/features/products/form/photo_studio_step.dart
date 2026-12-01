import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'fashion_media_slots.dart';
import 'product_form_state.dart';

class PhotoStudioStep extends StatelessWidget {
  final String categoryBreadcrumb;
  final List<MediaItem> media;
  final Future<void> Function(int slotIndex, Uint8List bytes, String filename) onUploadToSlot;
  final Future<void> Function(List<({Uint8List bytes, String name})> files) onBulkUpload;
  final void Function(int index) onSetMain;
  final void Function(int index) onRemove;
  final VoidCallback onBack;
  final VoidCallback onCancel;
  final VoidCallback onContinue;

  const PhotoStudioStep({
    super.key,
    required this.categoryBreadcrumb,
    required this.media,
    required this.onUploadToSlot,
    required this.onBulkUpload,
    required this.onSetMain,
    required this.onRemove,
    required this.onBack,
    required this.onCancel,
    required this.onContinue,
  });

  Future<void> _pickBulk() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final list = <({Uint8List bytes, String name})>[];
    for (final f in files) {
      final bytes = await f.readAsBytes();
      list.add((bytes: bytes, name: f.name));
    }
    if (list.isNotEmpty) {
      await onBulkUpload(list);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final readyCount = media.where((m) => m.url.isNotEmpty || m.bytes != null).length;
    final hasUploading = media.any((m) => m.uploading);
    final hasMainPhoto = readyCount > 0;

    return Column(
      children: [
        // Top Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 36,
                    width: 36,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.camera_alt_outlined, color: cs.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Step 2 of 3 — Fashion Photo Studio',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'Upload crisp 3:4 portrait photos across standard garment angles',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
              if (categoryBreadcrumb.isNotEmpty)
                InputChip(
                  avatar: Icon(Icons.account_tree_outlined, size: 15, color: cs.primary),
                  label: Text(categoryBreadcrumb, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  onPressed: onBack,
                ),
            ],
          ),
        ),

        // Scrollable Studio Area
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Quick Bulk Dropzone
                    InkWell(
                      onTap: _pickBulk,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: cs.primary.withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 46,
                              width: 46,
                              decoration: BoxDecoration(
                                color: cs.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(Icons.cloud_upload_outlined, color: cs.primary, size: 24),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Click here to choose product photos for studio upload',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Supports JPG, PNG, WebP. Images upload to Cloudinary automatically and fill angle slots.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FashionMediaSlots(
                      media: media,
                      onUploadToSlot: onUploadToSlot,
                      onSetMain: onSetMain,
                      onRemove: onRemove,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Bottom Navigation Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasUploading
                        ? Icons.sync
                        : (hasMainPhoto ? Icons.check_circle_rounded : Icons.warning_amber_rounded),
                    size: 18,
                    color: hasUploading
                        ? cs.primary
                        : (hasMainPhoto ? const Color(0xFF10B981) : const Color(0xFFF59E0B)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hasUploading
                        ? 'Uploading images to Cloudinary...'
                        : (hasMainPhoto
                            ? '$readyCount photo${readyCount == 1 ? '' : 's'} selected — will upload to Cloudinary when you Publish/Save.'
                            : 'Please choose at least 1 front photo to continue.'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: hasMainPhoto ? const Color(0xFF10B981) : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back, size: 15),
                    label: const Text('Back to Category'),
                  ),
                  OutlinedButton(
                    onPressed: onCancel,
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    onPressed: hasMainPhoto ? onContinue : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                    label: const Text('Continue to Product Details (Step 3)'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
