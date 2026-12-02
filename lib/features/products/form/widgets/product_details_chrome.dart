import 'package:flutter/material.dart';
import '../product_form_state.dart';
import '../single_product_size_section.dart';

Future<void> showProductValidationSheet(BuildContext context, List<String> errors) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.error_outline, color: Theme.of(ctx).colorScheme.error),
          const SizedBox(width: 8),
          const Text('Missing Required Details'),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: errors
              .map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontWeight: FontWeight.w800)),
                        Expanded(child: Text(e, style: const TextStyle(fontSize: 13))),
                      ],
                    ),
                  ))
              .toList(),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Fix Details'),
        ),
      ],
    ),
  );
}

class ProductDetailsTopBar extends StatelessWidget {
  final bool isEditMode;
  final bool saving;
  final int variantCount;
  final String breadcrumb;
  final VoidCallback onBack;
  final VoidCallback onChangeCategory;
  final VoidCallback onCancel;
  final VoidCallback onSaveDraft;
  final VoidCallback onPublish;
  final VoidCallback? onPreview;

  const ProductDetailsTopBar({
    super.key,
    required this.isEditMode,
    required this.saving,
    required this.variantCount,
    required this.breadcrumb,
    required this.onBack,
    required this.onChangeCategory,
    required this.onCancel,
    required this.onSaveDraft,
    required this.onPublish,
    this.onPreview,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: isEditMode ? 'Close' : 'Back to Photo Studio',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back, size: 18),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isEditMode ? 'Edit Product' : 'Add Product',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            variantCount > 1
                                ? 'Multi-Variant ($variantCount Colours)'
                                : 'Single Product',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer),
                          ),
                        ),
                      ],
                    ),
                    if (breadcrumb.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(breadcrumb, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                            ),
                            onPressed: onChangeCategory,
                            child: const Text('Change', style: TextStyle(fontSize: 11.5)),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onPreview != null)
                  OutlinedButton.icon(
                    onPressed: onPreview,
                    icon: const Icon(Icons.smartphone_rounded, size: 16),
                    label: const Text('Live Preview'),
                  ),
                OutlinedButton(
                  onPressed: saving ? null : onCancel,
                  child: const Text('Cancel'),
                ),
                OutlinedButton.icon(
                  onPressed: saving ? null : onSaveDraft,
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: const Text('Save Draft'),
                ),
                FilledButton.icon(
                  onPressed: saving ? null : onPublish,
                  icon: saving
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.rocket_launch_outlined, size: 16),
                  label: Text(isEditMode ? 'Save Changes' : 'Publish Product'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProductVariantJumpBar extends StatelessWidget {
  final List<ProductFormState> linkedProducts;
  final int activeIndex;
  final List<Map<String, dynamic>> masterColours;
  final List<String> jumpLabels;
  final ValueChanged<int> onSelectVariant;
  final VoidCallback onAddVariant;
  final ValueChanged<int> onRemoveVariant;
  final ValueChanged<int> onJumpToSection;

  const ProductVariantJumpBar({
    super.key,
    required this.linkedProducts,
    required this.activeIndex,
    required this.masterColours,
    required this.jumpLabels,
    required this.onSelectVariant,
    required this.onAddVariant,
    required this.onRemoveVariant,
    required this.onJumpToSection,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(
                    'COLOURWAYS (${linkedProducts.length}):',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant, letterSpacing: 0.5),
                  ),
                  const SizedBox(width: 10),
                  ...List.generate(linkedProducts.length, (i) {
                    final item = linkedProducts[i];
                    final selected = i == activeIndex;
                    final cName = item.singleProductColour.trim().isEmpty
                        ? 'Colour ${i + 1}'
                        : item.singleProductColour.trim();
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        selected: selected,
                        avatar: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: parseHexColor(
                              masterColours.where((c) => (c['value'] ?? c['name']) == cName).firstOrNull?['colorHex']?.toString(),
                            ),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                        ),
                        label: Text(
                          '$cName • ${item.media.length}img • ${item.singleProductSizes.length}sz',
                          style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w800 : FontWeight.w500),
                        ),
                        onPressed: () => onSelectVariant(i),
                        onDeleted: linkedProducts.length > 1 ? () => onRemoveVariant(i) : null,
                      ),
                    );
                  }),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: cs.primary),
                    ),
                    onPressed: onAddVariant,
                    icon: const Icon(Icons.add, size: 15),
                    label: const Text('+ Add Colour Variant', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(
                    'JUMP TO:',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant, letterSpacing: 0.4),
                  ),
                  const SizedBox(width: 8),
                  for (int idx = 0; idx < jumpLabels.length; idx++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(jumpLabels[idx], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                        onPressed: () => onJumpToSection(idx),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductValidationBottomBar extends StatelessWidget {
  final ValueNotifier<List<String>> validationNotifier;
  final bool saving;
  final bool isEditMode;
  final VoidCallback onCancel;
  final VoidCallback onSaveDraft;
  final VoidCallback onPublish;

  const ProductValidationBottomBar({
    super.key,
    required this.validationNotifier,
    required this.saving,
    required this.isEditMode,
    required this.onCancel,
    required this.onSaveDraft,
    required this.onPublish,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            ValueListenableBuilder<List<String>>(
              valueListenable: validationNotifier,
              builder: (context, errors, _) {
                final isReady = errors.isEmpty;
                return InkWell(
                  onTap: isReady ? null : () => showProductValidationSheet(context, errors),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (isReady ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isReady ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                          size: 16,
                          color: isReady ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          isReady
                              ? 'Form ready to publish'
                              : '${errors.length} required item${errors.length == 1 ? '' : 's'} remaining (tap to view)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isReady ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: saving ? null : onCancel,
                  child: const Text('Cancel'),
                ),
                OutlinedButton.icon(
                  onPressed: saving ? null : onSaveDraft,
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: const Text('Save Draft'),
                ),
                FilledButton.icon(
                  onPressed: saving ? null : onPublish,
                  icon: saving
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.publish_outlined, size: 16),
                  label: Text(isEditMode ? 'Save Changes' : 'Publish Product'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
