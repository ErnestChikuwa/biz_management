import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../../../users_departments/users/data/user_local_data_source.dart';
import '../../../users_departments/users/data/user_model.dart';
import '../../../users_departments/users/data/user_remote_data_source.dart';
import '../../../users_departments/users/data/user_repository.dart';
import '../../vehicles/data/vehicle_local_data_source.dart';
import '../../vehicles/data/vehicle_model.dart';
import '../../vehicles/data/vehicle_remote_data_source.dart';
import '../../vehicles/data/vehicle_repository.dart';
import '../data/driver_local_data_source.dart';
import '../data/driver_model.dart';
import '../data/driver_remote_data_source.dart';
import '../data/driver_repository.dart';
import 'driver_controller.dart';

class DriversPage extends StatelessWidget {
  const DriversPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => DriverController(
        repository: DriverRepository(
          remote: DriverRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: DriverLocalDataSource(),
        ),
      )..load(),
      child: const _DriversView(),
    );
  }
}

class _DriversView extends StatefulWidget {
  const _DriversView();

  @override
  State<_DriversView> createState() => _DriversViewState();
}

class _DriversViewState extends State<_DriversView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DriverController>();

    final filtered = controller.drivers.where((driver) {
      final query = search.toLowerCase();

      return driver.fullName.toLowerCase().contains(query) ||
          driver.userPhone.toLowerCase().contains(query) ||
          driver.vehicleName.toLowerCase().contains(query) ||
          driver.vehicleNumberPlate.toLowerCase().contains(query) ||
          driver.status.toLowerCase().contains(query);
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
                  children: [
                    _HeroHeader(
                      refreshing: controller.refreshing,
                      onAdd: () => _showDriverForm(context),
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _DriversCard(
                      drivers: filtered,
                      loading: controller.loading && controller.drivers.isEmpty,
                      searchChanged: (value) {
                        setState(() => search = value);
                      },
                      onEdit: (driver) => _showDriverForm(context, driver),
                      onSuspend: (driver) => _run(
                        context,
                            () => controller.suspendDriver(driver.id),
                      ),
                      onEndSuspension: (driver) => _run(
                        context,
                            () => controller.endSuspension(driver.id),
                      ),
                      onUnemploy: (driver) => _run(
                        context,
                            () => controller.unemployDriver(driver.id),
                      ),
                      onDelete: (driver) => _confirmDelete(context, driver),
                      onSwitchVehicle: (driver) =>
                          _showSwitchVehicleSheet(context, driver),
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

  Future<void> _showDriverForm(BuildContext context, [DriverModel? driver]) async {
    final controller = context.read<DriverController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _DriverFormSheet(driver: driver),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _showSwitchVehicleSheet(
      BuildContext context,
      DriverModel driver,
      ) async {
    final controller = context.read<DriverController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _SwitchVehicleSheet(driver: driver),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDelete(BuildContext context, DriverModel driver) async {
    final controller = context.read<DriverController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete driver?'),
        content: Text('Are you sure you want to delete ${driver.fullName}?'),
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

    await _run(context, () => controller.deleteDriver(driver.id));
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
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;

          final title = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                refreshing ? 'Driver Management • Syncing...' : 'Driver Management',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage drivers and vehicle assignments',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add Driver'),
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

class _DriversCard extends StatelessWidget {
  final List<DriverModel> drivers;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final ValueChanged<DriverModel> onEdit;
  final ValueChanged<DriverModel> onSuspend;
  final ValueChanged<DriverModel> onEndSuspension;
  final ValueChanged<DriverModel> onUnemploy;
  final ValueChanged<DriverModel> onDelete;
  final ValueChanged<DriverModel> onSwitchVehicle;

  const _DriversCard({
    required this.drivers,
    required this.loading,
    required this.searchChanged,
    required this.onEdit,
    required this.onSuspend,
    required this.onEndSuspension,
    required this.onUnemploy,
    required this.onDelete,
    required this.onSwitchVehicle,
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
                  'All Drivers',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'View and manage driver assignments and status',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: isMobile ? double.infinity : 280,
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
          else if (drivers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No drivers found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
              Column(
                children: drivers
                    .map(
                      (driver) => _MobileDriverTile(
                    driver: driver,
                    onEdit: () => onEdit(driver),
                    onSuspend: () => onSuspend(driver),
                    onEndSuspension: () => onEndSuspension(driver),
                    onUnemploy: () => onUnemploy(driver),
                    onDelete: () => onDelete(driver),
                    onSwitchVehicle: () => onSwitchVehicle(driver),
                  ),
                )
                    .toList(),
              )
            else
              _DriversTable(
                drivers: drivers,
                onEdit: onEdit,
                onSuspend: onSuspend,
                onEndSuspension: onEndSuspension,
                onUnemploy: onUnemploy,
                onDelete: onDelete,
                onSwitchVehicle: onSwitchVehicle,
              ),
        ],
      ),
    );
  }
}

class _DriversTable extends StatelessWidget {
  final List<DriverModel> drivers;
  final ValueChanged<DriverModel> onEdit;
  final ValueChanged<DriverModel> onSuspend;
  final ValueChanged<DriverModel> onEndSuspension;
  final ValueChanged<DriverModel> onUnemploy;
  final ValueChanged<DriverModel> onDelete;
  final ValueChanged<DriverModel> onSwitchVehicle;

  const _DriversTable({
    required this.drivers,
    required this.onEdit,
    required this.onSuspend,
    required this.onEndSuspension,
    required this.onUnemploy,
    required this.onDelete,
    required this.onSwitchVehicle,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 30,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Driver Name')),
          DataColumn(label: Text('Phone')),
          DataColumn(label: Text('Vehicle')),
          DataColumn(label: Text('Number Plate')),
          DataColumn(label: Text('License Date')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Actions')),
        ],
        rows: drivers.map((driver) {
          return DataRow(
            cells: [
              DataCell(Text(driver.fullName)),
              DataCell(Text(driver.userPhone)),
              DataCell(Text(driver.vehicleName)),
              DataCell(
                Chip(
                  label: Text(driver.vehicleNumberPlate),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              DataCell(Text(_formatDate(driver.dateOfLicenseIssue))),
              DataCell(_StatusChip(status: driver.status)),
              DataCell(
                Wrap(
                  spacing: 6,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(driver),
                    ),
                    IconButton(
                      tooltip: 'Switch Vehicle',
                      icon: const Icon(LucideIcons.repeat2, size: 18),
                      onPressed: () => onSwitchVehicle(driver),
                    ),
                    if (driver.status.toLowerCase() == 'suspended')
                      OutlinedButton(
                        onPressed: () => onEndSuspension(driver),
                        child: const Text('Unsuspend'),
                      )
                    else
                      OutlinedButton(
                        onPressed: () => onSuspend(driver),
                        child: const Text('Suspend'),
                      ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => onUnemploy(driver),
                      child: const Text('Unemploy'),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: AppColors.red,
                      ),
                      onPressed: () => onDelete(driver),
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

class _MobileDriverTile extends StatelessWidget {
  final DriverModel driver;
  final VoidCallback onEdit;
  final VoidCallback onSuspend;
  final VoidCallback onEndSuspension;
  final VoidCallback onUnemploy;
  final VoidCallback onDelete;
  final VoidCallback onSwitchVehicle;

  const _MobileDriverTile({
    required this.driver,
    required this.onEdit,
    required this.onSuspend,
    required this.onEndSuspension,
    required this.onUnemploy,
    required this.onDelete,
    required this.onSwitchVehicle,
  });

  @override
  Widget build(BuildContext context) {
    final suspended = driver.status.toLowerCase() == 'suspended';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(LucideIcons.user, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  driver.fullName,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _StatusChip(status: driver.status),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Phone', driver.userPhone),
          _InfoLine('Vehicle', driver.vehicleName),
          _InfoLine('Plate', driver.vehicleNumberPlate),
          _InfoLine('License Date', _formatDate(driver.dateOfLicenseIssue)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(LucideIcons.pencil, size: 16),
                label: const Text('Edit'),
              ),
              OutlinedButton.icon(
                onPressed: onSwitchVehicle,
                icon: const Icon(LucideIcons.repeat2, size: 16),
                label: const Text('Switch'),
              ),
              OutlinedButton(
                onPressed: suspended ? onEndSuspension : onSuspend,
                child: Text(suspended ? 'Activate' : 'Suspend'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: onUnemploy,
                child: const Text('Unemploy'),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(LucideIcons.trash2, color: AppColors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DriverFormSheet extends StatefulWidget {
  final DriverModel? driver;

  const _DriverFormSheet({
    this.driver,
  });

  @override
  State<_DriverFormSheet> createState() => _DriverFormSheetState();
}

class _DriverFormSheetState extends State<_DriverFormSheet> {
  final formKey = GlobalKey<FormState>();

  List<UserModel> users = [];
  List<VehicleModel> vehicles = [];

  int? userId;
  int? vehicleId;
  DateTime licenseDate = DateTime.now();

  bool loadingDropdowns = true;
  bool saving = false;

  UserModel? selectedUser;
  VehicleModel? selectedVehicle;


  @override
  void initState() {
    super.initState();
    userId = widget.driver?.userId;
    vehicleId = widget.driver?.vehicleId;
    licenseDate = widget.driver?.dateOfLicenseIssue ?? DateTime.now();
    _loadDropdowns();
  }

  Future<void> _loadDropdowns() async {
    final authService = context.read<AuthController>().authService;

    final userRepo = UserRepository(
      remote: UserRemoteDataSource(
        apiClient: ApiClient(authService: authService),
      ),
      local: UserLocalDataSource(),
    );

    final vehicleRepo = VehicleRepository(
      remote: VehicleRemoteDataSource(
        apiClient: ApiClient(authService: authService),
      ),
      local: VehicleLocalDataSource(),
    );

    final loadedUsers = await userRepo.refreshUsers();
    final loadedVehicles = await vehicleRepo.refreshVehicles();

    if (!mounted) return;

    setState(() {
      users = loadedUsers;
      vehicles = loadedVehicles;
      loadingDropdowns = false;
    });
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final driver = DriverModel(
      id: widget.driver?.id ?? 0,
      userId: userId ?? 0,
      vehicleId: vehicleId ?? 0,
      dateOfLicenseIssue: licenseDate,
      experienceInYearsAndMonths:
      widget.driver?.experienceInYearsAndMonths ?? '',
      status: widget.driver?.status ?? 'Active',
      createdAt: widget.driver?.createdAt,
      updatedAt: widget.driver?.updatedAt,
      userFirstName: widget.driver?.userFirstName ?? '',
      userLastName: widget.driver?.userLastName ?? '',
      userPhone: widget.driver?.userPhone ?? '',
      vehicleName: widget.driver?.vehicleName ?? '',
      vehicleModel: widget.driver?.vehicleModel ?? '',
      vehicleNumberPlate: widget.driver?.vehicleNumberPlate ?? '',
    );

    try {
      final controller = context.read<DriverController>();

      if (widget.driver == null) {
        await controller.addDriver(driver);
      } else {
        await controller.updateDriver(driver);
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
    final editing = widget.driver != null;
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
        child: loadingDropdowns
            ? const Center(child: CircularProgressIndicator())
            : Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      editing ? 'Edit Driver' : 'Add Driver',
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
                if (!editing)
                  /*DropdownButtonFormField<int>(
                    initialValue: userId,
                    decoration: _inputDecoration('User'),
                    items: users.map((user) {
                      return DropdownMenuItem(
                        value: user.id,
                        child: Text('${user.fullName} • ${user.username}'),
                      );
                    }).toList(),
                    validator: (value) =>
                    value == null ? 'User is required' : null,
                    onChanged: (value) => setState(() => userId = value),
                  )*/

                  DropdownSearch<UserModel>(
                    selectedItem: selectedUser,
                    items: (filter, infiniteScrollProps) => users
                        .where((user) =>
                    filter.isEmpty ||
                        user.fullName.toLowerCase().contains(filter.toLowerCase()) ||
                        user.username.toLowerCase().contains(filter.toLowerCase()))
                        .toList(),
                    compareFn: (a, b) => a.id == b.id,
                    itemAsString: (user) =>
                    '${user.fullName} • ${user.username}',

                    decoratorProps: DropDownDecoratorProps(
                      decoration: _inputDecoration('User').copyWith(
                        hintText: 'Select a user',
                        suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                      ),
                    ),

                    popupProps: PopupProps.menu(
                      showSearchBox: true,
                      searchFieldProps: TextFieldProps(
                        decoration: InputDecoration(
                          hintText: 'Search users...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),

                    onSelected: (UserModel? user) {
                      setState(() {
                        selectedUser = user;
                        userId = user?.id;
                      });
                    },

                    validator: (user) =>
                    user == null ? 'User is required' : null,
                  ),
                if (!editing) const SizedBox(height: 14),
                DropdownSearch<VehicleModel>(
                  selectedItem: selectedVehicle,
                  items: (filter, infiniteScrollProps) => vehicles
                      .where((vehicle) =>
                  filter.isEmpty ||
                      vehicle.name.toLowerCase().contains(filter.toLowerCase()) ||
                      vehicle.numberPlate.toLowerCase().contains(filter.toLowerCase()))
                      .toList(),
                  compareFn: (a, b) => a.id == b.id,
                  itemAsString: (vehicle) =>
                  '${vehicle.name} • ${vehicle.numberPlate}',

                  decoratorProps: DropDownDecoratorProps(
                    decoration: _inputDecoration('Vehicle').copyWith(
                      hintText: 'Select a vehicle',
                      suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                    ),
                  ),

                  popupProps: PopupProps.menu(
                    showSearchBox: true,
                    searchFieldProps: TextFieldProps(
                      decoration: InputDecoration(
                        hintText: 'Search vehicles...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),

                  onSelected: (VehicleModel? vehicle) {
                    setState(() {
                      selectedVehicle = vehicle;
                      vehicleId = vehicle?.id;
                    });
                  },

                  validator: (vehicle) =>
                  vehicle == null ? 'Vehicle is required' : null,
                ),
                const SizedBox(height: 14),
                _DatePickerTile(
                  label: 'License Issue Date',
                  date: licenseDate,
                  onPick: (date) => setState(() => licenseDate = date),
                ),
                const SizedBox(height: 20),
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
                    label: Text(saving ? 'Saving...' : 'Save Driver'),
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
class _SwitchVehicleSheet extends StatefulWidget {
  final DriverModel driver;

  const _SwitchVehicleSheet({
    required this.driver,
  });

  @override
  State<_SwitchVehicleSheet> createState() => _SwitchVehicleSheetState();
}

class _SwitchVehicleSheetState extends State<_SwitchVehicleSheet> {
  List<VehicleModel> vehicles = [];
  int? vehicleId;
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    vehicleId = widget.driver.vehicleId;
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    final authService = context.read<AuthController>().authService;

    final vehicleRepo = VehicleRepository(
      remote: VehicleRemoteDataSource(
        apiClient: ApiClient(authService: authService),
      ),
      local: VehicleLocalDataSource(),
    );

    final loadedVehicles = await vehicleRepo.refreshVehicles();

    if (!mounted) return;

    setState(() {
      vehicles = loadedVehicles;
      loading = false;
    });
  }

  Future<void> _save() async {
    if (vehicleId == null) return;

    setState(() => saving = true);

    try {
      await context.read<DriverController>().switchVehicle(
        driverId: widget.driver.id,
        newVehicleId: vehicleId!,
      );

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
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text(
                  'Switch Vehicle',
                  style: TextStyle(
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
            DropdownButtonFormField<int>(
              value: vehicleId,
              decoration: _inputDecoration('New Vehicle'),
              items: vehicles.map((vehicle) {
                return DropdownMenuItem(
                  value: vehicle.id,
                  child: Text('${vehicle.name} • ${vehicle.numberPlate}'),
                );
              }).toList(),
              onChanged: (value) => setState(() => vehicleId = value),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: saving ? null : _save,
                icon: const Icon(LucideIcons.repeat2),
                label: Text(saving ? 'Switching...' : 'Switch Vehicle'),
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

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();

    Color color = AppColors.navy;

    if (lower == 'active') color = AppColors.green;
    if (lower == 'suspended') color = Colors.orange;
    if (lower == 'unemployed' || lower == 'deleted') color = AppColors.red;

    return Chip(
      label: Text(status),
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(
        color: color,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onPick;

  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(1980),
          lastDate: DateTime(2100),
        );

        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: _inputDecoration(label),
        child: Text(_formatDate(date)),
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
                fontWeight: FontWeight.w700,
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
              'You are viewing saved drivers. Online refresh is unavailable.',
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

String _formatDate(DateTime date) {
  return DateFormat('dd/MM/yyyy').format(date);
}