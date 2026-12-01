import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../fashion_media_slots.dart';
import '../product_form_state.dart';
import 'section_card_shell.dart';

class MediaSlotsSection extends StatelessWidget {
  final ProductFormState active;
  final Future<void> Function(int slotIndex, Uint8List bytes, String filename) onUploadToSlot;
  final void Function(int index) onSetMain;
  final void Function(int index) onRemove;

  const MediaSlotsSection({
    super.key,
    required this.active,
    required this.onUploadToSlot,
    required this.onSetMain,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final cLabel = active.singleProductColour.trim().isNotEmpty
        ? active.singleProductColour.trim()
        : 'Active Variant';
    return SectionCardShell(
      stepNum: '3',
      title: 'Product Photography ($cLabel)',
      subtitle: '4 dedicated 3:4 portrait slots synced to the active colourway',
      icon: Icons.photo_library_outlined,
      child: FashionMediaSlots(
        media: active.media,
        onUploadToSlot: onUploadToSlot,
        onSetMain: onSetMain,
        onRemove: onRemove,
      ),
    );
  }
}
