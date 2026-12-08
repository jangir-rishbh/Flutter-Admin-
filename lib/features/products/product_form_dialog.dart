import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'catalog_meta_cache.dart';
import 'form/brand_modal.dart';
import 'form/category_wizard_step.dart';
import 'form/image_compression_service.dart';
import 'form/photo_studio_step.dart';
import 'form/product_form_state.dart';
import 'form/product_meta_helpers.dart';
import 'form/widgets/product_details_body.dart';
import 'form/widgets/product_details_chrome.dart';
import 'products_repository.dart';

class ProductFormDialog extends StatefulWidget {
  final int? productId; // null = Create Wizard, non-null = Edit Step 3
  final int? cloneFromProductId; // non-null = Duplicate existing product as new Draft
  final List<Map<String, dynamic>> categories;

  const ProductFormDialog({
    super.key,
    this.productId,
    this.cloneFromProductId,
    required this.categories,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  late ProductFormStep _step;
  bool _loading = true;
  bool _saving = false;
  bool _slugManuallyEdited = false;
  String? _submitError;

  List<ProductFormState> _linkedProducts = [ProductFormState()];
  int _activeIndex = 0;
  List<ProductFormState>? _savedDraftAvailable;

  // Catalog Reference Data
  List<Map<String, dynamic>> _variables = [];
  List<Map<String, dynamic>> _attributes = [];
  List<Map<String, dynamic>> _brands = [];

  // Cached computed metadata (rebuilt only when category/catalog changes)
  String _cachedBreadcrumb = '';
  GarmentPresetType _cachedPreset = GarmentPresetType.general;
  List<String> _cachedBrandNames = ['Ma Baba Signature'];
  List<Map<String, dynamic>> _cachedMasterColours = [];
  List<String> _cachedAvailableSizes = [];
  List<String> _cachedMeasurementColumns = [];

  final ValueNotifier<List<String>> _validationNotifier = ValueNotifier<List<String>>([]);
  final ScrollController _scrollCtrl = ScrollController();
  final List<GlobalKey> _sectionKeys = List.generate(5, (_) => GlobalKey());

  Timer? _draftTimer;
  Timer? _validationTimer;

  bool get _isEditMode => widget.productId != null;
  ProductFormState get _root => _linkedProducts.first;
  ProductFormState get _active => _linkedProducts[_activeIndex.clamp(0, _linkedProducts.length - 1)];

  @override
  void initState() {
    super.initState();
    _step = (_isEditMode || widget.cloneFromProductId != null)
        ? ProductFormStep.details
        : ProductFormStep.category;
    final snap = CatalogMetaCache.instance.cachedSnapshot;
    if (snap != null) {
      _variables = snap.variables;
      _attributes = snap.attributes;
      _brands = snap.brands;
    }
    _rebuildMetadataCaches();
    _initialize();
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _validationTimer?.cancel();
    _validationNotifier.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final canSkipSpinner = !_isEditMode &&
        widget.cloneFromProductId == null &&
        CatalogMetaCache.instance.hasFreshData;
    if (!canSkipSpinner) {
      setState(() => _loading = true);
    }
    unawaited(ProductsRepository.instance.warmSignature());
    try {
      final sourceId = widget.productId ?? widget.cloneFromProductId;
      await Future.wait([
        _loadCatalogMeta(),
        if (sourceId != null)
          _loadExistingProduct(sourceId, isClone: widget.cloneFromProductId != null)
        else
          _checkLocalDraft(),
      ]);
    } finally {
      if (mounted) {
        _rebuildMetadataCaches();
        _validationNotifier.value = _root.validate(linked: _linkedProducts);
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadCatalogMeta() async {
    final snap = await CatalogMetaCache.instance.getMeta();
    _variables = snap.variables;
    _attributes = snap.attributes;
    _brands = snap.brands;
  }

  Future<void> _loadExistingProduct(int id, {bool isClone = false}) async {
    try {
      final data = await ProductsRepository.instance.fetchProductById(id);
      final list = ProductFormState.listFromProductJson(data);
      if (list.isNotEmpty) {
        if (isClone) {
          for (int idx = 0; idx < list.length; idx++) {
            final item = list[idx];
            if (idx == 0) {
              item.name = '${item.name} (Copy)';
              item.slug = '${productSlugify(item.name)}-${DateTime.now().millisecondsSinceEpoch % 1000}';
              item.status = 'draft';
            }
            item.sku = '';
            for (final sz in item.singleProductSizes) {
              sz.sku = '';
            }
          }
        } else {
          _slugManuallyEdited = true;
        }
        _linkedProducts = list;
        _activeIndex = 0;
      }
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Failed to load product details: $e', isError: true);
      }
    }
  }

  Future<void> _checkLocalDraft() async {
    final draft = await ProductFormState.loadLocalDraft();
    if (draft != null && draft.isNotEmpty && draft.first.name.trim().isNotEmpty) {
      _savedDraftAvailable = draft;
    }
  }

  void _rebuildMetadataCaches() {
    _cachedBreadcrumb = buildCategoryBreadcrumb(widget.categories, _root.categoryId);
    final parts = _cachedBreadcrumb.split(' > ');
    final d = parts.isNotEmpty ? parts.first : '';
    final g = parts.length > 1 ? parts[1] : '';
    final l = parts.length > 2 ? parts[2] : (parts.isNotEmpty ? parts.last : '');
    _cachedPreset = detectGarmentPreset(d, g, l);

    _cachedBrandNames = <String>{
      'Ma Baba Signature',
      ..._brands.map((b) => (b['name'] ?? '').toString()).where((s) => s.isNotEmpty),
      if (_root.brand.trim().isNotEmpty) _root.brand.trim(),
    }.toList();

    _cachedMasterColours = computeMasterColours(_variables);
    _cachedAvailableSizes = computeAvailableSizes(
      categories: widget.categories,
      variables: _variables,
      categoryId: _root.categoryId,
      preset: _cachedPreset,
    );
    _cachedMeasurementColumns = computeCategoryMeasurementColumns(
      categories: widget.categories,
      attributes: _attributes,
      categoryId: _root.categoryId,
      preset: _cachedPreset,
    );
  }

  void _onFieldMutated() {
    _validationTimer?.cancel();
    _validationTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted) {
        _validationNotifier.value = _root.validate(linked: _linkedProducts);
      }
    });
    _scheduleDraftSave();
  }

  void _scheduleDraftSave() {
    if (_isEditMode) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 900), () {
      syncRootFieldsToLinkedVariants(_linkedProducts);
      ProductFormState.saveLocalDraft(_linkedProducts);
    });
  }

  Future<void> _uploadToSlot(int slotIndex, Uint8List bytes, String filename) async {
    try {
      final processed = await ImageCompressionService.process(bytes, filename);
      if (!mounted) return;
      final target = _active;
      if (processed.sha256.isNotEmpty &&
          target.media.asMap().entries.any((e) => e.key != slotIndex && e.value.sha256 == processed.sha256)) {
        showAppToast(context, 'Duplicate image detected — yeh photo pehle se selected hai.', isError: true);
        return;
      }

      final media = List<MediaItem>.from(target.media);
      final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}-$slotIndex';
      final localItem = MediaItem(
        id: tempId,
        url: '',
        bytes: processed.bytes,
        filename: processed.filename,
        isMain: slotIndex == 0 || media.isEmpty,
        uploading: false,
        originalSizeBytes: processed.originalSizeBytes,
        compressedSizeBytes: processed.compressedSizeBytes,
        width: processed.width,
        height: processed.height,
        ratioLabel: processed.ratioLabel,
        sha256: processed.sha256,
        warnings: processed.warnings,
      );

      while (media.length <= slotIndex) {
        media.add(MediaItem(id: 'pad-${media.length}', url: ''));
      }
      media[slotIndex] = localItem;
      media.removeWhere((m) => m.url.isEmpty && m.bytes == null);
      setState(() => target.media = media);
      _validationNotifier.value = _root.validate(linked: _linkedProducts);
      _scheduleDraftSave();

      if (processed.savedPercent >= 15) {
        showAppToast(
          context,
          'Optimized: ${ImageCompressionService.formatBytes(processed.originalSizeBytes)} → ${ImageCompressionService.formatBytes(processed.compressedSizeBytes)} (${processed.savedPercent}% smaller)',
        );
      }
    } on FormatException catch (e) {
      if (mounted) showAppToast(context, e.message, isError: true);
    }
  }

  Future<void> _bulkUpload(List<({Uint8List bytes, String name})> files) async {
    if (files.isEmpty) return;
    final target = _active;
    final media = List<MediaItem>.from(target.media);
    final existingHashes = media.map((m) => m.sha256).whereType<String>().toSet();
    int added = 0;
    int skippedDupes = 0;

    for (int i = 0; i < files.length; i++) {
      final f = files[i];
      try {
        final processed = await ImageCompressionService.process(f.bytes, f.name);
        if (processed.sha256.isNotEmpty && existingHashes.contains(processed.sha256)) {
          skippedDupes++;
          continue;
        }
        if (processed.sha256.isNotEmpty) existingHashes.add(processed.sha256);

        final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}-$i';
        media.add(MediaItem(
          id: tempId,
          url: '',
          bytes: processed.bytes,
          filename: processed.filename,
          isMain: media.isEmpty && added == 0,
          uploading: false,
          originalSizeBytes: processed.originalSizeBytes,
          compressedSizeBytes: processed.compressedSizeBytes,
          width: processed.width,
          height: processed.height,
          ratioLabel: processed.ratioLabel,
          sha256: processed.sha256,
          warnings: processed.warnings,
        ));
        added++;
      } on FormatException catch (e) {
        if (mounted) showAppToast(context, '${f.name}: ${e.message}', isError: true);
      }
    }

    if (!mounted) return;
    setState(() => target.media = media);
    _validationNotifier.value = _root.validate(linked: _linkedProducts);
    _scheduleDraftSave();
    if (skippedDupes > 0) {
      showAppToast(context, '$added added • $skippedDupes duplicate image(s) skipped.');
    }
  }

  void _setMainMedia(int index) {
    setState(() {
      final list = _active.media;
      for (int i = 0; i < list.length; i++) {
        list[i] = list[i].copyWith(isMain: i == index);
      }
      if (index > 0 && index < list.length) {
        final chosen = list.removeAt(index);
        list.insert(0, chosen);
      }
    });
    _scheduleDraftSave();
  }

  void _removeMedia(int index) {
    setState(() {
      final list = _active.media;
      if (index >= 0 && index < list.length) {
        list.removeAt(index);
        if (list.isNotEmpty && !list.any((m) => m.isMain)) {
          list[0] = list[0].copyWith(isMain: true);
        }
      }
    });
    _validationNotifier.value = _root.validate(linked: _linkedProducts);
    _scheduleDraftSave();
  }

  void _moveMedia(int fromIndex, int toIndex) {
    setState(() {
      final list = _active.media;
      if (fromIndex < 0 || fromIndex >= list.length || toIndex < 0 || toIndex >= list.length) return;
      final item = list[fromIndex];
      list[fromIndex] = list[toIndex];
      list[toIndex] = item;
      for (int i = 0; i < list.length; i++) {
        list[i] = list[i].copyWith(isMain: i == 0);
      }
    });
    _scheduleDraftSave();
  }

  void _addColourVariant() {
    syncRootFieldsToLinkedVariants(_linkedProducts);
    final clone = _root.copyWithColourVariant(newColour: '');
    setState(() {
      _linkedProducts.add(clone);
      _activeIndex = _linkedProducts.length - 1;
    });
    _validationNotifier.value = _root.validate(linked: _linkedProducts);
    _scheduleDraftSave();
  }

  void _removeColourVariant(int index) {
    if (_linkedProducts.length <= 1) return;
    setState(() {
      _linkedProducts.removeAt(index);
      if (_activeIndex >= _linkedProducts.length) {
        _activeIndex = _linkedProducts.length - 1;
      }
    });
    _validationNotifier.value = _root.validate(linked: _linkedProducts);
    _scheduleDraftSave();
  }

  Future<void> _openAddBrandModal() async {
    final created = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const AddBrandDialog(),
    );
    if (created != null && mounted) {
      final name = (created['name'] ?? '').toString();
      setState(() {
        if (!_brands.any((b) => b['name'] == name)) {
          _brands.add(created);
        }
        _root.brand = name;
        _rebuildMetadataCaches();
      });
      _scheduleDraftSave();
      showAppToast(context, 'Brand "$name" added');
    }
  }

  void _jumpToSection(int index) {
    final ctx = _sectionKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    if (_scrollCtrl.hasClients) {
      final max = _scrollCtrl.position.maxScrollExtent;
      final est = (max * (index / 4)).clamp(0.0, max);
      _scrollCtrl.animateTo(est, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic).then((_) {
        if (!mounted) return;
        final delayedCtx = _sectionKeys[index].currentContext;
        if (delayedCtx != null) {
          Scrollable.ensureVisible(delayedCtx, duration: const Duration(milliseconds: 180));
        }
      });
    }
  }

  Future<void> _submit({required bool asDraft}) async {
    if (_saving) return;
    syncRootFieldsToLinkedVariants(_linkedProducts);

    if (!asDraft) {
      final errors = _root.validate(linked: _linkedProducts);
      if (errors.isNotEmpty) {
        _jumpToSection(ProductFormState.firstErrorSectionIndex(errors));
        showProductValidationSheet(context, errors);
        return;
      }
    } else if (_root.name.trim().isEmpty || _root.categoryId == null) {
      _jumpToSection(0);
      setState(() => _submitError = 'Enter a Product Name & Category before saving draft.');
      showAppToast(context, 'Enter a Product Name & Category before saving draft.', isError: true);
      return;
    }

    setState(() {
      _saving = true;
      _submitError = null;
    });
    try {
      final pendingJobs = <({ProductFormState variant, int index, MediaItem item})>[];
      for (final variant in _linkedProducts) {
        for (int i = 0; i < variant.media.length; i++) {
          final m = variant.media[i];
          if (m.url.isEmpty && m.bytes != null) {
            variant.media[i] = m.copyWith(uploading: true, error: null);
            pendingJobs.add((variant: variant, index: i, item: variant.media[i]));
          }
        }
      }

      if (pendingJobs.isNotEmpty) {
        setState(() {});
        showAppToast(context, 'Uploading ${pendingJobs.length} compressed photo${pendingJobs.length == 1 ? '' : 's'}...');
        // Bounded concurrency (max 3 parallel) + per-slot progress + failure tolerance
        const maxParallel = 3;
        int cursor = 0;
        Object? uploadErr;

        Future<void> worker() async {
          while (cursor < pendingJobs.length) {
            final job = pendingJobs[cursor++];
            try {
              final url = await ProductsRepository.instance.uploadImageBytes(
                job.item.bytes!,
                job.item.filename ?? 'product-${job.index}.jpg',
                onProgress: (p) {
                  if (mounted) {
                    setState(() {
                      job.variant.media[job.index] = job.variant.media[job.index].copyWith(uploadProgress: p);
                    });
                  }
                },
              );
              if (mounted) {
                setState(() {
                  job.variant.media[job.index] = job.variant.media[job.index].copyWith(
                    url: url,
                    uploading: false,
                    uploadProgress: 1.0,
                    error: null,
                  );
                });
              } else {
                job.variant.media[job.index] = job.variant.media[job.index].copyWith(
                  url: url,
                  uploading: false,
                  uploadProgress: 1.0,
                  error: null,
                );
              }
            } catch (e) {
              uploadErr ??= e;
              job.variant.media[job.index] = job.variant.media[job.index].copyWith(
                uploading: false,
                uploadProgress: 0.0,
                error: e.toString(),
              );
            }
          }
        }

        await Future.wait(
          List.generate(
            pendingJobs.length < maxParallel ? pendingJobs.length : maxParallel,
            (_) => worker(),
          ),
        );
        if (uploadErr != null) {
          throw uploadErr!;
        }
      }

      final payload = ProductFormState.buildApiPayload(
        root: _root,
        linkedVariants: _linkedProducts,
        forceDraft: asDraft,
      );

      final Map<String, dynamic> saved;
      if (_isEditMode) {
        saved = await ProductsRepository.instance.updateProduct(widget.productId!, payload);
      } else {
        saved = await ProductsRepository.instance.createProduct(payload);
        await ProductFormState.clearLocalDraft();
      }

      if (mounted) {
        showAppToast(
          context,
          _isEditMode
              ? 'Product updated successfully'
              : (asDraft ? 'Saved as Draft' : 'Product published to catalog'),
        );
        Navigator.pop(context, saved);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitError = 'Save failed: $e');
        showAppToast(context, 'Save failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dialog.fullscreen(
      backgroundColor: cs.surface,
      child: _loading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Loading product studio...', style: TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            )
          : Stack(
              children: [
                if (_step == ProductFormStep.category)
                  _buildCategoryStep(cs)
                else if (_step == ProductFormStep.media)
                  PhotoStudioStep(
                    categoryBreadcrumb: _cachedBreadcrumb,
                    media: _active.media,
                    onUploadToSlot: _uploadToSlot,
                    onBulkUpload: _bulkUpload,
                    onSetMain: _setMainMedia,
                    onRemove: _removeMedia,
                    onBack: () => setState(() => _step = ProductFormStep.category),
                    onCancel: () => Navigator.pop(context),
                    onContinue: () {
                      _validationNotifier.value = _root.validate(linked: _linkedProducts);
                      setState(() => _step = ProductFormStep.details);
                    },
                  )
                else
                  ProductDetailsBody(
                    isEditMode: _isEditMode,
                    saving: _saving,
                    root: _root,
                    active: _active,
                    linkedProducts: _linkedProducts,
                    activeIndex: _activeIndex,
                    categoryBreadcrumb: _cachedBreadcrumb,
                    preset: _cachedPreset,
                    brandNames: _cachedBrandNames,
                    masterColours: _cachedMasterColours,
                    availableSizes: _cachedAvailableSizes,
                    measurementColumns: _cachedMeasurementColumns,
                    masterAttributes: _attributes,
                    slugManuallyEdited: _slugManuallyEdited,
                    submitError: _submitError,
                    onDismissSubmitError: () => setState(() => _submitError = null),
                    validationNotifier: _validationNotifier,
                    scrollController: _scrollCtrl,
                    sectionKeys: _sectionKeys,
                    onSlugManualChanged: (v) => _slugManuallyEdited = v,
                    onBack: _isEditMode
                        ? () => Navigator.pop(context)
                        : () => setState(() => _step = ProductFormStep.media),
                    onChangeCategory: () => setState(() => _step = ProductFormStep.category),
                    onCancel: () => Navigator.pop(context),
                    onSaveDraft: () => _submit(asDraft: true),
                    onPublish: () => _submit(asDraft: false),
                    onSelectVariant: (i) {
                      syncRootFieldsToLinkedVariants(_linkedProducts);
                      setState(() => _activeIndex = i);
                      _validationNotifier.value = _root.validate(linked: _linkedProducts);
                    },
                    onAddVariant: _addColourVariant,
                    onRemoveVariant: _removeColourVariant,
                    onJumpToSection: _jumpToSection,
                    onAddBrand: _openAddBrandModal,
                    onColourOrBrandChanged: () {
                      setState(() => _rebuildMetadataCaches());
                      _onFieldMutated();
                    },
                    onFieldChanged: _onFieldMutated,
                    onUploadToSlot: _uploadToSlot,
                    onSetMainMedia: _setMainMedia,
                    onRemoveMedia: _removeMedia,
                    onMoveMedia: _moveMedia,
                  ),
              ],
            ),
    );
  }

  Widget _buildCategoryStep(ColorScheme cs) {
    return Column(
      children: [
        if (_savedDraftAvailable != null)
          Material(
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.restore, size: 18, color: cs.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Unsaved draft found: "${_savedDraftAvailable!.first.name}"',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _linkedProducts = _savedDraftAvailable!;
                        _savedDraftAvailable = null;
                        _rebuildMetadataCaches();
                        _validationNotifier.value = _root.validate(linked: _linkedProducts);
                        _step = ProductFormStep.details;
                      });
                    },
                    child: const Text('Resume Draft'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ProductFormState.clearLocalDraft();
                      setState(() => _savedDraftAvailable = null);
                    },
                    child: const Text('Discard'),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: CategoryWizardStep(
            categories: widget.categories,
            selectedCategoryId: _root.categoryId,
            onSelectCategory: (catId, preset, breadcrumb) {
              setState(() {
                _root.categoryId = catId;
                if (_active.singleProductSizes.isEmpty) {
                  final defaults = defaultSizesForPreset(preset).take(4).toList();
                  final baseSku = _root.sku.isNotEmpty ? _root.sku : 'MB-NEW';
                  _active.singleProductSizes = defaults
                      .map((s) => SingleProductSizeRow(size: s, sku: '$baseSku-$s', stock: '25', lowStock: '5'))
                      .toList();
                }
                _rebuildMetadataCaches();
                _validationNotifier.value = _root.validate(linked: _linkedProducts);
                _step = ProductFormStep.media;
              });
              _scheduleDraftSave();
            },
            onCancel: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }
}
