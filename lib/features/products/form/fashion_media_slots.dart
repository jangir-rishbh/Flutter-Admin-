import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import 'image_compression_service.dart';
import 'product_form_state.dart';

class FashionSlotMeta {
  final int index;
  final String title;
  final String subtitle;
  final bool requiredSlot;

  const FashionSlotMeta({
    required this.index,
    required this.title,
    required this.subtitle,
    this.requiredSlot = false,
  });
}

const List<FashionSlotMeta> kFashionSlots = [
  FashionSlotMeta(index: 0, title: '1. Front Hero View', subtitle: 'Main catalog image (3:4)', requiredSlot: true),
  FashionSlotMeta(index: 1, title: '2. Back Angle View', subtitle: 'Rear & stitching view'),
  FashionSlotMeta(index: 2, title: '3. Side / Model View', subtitle: 'Fit & drape angle'),
  FashionSlotMeta(index: 3, title: '4. Fabric Texture', subtitle: 'Close-up weave & neck'),
];

class FashionMediaSlots extends StatelessWidget {
  final List<MediaItem> media;
  final Future<void> Function(int slotIndex, Uint8List bytes, String filename) onUploadToSlot;
  final void Function(int index) onSetMain;
  final void Function(int index) onRemove;
  final void Function(int fromIndex, int toIndex)? onMoveMedia;

  const FashionMediaSlots({
    super.key,
    required this.media,
    required this.onUploadToSlot,
    required this.onSetMain,
    required this.onRemove,
    this.onMoveMedia,
  });

  Future<void> _pickSingleForSlot(int slotIndex) async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final f = files.first;
    final bytes = await f.readAsBytes();
    await onUploadToSlot(slotIndex, bytes, f.name);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final extraMedia = media.length > 4 ? media.sublist(4) : <MediaItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 780
                ? 4
                : (constraints.maxWidth >= 460 ? 2 : 1);
            const spacing = 14.0;
            final cardW = (constraints.maxWidth - (spacing * (cols - 1))) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: kFashionSlots.map((slot) {
                final item = slot.index < media.length ? media[slot.index] : null;
                return SizedBox(
                  width: cardW,
                  child: _SlotCard(
                    slot: slot,
                    item: item,
                    onPick: () => _pickSingleForSlot(slot.index),
                    onSetMain: item != null ? () => onSetMain(slot.index) : null,
                    onRemove: item != null ? () => onRemove(slot.index) : null,
                    onMoveLeft: (onMoveMedia != null && item != null && slot.index > 0)
                        ? () => onMoveMedia!(slot.index, slot.index - 1)
                        : null,
                    onMoveRight: (onMoveMedia != null && item != null && slot.index + 1 < media.length)
                        ? () => onMoveMedia!(slot.index, slot.index + 1)
                        : null,
                  ),
                );
              }).toList(),
            );
          },
        ),
        if (extraMedia.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Additional Gallery Images (${extraMedia.length})',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(extraMedia.length, (i) {
              final globalIdx = 4 + i;
              final item = extraMedia[i];
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 82,
                      height: 104,
                      color: cs.surfaceContainerHighest,
                      child: item.bytes != null
                          ? Image.memory(item.bytes!, fit: BoxFit.cover)
                          : Image.network(
                              AppConfig.cloudinaryThumb(item.url, width: 200),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
                            ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => onRemove(globalIdx),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                        child: const Icon(Icons.close, size: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _SlotCard extends StatelessWidget {
  final FashionSlotMeta slot;
  final MediaItem? item;
  final VoidCallback onPick;
  final VoidCallback? onSetMain;
  final VoidCallback? onRemove;
  final VoidCallback? onMoveLeft;
  final VoidCallback? onMoveRight;

  const _SlotCard({
    required this.slot,
    required this.item,
    required this.onPick,
    this.onSetMain,
    this.onRemove,
    this.onMoveLeft,
    this.onMoveRight,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasImg = item != null && (item!.url.isNotEmpty || item!.bytes != null);

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item?.isMain == true
              ? cs.primary
              : (slot.requiredSlot && !hasImg ? cs.error.withValues(alpha: 0.45) : cs.outlineVariant.withValues(alpha: 0.6)),
          width: item?.isMain == true ? 1.8 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(slot.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                      Text(slot.subtitle, style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (slot.requiredSlot)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('REQ', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: cs.error)),
                  ),
              ],
            ),
          ),
          AspectRatio(
            aspectRatio: 3 / 4,
            child: InkWell(
              onTap: onPick,
              child: Container(
                margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: hasImg ? null : Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImg
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          if (item!.bytes != null)
                            Image.memory(item!.bytes!, fit: BoxFit.cover)
                          else
                            Image.network(
                              AppConfig.cloudinaryThumb(item!.url, width: 420),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined)),
                            ),
                          if (item!.uploading)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 10,
                                      height: 10,
                                      child: CircularProgressIndicator(strokeWidth: 1.8, color: Colors.white),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      item!.uploadProgress > 0
                                          ? '${(item!.uploadProgress * 100).round()}%'
                                          : 'Uploading',
                                      style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (item!.error != null && item!.error!.isNotEmpty)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: cs.error,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text('Failed • Retry', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            )
                          else if (item!.url.isNotEmpty)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check, size: 10, color: Colors.white),
                              ),
                            )
                          else if (item!.bytes != null)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.75),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item!.compressedSizeBytes != null
                                      ? 'Ready • ${ImageCompressionService.formatBytes(item!.compressedSizeBytes!)}${item!.ratioLabel != null ? ' • ${item!.ratioLabel}' : ''}'
                                      : 'Ready',
                                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ),
                            ),
                          if (item!.warnings.isNotEmpty && !item!.uploading)
                            Positioned(
                              bottom: 36,
                              left: 6,
                              child: Tooltip(
                                message: item!.warnings.join('\n'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.warning_amber_rounded, size: 10, color: Colors.black87),
                                      SizedBox(width: 3),
                                      Text('Check Ratio', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.black87)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (item!.isMain)
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: cs.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'MAIN',
                                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                              ),
                            ),
                          Positioned(
                            bottom: 6,
                            right: 6,
                            left: 6,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (!item!.isMain && onSetMain != null)
                                  InkWell(
                                    onTap: onSetMain,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.72),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text('Set Main', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600)),
                                    ),
                                  )
                                else
                                  const SizedBox.shrink(),
                                Row(
                                  children: [
                                    if (onMoveLeft != null) ...[
                                      InkWell(
                                        onTap: onMoveLeft,
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), shape: BoxShape.circle),
                                          child: const Icon(Icons.chevron_left, size: 13, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    if (onMoveRight != null) ...[
                                      InkWell(
                                        onTap: onMoveRight,
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), shape: BoxShape.circle),
                                          child: const Icon(Icons.chevron_right, size: 13, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    InkWell(
                                      onTap: onPick,
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), shape: BoxShape.circle),
                                        child: const Icon(Icons.refresh, size: 13, color: Colors.white),
                                      ),
                                    ),
                                    if (onRemove != null) ...[
                                      const SizedBox(width: 5),
                                      InkWell(
                                        onTap: onRemove,
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(color: cs.error, shape: BoxShape.circle),
                                          child: const Icon(Icons.delete_outline, size: 13, color: Colors.white),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined, size: 28, color: cs.primary),
                          const SizedBox(height: 6),
                          Text('Upload Photo', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.primary)),
                          const SizedBox(height: 2),
                          Text('Click to browse', style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
