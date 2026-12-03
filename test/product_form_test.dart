import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_admin/core/theme/app_theme.dart';
import 'package:new_admin/features/products/form/category_wizard_step.dart';
import 'package:new_admin/features/products/form/description_shipping_policies_sections.dart';
import 'package:new_admin/features/products/form/image_compression_service.dart';
import 'package:new_admin/features/products/form/photo_studio_step.dart';
import 'package:new_admin/features/products/form/product_form_state.dart';
import 'package:new_admin/features/products/form/product_meta_helpers.dart';
import 'package:new_admin/features/products/form/sections/basic_details_section.dart';
import 'package:new_admin/features/products/form/sections/media_slots_section.dart';
import 'package:new_admin/features/products/form/sections/shipping_dimensions_section.dart';
import 'package:new_admin/features/products/form/single_product_size_section.dart';
import 'package:new_admin/features/products/form/widgets/owner_profit_desk.dart';
import 'package:new_admin/features/products/form/widgets/rich_text_toolbar.dart';
import 'package:new_admin/features/products/form/widgets/storefront_live_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ProductFormState parity helpers', () {
    test('hydrates multi-colour product JSON and builds multi-variant payload', () {
      final apiJson = <String, dynamic>{
        'id': 42,
        'name': 'Royal Cotton Kurta',
        'slug': 'royal-cotton-kurta',
        'categoryId': 3,
        'brand': 'Ma Baba Signature',
        'status': 'active',
        'mrp': 1499,
        'price': 999,
        'variants': [
          {
            'sku': 'MBS-KUR-BLK',
            'price': 999,
            'mrp': 1499,
            'stock': 20,
            'attributes': {'Colour': 'Black'},
            'images': ['https://example.com/black-1.jpg'],
            'sizes': [
              {'size': 'M', 'sku': 'MBS-KUR-BLK-M', 'stock': 10, 'price': 999, 'mrp': 1499},
              {'size': 'L', 'sku': 'MBS-KUR-BLK-L', 'stock': 10, 'price': 999, 'mrp': 1499},
            ],
          },
          {
            'sku': 'MBS-KUR-MAR',
            'price': 1049,
            'mrp': 1499,
            'stock': 15,
            'attributes': {'Colour': 'Maroon'},
            'images': ['https://example.com/maroon-1.jpg'],
            'sizes': [
              {'size': 'M', 'sku': 'MBS-KUR-MAR-M', 'stock': 15, 'price': 1049, 'mrp': 1499},
            ],
          },
        ],
        'filters': {'fabric': 'Pure Cotton', 'fit': 'Regular Fit'},
        'shipping': {'weight': 0.4, 'length': 30, 'width': 22, 'height': 4, 'isFreeDelivery': true},
        'policies': {'warrantyPeriod': 'No Warranty', 'returnPolicy': '7 Days Return & Exchange'},
      };

      final linked = ProductFormState.listFromProductJson(apiJson);
      expect(linked.length, 2);
      expect(linked[0].singleProductColour, 'Black');
      expect(linked[0].singleProductSizes.length, 2);
      expect(linked[1].singleProductColour, 'Maroon');
      expect(linked[1].singleProductSizes.first.price, '1049');

      final payload = ProductFormState.buildApiPayload(root: linked[0], linkedVariants: linked);
      expect(payload['isVariableProduct'], true);
      expect(payload['pricingMode'], 'variant_price');
      expect(payload['price'], 999.0);
      expect(payload['stock'], 35);
      expect(payload['lowStockThreshold'], 5);
      expect((payload['variants'] as List).length, 2);
      expect((payload['filters'] as Map)['fabric'], 'Pure Cotton');

      final simple = ProductFormState(
        name: 'Pure Silk Pocket Square',
        categoryId: 5,
        mrp: '799',
        price: '499',
        stock: '12',
        lowStockAlert: '4',
      );
      final simplePayload = ProductFormState.buildApiPayload(root: simple, linkedVariants: [simple]);
      expect(simplePayload['isVariableProduct'], false);
      expect(simplePayload['lowStockThreshold'], 4);
      expect(simplePayload['lowStockAlert'], 4);
    });

    test('validates required product fields, MRP vs Price, size rows & duplicate SKUs', () {
      final form = ProductFormState();
      final errs = form.validate(linked: [form]);
      expect(errs.length, 4);
      expect(ProductFormState.firstErrorSectionIndex(errs), 0);

      form.name = 'Test Shirt';
      form.categoryId = 3;
      form.media = [const MediaItem(id: '1', url: 'https://example.com/front.jpg', isMain: true)];
      form.mrp = '500';
      form.price = '799';
      final mrpErrs = form.validate(linked: [form]);
      expect(mrpErrs, isNotEmpty);
      expect(ProductFormState.firstErrorSectionIndex(mrpErrs), 1);

      form.mrp = '999';
      form.singleProductSizes = [
        SingleProductSizeRow(size: 'M', sku: 'SKU-1', price: '799', mrp: '999', stock: '5'),
        SingleProductSizeRow(size: 'L', sku: 'SKU-1', price: '', mrp: '999', stock: '5'),
      ];
      final sizeErrs = form.validate(linked: [form]);
      expect(sizeErrs.any((e) => e.contains('size(s): L')), true);
      expect(sizeErrs.any((e) => e.contains('Duplicate SKU')), true);

      form.singleProductSizes[1].sku = 'SKU-2';
      form.singleProductSizes[1].price = '799';
      expect(form.validate(linked: [form]), isEmpty);
    });

    test('computeCategoryMeasurementColumns prioritizes category-assigned measurement attributes', () {
      final cols = computeCategoryMeasurementColumns(
        categories: const [
          {
            'id': 10,
            'name': 'Kurtas',
            'attributeIds': [1, 2],
          },
        ],
        attributes: const [
          {'id': 1, 'name': 'Fabric', 'slug': 'fabric', 'isMeasurement': false},
          {'id': 2, 'name': 'Kurta Length (in)', 'slug': 'kurta-length', 'isMeasurement': true},
        ],
        categoryId: 10,
        preset: GarmentPresetType.kurta,
      );
      expect(cols, ['Kurta Length (in)']);
    });
  });

  testWidgets('CategoryWizardStep renders 3 levels and emits leaf selection without overflow', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final cats = <Map<String, dynamic>>[
      {'id': 1, 'name': 'Men', 'parentId': null, 'level': 1},
      {'id': 2, 'name': 'Topwear', 'parentId': 1, 'level': 2},
      {'id': 3, 'name': 'T-Shirts', 'parentId': 2, 'level': 3},
    ];

    int? selectedId;
    GarmentPresetType? selectedPreset;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: CategoryWizardStep(
            categories: cats,
            onSelectCategory: (id, preset, _) {
              selectedId = id;
              selectedPreset = preset;
            },
            onCancel: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 3 — Select Product Category'), findsOneWidget);
    await tester.tap(find.text('T-Shirts').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Photos (Step 2)'));
    await tester.pumpAndSettle();

    expect(selectedId, 3);
    expect(selectedPreset, GarmentPresetType.shirt);
  });

  testWidgets('SizePricing and Description sections render cleanly on desktop and mobile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final form = ProductFormState(
      name: 'Cotton Kurta',
      singleProductColour: 'Navy Blue',
      singleProductSizes: [
        SingleProductSizeRow(size: 'M', sku: 'MBS-M', mrp: '1499', price: '999', stock: '20'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SingleProductColourPicker(
                  value: form.singleProductColour,
                  masterColours: const [
                    {'value': 'Navy Blue', 'colorHex': '#1E3A8A'},
                  ],
                  onChanged: (_) {},
                ),
                const SizedBox(height: 16),
                SingleProductSizeSection(
                  form: form,
                  availableSizes: const ['S', 'M', 'L'],
                  measurementColumns: measurementColumnsForPreset(GarmentPresetType.kurta),
                  onChanged: () {},
                ),
                const SizedBox(height: 16),
                DescriptionAndSpecsSection(
                  form: form,
                  preset: GarmentPresetType.kurta,
                  masterAttributes: const [],
                  onChanged: () {},
                ),
                const SizedBox(height: 16),
                ShippingSection(form: form, onChanged: () {}),
                const SizedBox(height: 16),
                PoliciesSection(form: form, onChanged: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Apply to All Sizes'), findsOneWidget);
    expect(find.text('Wash & Care Instructions'), findsOneWidget);
    expect(find.text('Warranty Coverage'), findsOneWidget);
  });

  testWidgets('PhotoStudioStep shows Ready badge on local photo selection and allows Continue without uploading yet', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final validPng = Uint8List.fromList([
      137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
      0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0,
      11, 73, 68, 65, 84, 120, 156, 99, 96, 0, 2, 0, 0, 5, 0, 1, 13, 10,
      45, 180, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
    ]);

    bool continued = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: PhotoStudioStep(
            categoryBreadcrumb: 'Men > Topwear > T-Shirts',
            media: [
              MediaItem(
                id: 'local-1',
                url: '',
                bytes: validPng,
                filename: 'front.png',
                isMain: true,
                uploading: false,
              ),
            ],
            onUploadToSlot: (_, __, ___) async {},
            onBulkUpload: (_) async {},
            onSetMain: (_) {},
            onRemove: (_) {},
            onBack: () {},
            onCancel: () {},
            onContinue: () => continued = true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Ready'), findsOneWidget);
    await tester.tap(find.text('Continue to Product Details (Step 3)'));
    await tester.pump();
    expect(continued, true);
  });

  testWidgets('SingleProductColourPicker deduplicates repeated yellow entries without crashing', (tester) async {
    String selected = 'yellow';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleProductColourPicker(
              value: selected,
              masterColours: const [
                {'id': 26, 'label': 'yellow', 'value': 'yellow', 'colorHex': null},
                {'id': 67, 'label': 'yellow', 'value': 'yellow', 'colorHex': '#FACC15'},
                {'id': 68, 'label': 'Black', 'value': 'black', 'colorHex': '#111827'},
              ],
              onChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Selected: yellow'), findsOneWidget);
  });

  testWidgets('SingleProductSizeSection shows left/right scroll controls and scrolls horizontally when overflowing', (tester) async {
    tester.view.physicalSize = const Size(640, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final form = ProductFormState(name: 'Shirt', brand: 'Ma Baba');
    form.singleProductSizes.add(SingleProductSizeRow(size: 'M', sku: 'MB-M', price: '599', stock: '10'));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SingleProductSizeSection(
              form: form,
              availableSizes: const ['XS', 'S', 'M', 'L'],
              measurementColumns: const ['Chest (in)', 'Shoulder (in)', 'Length (in)', 'Sleeve (in)'],
              onChanged: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('ImageCompressionService classifies 3:4 portrait aspect ratio accurately', () async {
    expect(ImageCompressionService.classifyAspectRatio(1200, 1600), '3:4 ✓');
    expect(ImageCompressionService.classifyAspectRatio(1000, 1250), '4:5 ✓');
    expect(ImageCompressionService.classifyAspectRatio(1600, 900), 'Landscape');

    expect(
      () => ImageCompressionService.process(Uint8List(10), 'photo.cr2'),
      throwsFormatException,
    );
  });

  testWidgets('RichTextEditorBox wraps selection in HTML tags and toggles Preview', (tester) async {
    final ctrl = TextEditingController(text: 'Soft Cotton');
    String latest = '';
    ctrl.selection = const TextSelection(baseOffset: 0, extentOffset: 4);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: RichTextEditorBox(
              controller: ctrl,
              onChanged: (v) => latest = v,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Bold (<b>)'));
    await tester.pump();
    expect(ctrl.text, '<b>Soft</b> Cotton');
    expect(latest, '<b>Soft</b> Cotton');

    await tester.tap(find.text('Preview'));
    await tester.pump();
    expect(find.text('Edit HTML'), findsOneWidget);
    ctrl.dispose();
  });

  testWidgets('OwnerProfitDesk & StorefrontLivePreview render calculations and storefront card', (tester) async {
    final form = ProductFormState(
      name: 'Royal Indigo Kurta',
      brand: 'Ma Baba Signature',
      isFreeDelivery: true,
    );
    form.singleProductColour = 'Indigo';
    form.singleProductSizes.add(
      SingleProductSizeRow(size: 'M', sku: 'MB-M', mrp: '1999', price: '999', costPrice: '400', stock: '10'),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                OwnerProfitDesk(active: form),
                const SizedBox(height: 16),
                StorefrontLivePreview(
                  root: form,
                  active: form,
                  categoryBreadcrumb: 'Men > Ethnic > Kurtas',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Owner Profit & Investment Desk'), findsOneWidget);
    expect(find.text('High Margin'), findsOneWidget);
    expect(find.text('Storefront Live Preview'), findsOneWidget);
    expect(find.text('Royal Indigo Kurta'), findsOneWidget);
    expect(find.text('50% OFF'), findsOneWidget);
    expect(find.text('Free Delivery Eligible'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PoliciesSection and ShippingSection keep Free Delivery badge synced and render Trust Bar Preview', (tester) async {
    final form = ProductFormState();
    expect(form.serviceBadges, ['Easy Exchange', 'Cash on Delivery', '100% Original Product']);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ShippingSection(form: form, onChanged: () {}),
                const SizedBox(height: 12),
                PoliciesSection(form: form, onChanged: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('STOREFRONT TRUST BAR PREVIEW'), findsOneWidget);
    await tester.tap(find.text('Free Delivery Eligible').first);
    await tester.pumpAndSettle();
    expect(form.isFreeDelivery, isTrue);
    expect(form.serviceBadges.contains('Free Delivery'), isTrue);

    await tester.enterText(find.widgetWithText(TextField, 'Add custom badge (e.g. Express 24h Dispatch, Handcrafted Jaipur)...'), 'Gift Wrapped');
    await tester.tap(find.text('Add Badge'));
    await tester.pumpAndSettle();
    expect(form.serviceBadges.contains('Gift Wrapped'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Basic, Media, Description & Shipping sections render New Arrival, Video URL, Tags & Package Type', (tester) async {
    final form = ProductFormState(name: 'Linen Shirt', brand: 'Ma Baba Signature');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                BasicDetailsSection(
                  root: form,
                  active: form,
                  categoryBreadcrumb: 'Men > Shirts',
                  brandNames: const ['Ma Baba Signature'],
                  masterColours: const [],
                  slugManuallyEdited: false,
                  onSlugManualChanged: (_) {},
                  onChangeCategory: () {},
                  onAddBrand: () {},
                  onColourOrBrandChanged: () {},
                  onFieldChanged: () {},
                ),
                const SizedBox(height: 12),
                MediaSlotsSection(
                  active: form,
                  onUploadToSlot: (_, __, ___) async {},
                  onSetMain: (_) {},
                  onRemove: (_) {},
                ),
                const SizedBox(height: 12),
                ShippingSection(form: form, onChanged: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Show "NEW" Arrival Badge on Storefront'), findsOneWidget);
    expect(find.text('Product Video URL (Optional)'), findsOneWidget);
    expect(find.text('Package Type'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
