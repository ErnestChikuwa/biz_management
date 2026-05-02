import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/department_local_data_source.dart';
import '../data/department_model.dart';
import '../data/department_remote_data_source.dart';
import '../data/department_repository.dart';
import 'department_controller.dart';

class DepartmentsPage extends StatelessWidget {
  const DepartmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => DepartmentController(
        repository: DepartmentRepository(
          remote: DepartmentRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: DepartmentLocalDataSource(),
        ),
      )..load(),
      child: const _DepartmentsView(),
    );
  }
}

class _DepartmentsView extends StatefulWidget {
  const _DepartmentsView();

  @override
  State<_DepartmentsView> createState() => _DepartmentsViewState();
}

class _DepartmentsViewState extends State<_DepartmentsView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DepartmentController>();

    final filtered = controller.departments.where((department) {
      final query = search.toLowerCase();

      return department.departmentName.toLowerCase().contains(query) ||
          department.category.toLowerCase().contains(query) ||
          department.type.toLowerCase().contains(query) ||
          department.supervisor.toLowerCase().contains(query);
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
                      onAdd: () => _showDepartmentForm(context),
                    ),

                    const SizedBox(height: 22),

                    if (controller.showingCachedData)
                      const _OfflineBanner(),

                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],

                    _DepartmentsCard(
                      departments: filtered,
                      loading:
                      controller.loading && controller.departments.isEmpty,
                      searchChanged: (value) {
                        setState(() => search = value);
                      },
                      onDelete: (department) {
                        _confirmDelete(context, department);
                      },
                    ),
                  ],
                ),
              ),
            ),

            if (controller.adding || controller.deleting)
              Container(
                color: Colors.black.withOpacity(.08),
                child: const Center(
                  child: _ActionLoader(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDepartmentForm(BuildContext context) async {
    final controller = context.read<DepartmentController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: const _DepartmentFormSheet(),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDelete(
      BuildContext context,
      DepartmentModel department,
      ) async {
    final controller = context.read<DepartmentController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete department?'),
        content: Text(
          'Are you sure you want to delete ${department.departmentName}?',
        ),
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

    try {
      await controller.deleteDepartment(department.id);
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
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
                refreshing ? 'Departments • Syncing...' : 'Departments',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage organizational departments and structure',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add Department'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.textDark,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w900,
              ),
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 22),
                button,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: title),
              button,
            ],
          );
        },
      ),
    );
  }
}

class _DepartmentsCard extends StatelessWidget {
  final List<DepartmentModel> departments;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final ValueChanged<DepartmentModel> onDelete;

  const _DepartmentsCard({
    required this.departments,
    required this.loading,
    required this.searchChanged,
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
                  'All Departments',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'View and manage all departments',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 15,
                  ),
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
          else if (departments.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No departments found.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
              Column(
                children: departments
                    .map(
                      (department) => _MobileDepartmentTile(
                    department: department,
                    onDelete: () => onDelete(department),
                  ),
                )
                    .toList(),
              )
            else
              _DepartmentsTable(
                departments: departments,
                onDelete: onDelete,
              ),
        ],
      ),
    );
  }
}

class _DepartmentsTable extends StatelessWidget {
  final List<DepartmentModel> departments;
  final ValueChanged<DepartmentModel> onDelete;

  const _DepartmentsTable({
    required this.departments,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 52,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Department Name')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Supervisor')),
          DataColumn(label: Text('Created')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Actions')),
        ],
        rows: departments.map((department) {
          return DataRow(
            cells: [
              DataCell(
                Row(
                  children: [
                    const Icon(
                      LucideIcons.building2,
                      size: 18,
                      color: AppColors.navy,
                    ),
                    const SizedBox(width: 8),
                    Text(department.departmentName),
                  ],
                ),
              ),
              DataCell(Text(_displayDash(department.category))),
              DataCell(Text(_displayDash(department.type))),
              DataCell(Text(_displayDash(department.supervisor))),
              DataCell(Text(_formatDate(department.createdAt))),
              DataCell(
                Chip(
                  label: Text(department.status),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              DataCell(
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(
                    LucideIcons.trash2,
                    size: 18,
                    color: AppColors.red,
                  ),
                  onPressed: () => onDelete(department),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MobileDepartmentTile extends StatelessWidget {
  final DepartmentModel department;
  final VoidCallback onDelete;

  const _MobileDepartmentTile({
    required this.department,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.building2,
                color: AppColors.navy,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  department.departmentName,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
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
          _InfoLine('Category', _displayDash(department.category)),
          _InfoLine('Type', _displayDash(department.type)),
          _InfoLine('Supervisor', _displayDash(department.supervisor)),
          _InfoLine('Created', _formatDate(department.createdAt)),
          _InfoLine('Status', department.status),
        ],
      ),
    );
  }
}

class _DepartmentFormSheet extends StatefulWidget {
  const _DepartmentFormSheet();

  @override
  State<_DepartmentFormSheet> createState() => _DepartmentFormSheetState();
}

class _DepartmentFormSheetState extends State<_DepartmentFormSheet> {
  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final categoryController = TextEditingController();
  final typeController = TextEditingController();
  final supervisorController = TextEditingController();

  bool saving = false;

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    typeController.dispose();
    supervisorController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final department = DepartmentModel(
      id: 0,
      departmentName: nameController.text.trim(),
      category: categoryController.text.trim(),
      type: typeController.text.trim(),
      supervisor: supervisorController.text.trim(),
      status: 'Active',
    );

    try {
      await context.read<DepartmentController>().addDepartment(department);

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
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .92,
        ),
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      'Add Department',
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

                _FormField(
                  controller: nameController,
                  label: 'Department Name',
                  requiredField: true,
                ),
                _FormField(
                  controller: categoryController,
                  label: 'Category',
                ),
                _FormField(
                  controller: typeController,
                  label: 'Type',
                ),
                _FormField(
                  controller: supervisorController,
                  label: 'Supervisor',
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
                    label: Text(saving ? 'Saving...' : 'Save Department'),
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
  final bool requiredField;

  const _FormField({
    required this.controller,
    required this.label,
    this.requiredField = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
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
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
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
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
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
              'You are viewing saved departments. Online refresh is unavailable.',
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
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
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

String _displayDash(String value) {
  return value.trim().isEmpty ? '-' : value;
}

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd/MM/yyyy').format(date);
}