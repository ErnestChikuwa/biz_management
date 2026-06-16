import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/vehicle_local_data_source.dart';
import '../data/vehicle_model.dart';
import '../data/vehicle_remote_data_source.dart';
import '../data/vehicle_repository.dart';
import 'vehicle_controller.dart';

class VehiclesPage extends StatelessWidget {
  const VehiclesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => VehicleController(
        repository: VehicleRepository(
          remote: VehicleRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: VehicleLocalDataSource(),
        ),
      )..load(),
      child: const _VehiclesView(),
    );
  }
}

class _VehiclesView extends StatefulWidget {
  const _VehiclesView();

  @override
  State<_VehiclesView> createState() => _VehiclesViewState();
}

class _VehiclesViewState extends State<_VehiclesView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<VehicleController>();

    final filteredVehicles = controller.vehicles.where((vehicle) {
      final query = search.toLowerCase();

      return vehicle.name.toLowerCase().contains(query) ||
          vehicle.numberPlate.toLowerCase().contains(query) ||
          vehicle.model.toLowerCase().contains(query) ||
          vehicle.make.toLowerCase().contains(query);
    }).toList();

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
                      onDownloadPdf: () => _downloadReport(context, pdf: true),
                      onDownloadExcel: () =>
                          _downloadReport(context, pdf: false),
                      onAdd: () => _showVehicleForm(context),
                    ),

                    const SizedBox(height: 22),

                    if (controller.showingCachedData) const _OfflineBanner(),

                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],

                    _VehiclesCard(
                      vehicles: filteredVehicles,
                      loading:
                          controller.loading && controller.vehicles.isEmpty,
                      searchChanged: (value) {
                        setState(() => search = value);
                      },
                      onEdit: (vehicle) => _showVehicleForm(context, vehicle),
                      onDelete: (vehicle) => _confirmDelete(context, vehicle),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.actionLoading)
              Container(
                color: Colors.black.withValues(alpha: .08),
                child: const Center(child: _ActionLoader()),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadReport(
    BuildContext context, {
    required bool pdf,
  }) async {
    final controller = context.read<VehicleController>();

    try {
      if (pdf) {
        await controller.downloadAssetRegisterPdf();
      } else {
        await controller.downloadAssetRegisterExcel();
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report downloaded successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showVehicleForm(
    BuildContext context, [
    VehicleModel? vehicle,
  ]) async {
    final controller = context.read<VehicleController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _VehicleFormSheet(vehicle: vehicle),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    VehicleModel vehicle,
  ) async {
    final controller = context.read<VehicleController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete vehicle?'),
        content: Text('Are you sure you want to delete ${vehicle.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await controller.deleteVehicle(vehicle.id);
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

class _HeroHeader extends StatelessWidget {
  final bool refreshing;
  final VoidCallback onDownloadPdf;
  final VoidCallback onDownloadExcel;
  final VoidCallback onAdd;

  const _HeroHeader({
    required this.refreshing,
    required this.onDownloadPdf,
    required this.onDownloadExcel,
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
              Row(
                children: [
                  const Icon(
                    LucideIcons.car,
                    color: AppColors.yellow,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      refreshing
                          ? 'Fleet Vehicles • Syncing...'
                          : 'Fleet Vehicles',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage your vehicle fleet and asset register',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final actions = Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeaderButton(
                icon: LucideIcons.fileDown,
                label: 'PDF Report',
                onTap: onDownloadPdf,
              ),
              _HeaderButton(
                icon: LucideIcons.fileSpreadsheet,
                label: 'Excel Report',
                onTap: onDownloadExcel,
              ),
              _HeaderButton(
                icon: LucideIcons.plus,
                label: 'Add Vehicle',
                onTap: onAdd,
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 22), actions],
            );
          }

          return Row(
            children: [
              Expanded(child: title),
              actions,
            ],
          );
        },
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeaderButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.yellow,
        foregroundColor: AppColors.textDark,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _VehiclesCard extends StatelessWidget {
  final List<VehicleModel> vehicles;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final ValueChanged<VehicleModel> onEdit;
  final ValueChanged<VehicleModel> onDelete;

  const _VehiclesCard({
    required this.vehicles,
    required this.loading,
    required this.searchChanged,
    required this.onEdit,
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
            child: Row(
              children: [
                const Icon(LucideIcons.car, color: AppColors.yellow),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Active Fleet',
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                SizedBox(
                  width: isMobile ? 140 : 260,
                  child: TextField(
                    onChanged: searchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search...',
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
          else if (vehicles.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No vehicles found.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
            Column(
              children: vehicles
                  .map(
                    (vehicle) => _MobileVehicleTile(
                      vehicle: vehicle,
                      onEdit: () => onEdit(vehicle),
                      onDelete: () => onDelete(vehicle),
                    ),
                  )
                  .toList(),
            )
          else
            _VehiclesTable(
              vehicles: vehicles,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }
}

class _VehiclesTable extends StatelessWidget {
  final List<VehicleModel> vehicles;
  final ValueChanged<VehicleModel> onEdit;
  final ValueChanged<VehicleModel> onDelete;

  const _VehiclesTable({
    required this.vehicles,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 34,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Vehicle')),
          DataColumn(label: Text('Number Plate')),
          DataColumn(label: Text('Model/Make')),
          DataColumn(label: Text('Purchase Price')),
          DataColumn(label: Text('Daily Income')),
          DataColumn(label: Text('Purchase Date')),
          DataColumn(label: Text('Actions')),
        ],
        rows: vehicles.map((vehicle) {
          return DataRow(
            cells: [
              DataCell(Text(vehicle.name)),
              DataCell(
                Chip(
                  label: Text(vehicle.numberPlate),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              DataCell(Text('${vehicle.model} (${vehicle.make})')),
              DataCell(Text(money.format(vehicle.purchasePrice))),
              DataCell(Text(money.format(vehicle.expectedIncomePerDay))),
              DataCell(
                Text(DateFormat('dd/MM/yyyy').format(vehicle.dateOfPurchase)),
              ),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(vehicle),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: AppColors.red,
                      ),
                      onPressed: () => onDelete(vehicle),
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

class _MobileVehicleTile extends StatelessWidget {
  final VehicleModel vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileVehicleTile({
    required this.vehicle,
    required this.onEdit,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.car, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  vehicle.name,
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
                  size: 18,
                  color: AppColors.red,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Plate', vehicle.numberPlate),
          _InfoLine('Model/Make', '${vehicle.model} (${vehicle.make})'),
          _InfoLine('Purchase', money.format(vehicle.purchasePrice)),
          _InfoLine('Daily Income', money.format(vehicle.expectedIncomePerDay)),
        ],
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
      padding: const EdgeInsets.only(top: 6),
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
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleFormSheet extends StatefulWidget {
  final VehicleModel? vehicle;

  const _VehicleFormSheet({this.vehicle});

  @override
  State<_VehicleFormSheet> createState() => _VehicleFormSheetState();
}

class _VehicleFormSheetState extends State<_VehicleFormSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController modelController;
  late final TextEditingController makeController;
  late final TextEditingController fuelController;
  late final TextEditingController purchasePriceController;
  late final TextEditingController mileageController;
  late final TextEditingController depreciationController;
  late final TextEditingController plateController;
  late final TextEditingController customDepreciationController;
  late final TextEditingController incomeController;

  DateTime dateOfPurchase = DateTime.now();
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final v = widget.vehicle;

    nameController = TextEditingController(text: v?.name ?? '');
    modelController = TextEditingController(text: v?.model ?? '');
    makeController = TextEditingController(text: v?.make ?? '');
    fuelController = TextEditingController(
      text: v?.fuelConsumption.toString() ?? '',
    );
    purchasePriceController = TextEditingController(
      text: v?.purchasePrice.toString() ?? '',
    );
    mileageController = TextEditingController(
      text: v?.milageUponPurchase.toString() ?? '',
    );
    depreciationController = TextEditingController(
      text: v?.depreciationRate.toString() ?? '',
    );
    plateController = TextEditingController(text: v?.numberPlate ?? '');
    customDepreciationController = TextEditingController(
      text: v?.customDepreciationAmount.toString() ?? '',
    );
    incomeController = TextEditingController(
      text: v?.expectedIncomePerDay.toString() ?? '',
    );

    dateOfPurchase = v?.dateOfPurchase ?? DateTime.now();
  }

  @override
  void dispose() {
    nameController.dispose();
    modelController.dispose();
    makeController.dispose();
    fuelController.dispose();
    purchasePriceController.dispose();
    mileageController.dispose();
    depreciationController.dispose();
    plateController.dispose();
    customDepreciationController.dispose();
    incomeController.dispose();
    super.dispose();
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final vehicle = VehicleModel(
      id: widget.vehicle?.id ?? 0,
      name: nameController.text.trim(),
      model: modelController.text.trim(),
      make: makeController.text.trim(),
      fuelConsumption: _toDouble(fuelController),
      dateOfPurchase: dateOfPurchase,
      purchasePrice: _toDouble(purchasePriceController),
      milageUponPurchase: int.tryParse(mileageController.text.trim()) ?? 0,
      depreciationRate: _toDouble(depreciationController),
      numberPlate: plateController.text.trim(),
      customDepreciationAmount: _toDouble(customDepreciationController),
      expectedIncomePerDay: _toDouble(incomeController),
      createdAt: widget.vehicle?.createdAt,
    );

    try {
      final controller = context.read<VehicleController>();

      if (widget.vehicle == null) {
        await controller.addVehicle(vehicle);
      } else {
        await controller.updateVehicle(vehicle);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      widget.vehicle == null ? 'Add Vehicle' : 'Edit Vehicle',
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
                  label: 'Vehicle Name',
                  requiredField: true,
                ),
                _FormField(
                  controller: plateController,
                  label: 'Number Plate',
                  requiredField: true,
                ),
                _FormField(
                  controller: modelController,
                  label: 'Model',
                  requiredField: true,
                ),
                _FormField(
                  controller: makeController,
                  label: 'Make',
                  requiredField: true,
                ),

                _DatePickerTile(
                  date: dateOfPurchase,
                  onPick: (date) {
                    setState(() => dateOfPurchase = date);
                  },
                ),

                _FormField(
                  controller: purchasePriceController,
                  label: 'Purchase Price',
                  number: true,
                ),
                _FormField(
                  controller: incomeController,
                  label: 'Expected Income Per Day',
                  number: true,
                ),
                _FormField(
                  controller: fuelController,
                  label: 'Fuel Consumption',
                  number: true,
                ),
                _FormField(
                  controller: mileageController,
                  label: 'Mileage Upon Purchase',
                  number: true,
                ),
                _FormField(
                  controller: depreciationController,
                  label: 'Depreciation Rate',
                  number: true,
                ),
                _FormField(
                  controller: customDepreciationController,
                  label: 'Custom Depreciation Amount',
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
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.save),
                    label: Text(saving ? 'Saving...' : 'Save Vehicle'),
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

  const _FormField({
    required this.controller,
    required this.label,
    this.number = false,
    this.requiredField = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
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
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onPick;

  const _DatePickerTile({required this.date, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: date,
            firstDate: DateTime(1990),
            lastDate: DateTime(2100),
          );

          if (picked != null) {
            onPick(picked);
          }
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Date of Purchase',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(DateFormat('dd/MM/yyyy').format(date)),
        ),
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
              'You are viewing saved vehicles. Online refresh is unavailable.',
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

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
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
