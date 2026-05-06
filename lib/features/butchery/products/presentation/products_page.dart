import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/product_local_data_source.dart';
import '../data/product_model.dart';
import '../data/product_remote_data_source.dart';
import '../data/product_repository.dart';
import 'product_controller.dart';

class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => ProductController(
        repository: ProductRepository(
          remote: ProductRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: ProductLocalDataSource(),
        ),
      )..load(),
      child: const _ProductsView(),
    );
  }
}

class _ProductsView extends StatefulWidget {
  const _ProductsView();

  @override
  State<_ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends State<_ProductsView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();

    final filtered = controller.products.where((product) {
      final query = search.toLowerCase();

      return product.productId.toLowerCase().contains(query) ||
          product.productName.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query);
    }).toList();

    final categories = controller.products
        .map((p) => p.category.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .length;

    return AppShell(
      child: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: controller.load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeroHeader(
                      refreshing: controller.refreshing,
                      onAdd: () => _showProductForm(context),
                    ),
                    const SizedBox(height: 22),
                    _StatsGrid(
                      totalProducts: controller.products.length,
                      categories: categories,
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _ProductsCard(
                      products: filtered,
                      loading: controller.loading && controller.products.isEmpty,
                      searchChanged: (value) {
                        setState(() => search = value);
                      },
                      onEdit: (product) => _showProductForm(context, product),
                      onUpdatePrice: (product) => _showPriceDialog(context, product),
                      onDelete: (product) => _confirmDelete(context, product),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.saving || controller.actionLoading)
              Container(
                color: Colors.black.withOpacity(.08),
                child: const Center(child: _ActionLoader()),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _run(
      BuildContext context,
      Future<void> Function() action,
      ) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _showProductForm(
      BuildContext context, [
        ProductModel? product,
      ]) async {
    final controller = context.read<ProductController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _ProductFormSheet(product: product),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _showPriceDialog(
      BuildContext context,
      ProductModel product,
      ) async {
    final controller = context.read<ProductController>();
    final priceController = TextEditingController(
      text: product.pricePerUnit.toString(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Update ${product.productName} Price'),
        content: TextField(
          controller: priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Price Per Unit'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final price = double.tryParse(priceController.text.trim()) ?? 0;

    await _run(
      context,
          () => controller.updatePricePerUnit(id: product.id, price: price),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context,
      ProductModel product,
      ) async {
    final controller = context.read<ProductController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Are you sure you want to delete ${product.productName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(LucideIcons.trash2, size: 18),
            label: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _run(context, () => controller.deleteProduct(product.id));
  }
}

class _HeroHeader extends StatelessWidget {
  final bool refreshing;
  final VoidCallback onAdd;

  const _HeroHeader({
    required this.refreshing,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.darkNavy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;

          final title = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                refreshing
                    ? 'Product Management • Syncing...'
                    : 'Product Management',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage butchery products and inventory items',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add Product'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.textDark,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 22), button],
            );
          }

          return Row(children: [Expanded(child: title), button]);
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final int totalProducts;
  final int categories;

  const _StatsGrid({
    required this.totalProducts,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 700;

    return GridView.count(
      crossAxisCount: mobile ? 1 : 2,
      childAspectRatio: mobile ? 2.4 : 3.2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: [
        _StatCard(
          title: 'Total Products',
          value: totalProducts.toString(),
          subtitle: 'Active inventory items',
          icon: LucideIcons.package,
        ),
        _StatCard(
          title: 'Categories',
          value: categories.toString(),
          subtitle: 'Unique product categories',
          icon: LucideIcons.box,
          yellowIcon: true,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final bool yellowIcon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.yellowIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: yellowIcon ? AppColors.softYellow : const Color(0xFFEFF3F7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: yellowIcon ? AppColors.yellow : AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductsCard extends StatelessWidget {
  final List<ProductModel> products;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final ValueChanged<ProductModel> onEdit;
  final ValueChanged<ProductModel> onUpdatePrice;
  final ValueChanged<ProductModel> onDelete;

  const _ProductsCard({
    required this.products,
    required this.loading,
    required this.searchChanged,
    required this.onEdit,
    required this.onUpdatePrice,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 760;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'All Products',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'View and manage all butchery products',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: isMobile ? double.infinity : 300,
                  child: TextField(
                    onChanged: searchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search by product name, ID, or category',
                      isDense: true,
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            )
          else if (products.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No products found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
              Column(
                children: products
                    .map(
                      (product) => _MobileProductTile(
                    product: product,
                    onEdit: () => onEdit(product),
                    onUpdatePrice: () => onUpdatePrice(product),
                    onDelete: () => onDelete(product),
                  ),
                )
                    .toList(),
              )
            else
              _ProductsTable(
                products: products,
                onEdit: onEdit,
                onUpdatePrice: onUpdatePrice,
                onDelete: onDelete,
              ),
        ],
      ),
    );
  }
}

class _ProductsTable extends StatelessWidget {
  final List<ProductModel> products;
  final ValueChanged<ProductModel> onEdit;
  final ValueChanged<ProductModel> onUpdatePrice;
  final ValueChanged<ProductModel> onDelete;

  const _ProductsTable({
    required this.products,
    required this.onEdit,
    required this.onUpdatePrice,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 56,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Product ID')),
          DataColumn(label: Text('Product Name')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Price/Unit')),
          DataColumn(label: Text('Description')),
          DataColumn(label: Text('Actions')),
        ],
        rows: products.map((product) {
          return DataRow(
            cells: [
              DataCell(
                Chip(
                  label: Text(product.productId),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              DataCell(
                Row(
                  children: [
                    const Icon(
                      LucideIcons.box,
                      size: 18,
                      color: AppColors.yellow,
                    ),
                    const SizedBox(width: 8),
                    Text(product.productName),
                  ],
                ),
              ),
              DataCell(
                Chip(
                  label: Text(_displayDash(product.category)),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              DataCell(Text(money.format(product.pricePerUnit))),
              DataCell(Text(_displayDash(product.description))),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(product),
                    ),
                    IconButton(
                      tooltip: 'Update Price',
                      icon: const Icon(LucideIcons.dollarSign, size: 18),
                      onPressed: () => onUpdatePrice(product),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: AppColors.red,
                      ),
                      onPressed: () => onDelete(product),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MobileProductTile extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onUpdatePrice;
  final VoidCallback onDelete;

  const _MobileProductTile({
    required this.product,
    required this.onEdit,
    required this.onUpdatePrice,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(LucideIcons.box, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  product.productName,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.pencil, size: 18),
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(
                  LucideIcons.trash2,
                  color: AppColors.red,
                  size: 18,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Product ID', product.productId),
          _InfoLine('Category', _displayDash(product.category)),
          _InfoLine('Price/Unit', money.format(product.pricePerUnit)),
          _InfoLine('Description', _displayDash(product.description)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onUpdatePrice,
              icon: const Icon(LucideIcons.dollarSign, size: 16),
              label: const Text('Update Price'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductFormSheet extends StatefulWidget {
  final ProductModel? product;

  const _ProductFormSheet({
    this.product,
  });

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController categoryController;
  late final TextEditingController descriptionController;
  late final TextEditingController priceController;
  late final TextEditingController stockController;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    nameController = TextEditingController(text: product?.productName ?? '');
    categoryController = TextEditingController(text: product?.category ?? '');
    descriptionController = TextEditingController(text: product?.description ?? '');
    priceController = TextEditingController(text: product?.pricePerUnit.toString() ?? '');
    stockController = TextEditingController(
      text: product?.currentInStockInUnit.toString() ?? '0',
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockController.dispose();
    super.dispose();
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final product = ProductModel(
      id: widget.product?.id ?? 0,
      productId: widget.product?.productId ?? '',
      productName: nameController.text.trim(),
      category: categoryController.text.trim(),
      description: descriptionController.text.trim(),
      pricePerUnit: _toDouble(priceController),
      currentInStockInUnit: _toDouble(stockController),
      createdAt: widget.product?.createdAt,
      updatedAt: widget.product?.updatedAt,
    );

    try {
      final controller = context.read<ProductController>();

      if (widget.product == null) {
        await controller.createProduct(product);
      } else {
        await controller.updateProduct(product);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.product != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .92,
        ),
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      editing ? 'Edit Product' : 'Add Product',
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(LucideIcons.x),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _FormField(
                  controller: nameController,
                  label: 'Product Name',
                  requiredField: true,
                ),
                _FormField(
                  controller: categoryController,
                  label: 'Category',
                  requiredField: true,
                ),
                _FormField(
                  controller: descriptionController,
                  label: 'Description',
                  maxLines: 3,
                ),
                _FormField(
                  controller: priceController,
                  label: 'Price Per Unit',
                  number: true,
                  requiredField: true,
                ),
                if (!editing)
                  _FormField(
                    controller: stockController,
                    label: 'Current Stock In Unit',
                    number: true,
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: saving ? null : _save,
                    icon: saving
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(LucideIcons.save),
                    label: Text(saving ? 'Saving...' : 'Save Product'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkNavy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool number;
  final bool requiredField;
  final int maxLines;

  const _FormField({
    required this.controller,
    required this.label,
    this.number = false,
    this.requiredField = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        validator: requiredField
            ? (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }
          return null;
        }
            : null,
        decoration: _inputDecoration(label),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softYellow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: const Row(
        children: [
          Icon(LucideIcons.wifiOff, color: AppColors.navy),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You are viewing saved products. Online refresh is unavailable.',
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE7E7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertTriangle, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionLoader extends StatelessWidget {
  const _ActionLoader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          SizedBox(width: 14),
          Text(
            'Please wait...',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  );
}

String _displayDash(String value) {
  return value.trim().isEmpty ? '-' : value;
}