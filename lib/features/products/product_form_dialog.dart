import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import 'form/brand_modal.dart';
import 'form/category_wizard_step.dart';
import 'form/photo_studio_step.dart';
import 'form/product_form_state.dart';
import 'form/product_meta_helpers.dart';
import 'form/widgets/product_details_body.dart';
import 'form/widgets/product_details_chrome.dart';
import 'products_repository.dart';

class ProductFormDialog extends StatefulWidget {
  final int? productId; // null = Create Wizard, non-null = Edit Step 3
  final List<Map<String, dynamic>> categories;

  const ProductFormDialog({
    super.key,
    this.productId,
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

  final ValueNotifier<List<String>> _validationNotifier = ValueNotifier<List<String>>([]);
  final ScrollController _scrollCtrl = ScrollController();
  final List<GlobalKey> _sectionKeys = List.generate(6, (_) => GlobalKey());

  Timer? _draftTimer;
  Timer? _validationTimer;

  bool get _isEditMode => widget.productId != null;
  ProductFormState get _root => _linkedProducts.first;
  ProductFormState get _active => _linkedProducts[_activeIndex.clamp(0, _linkedProducts.length - 1)];

  @override
  void initState() {
    super.initState();
    _step = _isEditMode ? ProductFormStep.details : ProductFormStep.category;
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
    setState(() => _loading = true);
    try {
      await Future.wait([
        _loadCatalogMeta(),
        if (_isEditMode) _loadExistingProduct() else _checkLocalDraft(),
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
    Future<dynamic> safeGet(String path) async {
      try {
        return await ApiClient.instance.dio.get(path);
      } catch (_) {
        return null;
      }
    }

    try {
      final results = await Future.wait([
        safeGet('/admin/variables'),
        safeGet('/admin/attributes'),
        safeGet('/admin/brands'),
      ]);

      final varsRes = results[0];
      if (varsRes != null) {
        final j = ApiClient.unwrapMap(varsRes);
        _variables = ((j['data'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      final attrsRes = results[1];
      if (attrsRes != null) {
        final j = ApiClient.unwrapMap(attrsRes);
        _attributes = ((j['data'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      final brandsRes = results[2];
      if (brandsRes != null) {
        final j = ApiClient.unwrapMap(brandsRes);
        _brands = ((j['data'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
  }

  Future<void> _loadExistingProduct() async {
    try {
      final data = await ProductsRepository.instance.fetchProductById(widget.productId!);
      final list = ProductFormState.listFromProductJson(data);
      if (list.isNotEmpty) {
        _linkedProducts = list;
        _activeIndex = 0;
        _slugManuallyEdited = true;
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
    final target = _active;
    final media = List<MediaItem>.from(target.media);
    final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}-$slotIndex';
    final localItem = MediaItem(
      id: tempId,
      url: '',
      bytes: bytes,
      filename: filename,
      isMain: slotIndex == 0 || media.isEmpty,
      uploading: false,
    );

    while (media.length <= slotIndex) {
      media.add(MediaItem(id: 'pad-${media.length}', url: ''));
    }
    media[slotIndex] = localItem;
    media.removeWhere((m) => m.url.isEmpty && m.bytes == null);
    setState(() => target.media = media);
    _validationNotifier.value = _root.validate(linked: _linkedProducts);
    _scheduleDraftSave();
  }

  Future<void> _bulkUpload(List<({Uint8List bytes, String name})> files) async {
    if (files.isEmpty) return;
    final target = _active;
    final media = List<MediaItem>.from(target.media);

    for (int i = 0; i < files.length; i++) {
      final f = files[i];
      final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}-$i';
      media.add(MediaItem(
        id: tempId,
        url: '',
        bytes: f.bytes,
        filename: f.name,
        isMain: media.isEmpty && i == 0,
        uploading: false,
      ));
    }

    setState(() => target.media = media);
    _validationNotifier.value = _root.validate(linked: _linkedProducts);
    _scheduleDraftSave();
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
      final est = (max * (index / 5)).clamp(0.0, max);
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
        showProductValidationSheet(context, errors);
        return;
      }
    } else if (_root.name.trim().isEmpty || _root.categoryId == null) {
      showAppToast(context, 'Enter a Product Name & Category before saving draft.', isError: true);
      return;
    }

    setState(() => _saving = true);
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
        showAppToast(context, 'Uploading ${pendingJobs.length} photo${pendingJobs.length == 1 ? '' : 's'} to Cloudinary...');
        await Future.wait(pendingJobs.map((job) async {
          try {
            final url = await ProductsRepository.instance.uploadImageBytes(
              job.item.bytes!,
              job.item.filename ?? 'product-${job.index}.jpg',
            );
            job.variant.media[job.index] = job.variant.media[job.index].copyWith(
              url: url,
              uploading: false,
              error: null,
            );
          } catch (e) {
            job.variant.media[job.index] = job.variant.media[job.index].copyWith(
              uploading: false,
              error: e.toString(),
            );
            rethrow;
          }
        }));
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
                    masterAttributes: _attributes,
                    slugManuallyEdited: _slugManuallyEdited,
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
