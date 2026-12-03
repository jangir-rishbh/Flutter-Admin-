import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../product_form_state.dart';
import '../sections/basic_details_section.dart';
import '../sections/description_specs_section.dart';
import '../sections/media_slots_section.dart';
import '../sections/policies_warranty_section.dart';
import '../sections/pricing_inventory_section.dart';
import '../sections/section_card_shell.dart';
import '../sections/shipping_dimensions_section.dart';
import 'product_details_chrome.dart';
import 'storefront_live_preview.dart';

class ProductDetailsBody extends StatelessWidget {
  final bool isEditMode;
  final bool saving;
  final ProductFormState root;
  final ProductFormState active;
  final List<ProductFormState> linkedProducts;
  final int activeIndex;
  final String categoryBreadcrumb;
  final GarmentPresetType preset;
  final List<String> brandNames;
  final List<Map<String, dynamic>> masterColours;
  final List<String> availableSizes;
  final List<String>? measurementColumns;
  final List<Map<String, dynamic>> masterAttributes;
  final bool slugManuallyEdited;
  final String? submitError;
  final VoidCallback? onDismissSubmitError;
  final ValueNotifier<List<String>> validationNotifier;
  final ScrollController scrollController;
  final List<GlobalKey> sectionKeys;

  final ValueChanged<bool> onSlugManualChanged;
  final VoidCallback onBack;
  final VoidCallback onChangeCategory;
  final VoidCallback onCancel;
  final VoidCallback onSaveDraft;
  final VoidCallback onPublish;
  final ValueChanged<int> onSelectVariant;
  final VoidCallback onAddVariant;
  final ValueChanged<int> onRemoveVariant;
  final ValueChanged<int> onJumpToSection;
  final VoidCallback onAddBrand;
  final VoidCallback onColourOrBrandChanged;
  final VoidCallback onFieldChanged;
  final Future<void> Function(int slotIndex, Uint8List bytes, String filename) onUploadToSlot;
  final ValueChanged<int> onSetMainMedia;
  final ValueChanged<int> onRemoveMedia;
  final void Function(int fromIndex, int toIndex)? onMoveMedia;

  const ProductDetailsBody({
    super.key,
    required this.isEditMode,
    required this.saving,
    required this.root,
    required this.active,
    required this.linkedProducts,
    required this.activeIndex,
    required this.categoryBreadcrumb,
    required this.preset,
    required this.brandNames,
    required this.masterColours,
    required this.availableSizes,
    this.measurementColumns,
    required this.masterAttributes,
    required this.slugManuallyEdited,
    this.submitError,
    this.onDismissSubmitError,
    required this.validationNotifier,
    required this.scrollController,
    required this.sectionKeys,
    required this.onSlugManualChanged,
    required this.onBack,
    required this.onChangeCategory,
    required this.onCancel,
    required this.onSaveDraft,
    required this.onPublish,
    required this.onSelectVariant,
    required this.onAddVariant,
    required this.onRemoveVariant,
    required this.onJumpToSection,
    required this.onAddBrand,
    required this.onColourOrBrandChanged,
    required this.onFieldChanged,
    required this.onUploadToSlot,
    required this.onSetMainMedia,
    required this.onRemoveMedia,
    this.onMoveMedia,
  });

  static const _jumpLabels = [
    '1. Basic',
    '2. Pricing & Sizes',
    '3. Photos',
    '4. Specs & Care',
    '5. Shipping',
    '6. Policies',
  ];

  void _showMobilePreviewDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            SingleChildScrollView(
              child: StorefrontLivePreview(
                root: root,
                active: active,
                categoryBreadcrumb: categoryBreadcrumb,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.black54,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close, color: Colors.white, size: 17),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionList(double maxWidth) {
    return ListView.builder(
      controller: scrollController,
      cacheExtent: 700,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.only(bottom: index == 5 ? 24 : 18),
              child: KeepAliveSection(
                key: ValueKey('sec-$index'),
                child: Container(
                  key: sectionKeys[index],
                  child: _buildLazySection(index),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showStickyPreview = constraints.maxWidth >= 1220;
        return Column(
          children: [
            ProductDetailsTopBar(
              isEditMode: isEditMode,
              saving: saving,
              variantCount: linkedProducts.length,
              breadcrumb: categoryBreadcrumb,
              onBack: onBack,
              onChangeCategory: onChangeCategory,
              onCancel: onCancel,
              onSaveDraft: onSaveDraft,
              onPublish: onPublish,
              onPreview: showStickyPreview ? null : () => _showMobilePreviewDialog(context),
            ),
            ProductVariantJumpBar(
              linkedProducts: linkedProducts,
              activeIndex: activeIndex,
              masterColours: masterColours,
              jumpLabels: _jumpLabels,
              onSelectVariant: onSelectVariant,
              onAddVariant: onAddVariant,
              onRemoveVariant: onRemoveVariant,
              onJumpToSection: onJumpToSection,
            ),
            if (submitError != null && submitError!.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                color: Theme.of(context).colorScheme.errorContainer,
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, size: 18, color: Theme.of(context).colorScheme.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        submitError!,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    if (onDismissSubmitError != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: onDismissSubmitError,
                      ),
                  ],
                ),
              ),
            Expanded(
              child: showStickyPreview
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildSectionList(920)),
                        Container(
                          width: 340,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: StorefrontLivePreview(
                                root: root,
                                active: active,
                                categoryBreadcrumb: categoryBreadcrumb,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : _buildSectionList(960),
            ),
            ProductValidationBottomBar(
              validationNotifier: validationNotifier,
              saving: saving,
              isEditMode: isEditMode,
              onCancel: onCancel,
              onSaveDraft: onSaveDraft,
              onPublish: onPublish,
            ),
          ],
        );
      },
    );
  }

  Widget _buildLazySection(int index) {
    switch (index) {
      case 0:
        return BasicDetailsSection(
          root: root,
          active: active,
          categoryBreadcrumb: categoryBreadcrumb,
          brandNames: brandNames,
          masterColours: masterColours,
          slugManuallyEdited: slugManuallyEdited,
          onSlugManualChanged: onSlugManualChanged,
          onChangeCategory: onChangeCategory,
          onAddBrand: onAddBrand,
          onColourOrBrandChanged: onColourOrBrandChanged,
          onFieldChanged: onFieldChanged,
        );
      case 1:
        return PricingInventorySection(
          active: active,
          availableSizes: availableSizes,
          measurementColumns: measurementColumns ?? measurementColumnsForPreset(preset),
          onChanged: onFieldChanged,
        );
      case 2:
        return MediaSlotsSection(
          active: active,
          onUploadToSlot: onUploadToSlot,
          onSetMain: onSetMainMedia,
          onRemove: onRemoveMedia,
          onMoveMedia: onMoveMedia,
          onChanged: onFieldChanged,
        );
      case 3:
        return SectionCardShell(
          stepNum: '4',
          title: 'Description, Highlights & Attributes',
          subtitle: '01 Short Desc • 02 Highlights • 03 Full Desc • 04 Category Specs • 05 Wash Care • 06 Box Contents',
          icon: Icons.description_outlined,
          child: DescriptionAndSpecsSection(
            form: root,
            preset: preset,
            masterAttributes: masterAttributes,
            onChanged: onFieldChanged,
          ),
        );
      case 4:
        return SectionCardShell(
          stepNum: '5',
          title: 'Shipping & Parcel Dimensions',
          subtitle: 'Package weight, dimensions (L × W × H cm) & delivery rules',
          icon: Icons.local_shipping_outlined,
          child: ShippingSection(
            form: root,
            onChanged: onFieldChanged,
          ),
        );
      case 5:
      default:
        return SectionCardShell(
          stepNum: '6',
          title: 'Warranty, Return Policy & Trust Badges',
          subtitle: 'Customer protection presets and PDP service guarantees',
          icon: Icons.verified_user_outlined,
          child: PoliciesSection(
            form: root,
            onChanged: onFieldChanged,
          ),
        );
    }
  }
}
