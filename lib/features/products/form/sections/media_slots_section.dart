import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../fashion_media_slots.dart';
import '../product_form_state.dart';
import 'section_card_shell.dart';

class MediaSlotsSection extends StatefulWidget {
  final ProductFormState active;
  final Future<void> Function(int slotIndex, Uint8List bytes, String filename) onUploadToSlot;
  final void Function(int index) onSetMain;
  final void Function(int index) onRemove;
  final void Function(int fromIndex, int toIndex)? onMoveMedia;
  final VoidCallback? onChanged;

  const MediaSlotsSection({
    super.key,
    required this.active,
    required this.onUploadToSlot,
    required this.onSetMain,
    required this.onRemove,
    this.onMoveMedia,
    this.onChanged,
  });

  @override
  State<MediaSlotsSection> createState() => _MediaSlotsSectionState();
}

class _MediaSlotsSectionState extends State<MediaSlotsSection> {
  late final TextEditingController _videoCtrl;

  @override
  void initState() {
    super.initState();
    _videoCtrl = TextEditingController(text: widget.active.productVideoUrl);
  }

  @override
  void didUpdateWidget(covariant MediaSlotsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_videoCtrl.text != widget.active.productVideoUrl) {
      _videoCtrl.text = widget.active.productVideoUrl;
    }
  }

  @override
  void dispose() {
    _videoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cLabel = widget.active.singleProductColour.trim().isNotEmpty
        ? widget.active.singleProductColour.trim()
        : 'Active Variant';
    return SectionCardShell(
      stepNum: '3',
      title: 'Product Photography ($cLabel)',
      subtitle: '4 dedicated 3:4 portrait slots synced to the active colourway',
      icon: Icons.photo_library_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FashionMediaSlots(
            media: widget.active.media,
            onUploadToSlot: widget.onUploadToSlot,
            onSetMain: widget.onSetMain,
            onRemove: widget.onRemove,
            onMoveMedia: widget.onMoveMedia,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _videoCtrl,
            decoration: const InputDecoration(
              labelText: 'Product Video URL (Optional)',
              hintText: 'https://res.cloudinary.com/.../product-showcase.mp4 or YouTube URL',
              prefixIcon: Icon(Icons.videocam_outlined, size: 18),
            ),
            onChanged: (v) {
              widget.active.productVideoUrl = v.trim();
              widget.onChanged?.call();
            },
          ),
        ],
      ),
    );
  }
}
