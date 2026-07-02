import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/user_local_data_source.dart';
import '../data/user_model.dart';
import '../data/user_remote_data_source.dart';
import '../data/user_repository.dart';
import 'user_controller.dart';

import '../../departments/data/department_local_data_source.dart';
import '../../departments/data/department_remote_data_source.dart';
import '../../departments/data/department_repository.dart';
import '../../departments/presentation/department_controller.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    /*return ChangeNotifierProvider(
      create: (_) => UserController(
        repository: UserRepository(
          remote: UserRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: UserLocalDataSource(),
        ),
      )..load(),
      child: const _UsersView(),
    );*/

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DepartmentController(
            repository: DepartmentRepository(
              remote: DepartmentRemoteDataSource(
                apiClient: ApiClient(authService: authService),
              ),
              local: DepartmentLocalDataSource(),
            ),
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => UserController(
            repository: UserRepository(
              remote: UserRemoteDataSource(
                apiClient: ApiClient(authService: authService),
              ),
              local: UserLocalDataSource(),
            ),
          )..load(),
        ),
      ],
      child: const _UsersView(),
    );
  }
}

class _UsersView extends StatefulWidget {
  const _UsersView();

  @override
  State<_UsersView> createState() => _UsersViewState();
}

class _UsersViewState extends State<_UsersView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<UserController>();

    final filtered = controller.users.where((user) {
      final query = search.toLowerCase();

      return user.fullName.toLowerCase().contains(query) ||
          user.username.toLowerCase().contains(query) ||
          user.department.toLowerCase().contains(query) ||
          user.phone.toLowerCase().contains(query);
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
                      onAdd: () => _showUserForm(context),
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _UsersCard(
                      users: filtered,
                      loading: controller.loading && controller.users.isEmpty,
                      searchChanged: (value) {
                        setState(() => search = value);
                      },
                      onEdit: (user) => _showUserForm(context, user),
                      onDelete: (user) => _confirmDelete(context, user),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.saving || controller.deleting)
              Container(
                color: Colors.black.withOpacity(.08),
                child: const Center(child: _ActionLoader()),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showUserForm(BuildContext context, [UserModel? user]) async {
    final userController = context.read<UserController>();
    final departmentController = context.read<DepartmentController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return MultiProvider(
          providers: [
            ChangeNotifierProvider.value(
              value: userController,
            ),
            ChangeNotifierProvider.value(
              value: departmentController,
            ),
          ],
          child: _UserFormSheet(user: user),
        );
      },
    );

    if (saved == true && context.mounted) {
      await userController.load();
    }
  }

  Future<void> _confirmDelete(BuildContext context, UserModel user) async {
    final controller = context.read<UserController>();
    final deletedBy = context.read<AuthController>().user!.username;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete user?'),
        content: Text('Are you sure you want to delete ${user.fullName}?'),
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
      await controller.deleteUser(user.id, deletedBy);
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
  final VoidCallback onAdd;

  const _HeroHeader({required this.refreshing, required this.onAdd});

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
                refreshing
                    ? 'Users Management • Syncing...'
                    : 'Users Management',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage user accounts and permissions',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.userPlus),
            label: const Text('Add User'),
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

class _UsersCard extends StatelessWidget {
  final List<UserModel> users;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final ValueChanged<UserModel> onEdit;
  final ValueChanged<UserModel> onDelete;

  const _UsersCard({
    required this.users,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(LucideIcons.users, color: AppColors.yellow),
                    SizedBox(width: 10),
                    Text(
                      'All Users',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'View and manage all system users',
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
          else if (users.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No users found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
            Column(
              children: users
                  .map(
                    (user) => _MobileUserTile(
                      user: user,
                      onEdit: () => onEdit(user),
                      onDelete: () => onDelete(user),
                    ),
                  )
                  .toList(),
            )
          else
            _UsersTable(users: users, onEdit: onEdit, onDelete: onDelete),
        ],
      ),
    );
  }
}

class _UsersTable extends StatelessWidget {
  final List<UserModel> users;
  final ValueChanged<UserModel> onEdit;
  final ValueChanged<UserModel> onDelete;

  const _UsersTable({
    required this.users,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 44,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Name')),
          DataColumn(label: Text('Username')),
          DataColumn(label: Text('Department')),
          DataColumn(label: Text('Position')),
          DataColumn(label: Text('Phone')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Actions')),
        ],
        rows: users.map((user) {
          return DataRow(
            cells: [
              DataCell(Text(user.fullName)),
              DataCell(Text(user.username)),
              DataCell(Text(_displayDash(user.department))),
              DataCell(Text(_positionLabel(user.position))),
              DataCell(Text(_displayDash(user.phone))),
              DataCell(
                Chip(
                  label: Text(user.isActive ? 'Active' : 'Inactive'),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(user),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: AppColors.red,
                      ),
                      onPressed: () => onDelete(user),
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

class _MobileUserTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileUserTile({
    required this.user,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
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
                  user.fullName,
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
          _InfoLine('Username', user.username),
          _InfoLine('Department', _displayDash(user.department)),
          _InfoLine('Position', _positionLabel(user.position)),
          _InfoLine('Phone', _displayDash(user.phone)),
          _InfoLine('Status', user.isActive ? 'Active' : 'Inactive'),
        ],
      ),
    );
  }
}

class _UserFormSheet extends StatefulWidget {
  final UserModel? user;

  const _UserFormSheet({this.user});

  @override
  State<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends State<_UserFormSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController firstNameController;
  late final TextEditingController lastNameController;
  late final TextEditingController idNumberController;
  late final TextEditingController phoneController;
  late final TextEditingController phone2Controller;
  late final TextEditingController usernameController;
  late final TextEditingController passwordController;

  String? selectedDepartment;

  DateTime dateOfBirth = DateTime.now();
  int position = 0;
  bool isActive = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final user = widget.user;

    firstNameController = TextEditingController(text: user?.firstName ?? '');
    lastNameController = TextEditingController(text: user?.lastName ?? '');
    idNumberController = TextEditingController(text: user?.idNumber ?? '');
    phoneController = TextEditingController(text: user?.phone ?? '');
    phone2Controller = TextEditingController(text: user?.phone2 ?? '');
    usernameController = TextEditingController(text: user?.username ?? '');
    passwordController = TextEditingController();

    dateOfBirth = user?.dateOfBirth ?? DateTime.now();
    position = user?.position ?? 0;
    isActive = user?.isActive ?? true;
    selectedDepartment = user?.department;
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    idNumberController.dispose();
    phoneController.dispose();
    phone2Controller.dispose();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final user = UserModel(
      id: widget.user?.id ?? 0,
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      dateOfBirth: dateOfBirth,
      idNumber: idNumberController.text.trim(),
      phone: phoneController.text.trim(),
      phone2: phone2Controller.text.trim(),
      department: selectedDepartment ?? '',
      position: position,
      username: usernameController.text.trim(),
      password: passwordController.text.trim(),
      isActive: isActive,
      createdAt: widget.user?.createdAt,
      updatedAt: widget.user?.updatedAt,
    );

    try {
      final controller = context.read<UserController>();

      if (widget.user == null) {
        await controller.addUser(user);
      } else {
        await controller.updateUser(user);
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
    final editing = widget.user != null;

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
                      editing ? 'Edit User' : 'Add User',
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
                  controller: firstNameController,
                  label: 'First Name',
                  requiredField: true,
                ),
                _FormField(
                  controller: lastNameController,
                  label: 'Last Name',
                  requiredField: true,
                ),
                _DatePickerTile(
                  date: dateOfBirth,
                  onPick: (date) => setState(() => dateOfBirth = date),
                ),
                _FormField(
                  controller: idNumberController,
                  label: 'ID Number',
                  requiredField: true,
                ),
                _FormField(
                  controller: phoneController,
                  label: 'Phone',
                  requiredField: true,
                  keyboardType: TextInputType.phone,
                ),
                _FormField(
                  controller: phone2Controller,
                  label: 'Phone 2',
                  keyboardType: TextInputType.phone,
                ),
                Consumer<DepartmentController>(
                  builder: (context, deptController, _) {
                    if (deptController.loading &&
                        deptController.departments.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: LinearProgressIndicator(),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedDepartment,
                        decoration: InputDecoration(
                          labelText: 'Department',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Department is required';
                          }
                          return null;
                        },
                        items: deptController.departments
                            .map(
                              (department) => DropdownMenuItem<String>(
                                value: department.departmentName,
                                child: Text(department.departmentName),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedDepartment = value;
                          });
                        },
                      ),
                    );
                  },
                ),
                DropdownButtonFormField<int>(
                  initialValue: position,
                  decoration: InputDecoration(
                    labelText: 'Position',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Administrator')),
                    DropdownMenuItem(value: 1, child: Text('Driver')),
                    DropdownMenuItem(
                      value: 2,
                      child: Text('Butchery Management'),
                    ),
                    DropdownMenuItem(
                      value: 3,
                      child: Text('RealEstate Management'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => position = value);
                  },
                ),
                const SizedBox(height: 14),
                _FormField(
                  controller: usernameController,
                  label: 'Username',
                  requiredField: true,
                ),
                if (!editing)
                  _FormField(
                    controller: passwordController,
                    label: 'Password',
                    requiredField: true,
                    obscureText: true,
                  ),
                if (editing)
                  SwitchListTile(
                    value: isActive,
                    onChanged: (value) => setState(() => isActive = value),
                    title: const Text('Active'),
                    contentPadding: EdgeInsets.zero,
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
                    label: Text(saving ? 'Saving...' : 'Save User'),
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
  final bool obscureText;
  final TextInputType? keyboardType;

  const _FormField({
    required this.controller,
    required this.label,
    this.requiredField = false,
    this.obscureText = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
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
            firstDate: DateTime(1900),
            lastDate: DateTime(2100),
          );

          if (picked != null) onPick(picked);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Date of Birth',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(DateFormat('dd/MM/yyyy').format(date)),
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
              'You are viewing saved users. Online refresh is unavailable.',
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

String _displayDash(String value) {
  return value.trim().isEmpty ? '-' : value;
}

String _positionLabel(int value) {
  switch (value) {
    case 0:
      return 'Administrator';
    case 1:
      return 'Manager';
    case 2:
      return 'Employee';
    default:
      return 'Position $value';
  }
}
