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
import '../data/cashup_local_data_source.dart';
import '../data/cashup_model.dart';
import '../data/cashup_remote_data_source.dart';
import '../data/cashup_repository.dart';
import 'cashup_controller.dart';

class CashUpsPage extends StatelessWidget {
  const CashUpsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => CashUpController(
        repository: CashUpRepository(
          remote: CashUpRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: CashUpLocalDataSource(),
        ),
      )..load(),
      child: const _CashUpsView(),
    );
  }
}

class _CashUpsView extends StatefulWidget {
  const _CashUpsView();

  @override
  State<_CashUpsView> createState() => _CashUpsViewState();
}

class _CashUpsViewState extends State<_CashUpsView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CashUpController>();

    final filtered = controller.cashUps.where((cashUp) {
      final query = search.toLowerCase();

      return cashUp.driverName.toLowerCase().contains(query) ||
          cashUp.paymentMethod.toLowerCase().contains(query) ||
          cashUp.currency.toLowerCase().contains(query) ||
          cashUp.notes.toLowerCase().contains(query);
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
                      onAdd: () => _showCashUpForm(context),
                    ),
                    const SizedBox(height: 22),
                    _ReportsCard(
                      onPdf: () => _downloadReport(context, pdf: true),
                      onExcel: () => _downloadReport(context, pdf: false),
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _CashUpsCard(
                      cashUps: filtered,
                      loading: controller.loading && controller.cashUps.isEmpty,
                      searchChanged: (value) {
                        setState(() => search = value);
                      },
                      onEdit: (cashUp) => _showCashUpForm(context, cashUp),
                      onRequestReversal: (cashUp) => _run(
                        context,
                        () => controller.requestReversal(cashUp.id),
                      ),
                      onApproveReversal: (cashUp) => _run(
                        context,
                        () => controller.approveReversal(cashUp.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.saving || controller.actionLoading)
              Container(
                color: Colors.black.withValues(alpha: .08),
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

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _downloadReport(
    BuildContext context, {
    required bool pdf,
  }) async {
    final controller = context.read<CashUpController>();

    final now = DateTime.now();
    final startDate = _apiReportDate(DateTime(now.year, 1, 1));
    final endDate = _apiReportDate(DateTime(now.year, 12, 31));

    try {
      if (pdf) {
        await controller.downloadAllPdf(startDate, endDate);
      } else {
        await controller.downloadAllExcel(startDate, endDate);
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

  Future<void> _showCashUpForm(
    BuildContext context, [
    CashUpModel? cashUp,
  ]) async {
    final controller = context.read<CashUpController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _CashUpFormSheet(cashUp: cashUp),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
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
                    ? 'Cash Ups Management • Syncing...'
                    : 'Cash Ups Management',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Track daily driver cash submissions and performance',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Record Cash Up'),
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

class _ReportsCard extends StatelessWidget {
  final VoidCallback onPdf;
  final VoidCallback onExcel;

  const _ReportsCard({required this.onPdf, required this.onExcel});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Download Reports',
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Export cash up data in various formats',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                onPressed: onPdf,
                icon: const Icon(LucideIcons.download),
                label: const Text('All Cash Ups (PDF)'),
              ),
              OutlinedButton.icon(
                onPressed: onExcel,
                icon: const Icon(LucideIcons.download),
                label: const Text('All Cash Ups (Excel)'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileCashUpTile extends StatelessWidget {
  final CashUpModel cashUp;
  final VoidCallback onEdit;
  final VoidCallback onRequestReversal;
  final VoidCallback onApproveReversal;

  const _MobileCashUpTile({
    required this.cashUp,
    required this.onEdit,
    required this.onRequestReversal,
    required this.onApproveReversal,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '');
    final excessColor = cashUp.excessDeficit >= 0
        ? AppColors.green
        : AppColors.red;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(LucideIcons.dollarSign, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  cashUp.driverName,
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
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine(
            'Amount',
            '${cashUp.currency} ${money.format(cashUp.amount)}',
          ),
          _InfoLine('Payment', cashUp.paymentMethod),
          _InfoLine(
            'Period',
            '${_formatDate(cashUp.startDate)} - ${_formatDate(cashUp.endDate)}',
          ),
          _InfoLine(
            'Excess/Deficit',
            '${cashUp.currency} ${money.format(cashUp.excessDeficit)}',
            valueColor: excessColor,
          ),
          _InfoLine('Date', _formatDate(cashUp.dateOfCashUp)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: onRequestReversal,
                child: const Text('Request Reversal'),
              ),
              OutlinedButton(
                onPressed: onApproveReversal,
                child: const Text('Approve'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CashUpFormSheet extends StatefulWidget {
  final CashUpModel? cashUp;

  const _CashUpFormSheet({this.cashUp});

  @override
  State<_CashUpFormSheet> createState() => _CashUpFormSheetState();
}

class _CashUpFormSheetState extends State<_CashUpFormSheet> {
  final formKey = GlobalKey<FormState>();

  List<UserModel> users = [];

  int? userId;
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();

  late final TextEditingController amountController;
  late final TextEditingController paymentMethodController;
  late final TextEditingController currencyController;
  late final TextEditingController notesController;

  bool loadingUsers = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final cashUp = widget.cashUp;

    userId = cashUp?.userId;
    startDate = cashUp?.startDate ?? DateTime.now();
    endDate = cashUp?.endDate ?? DateTime.now();

    amountController = TextEditingController(
      text: cashUp?.amount.toString() ?? '',
    );
    paymentMethodController = TextEditingController(
      text: cashUp?.paymentMethod ?? 'cash',
    );
    currencyController = TextEditingController(text: cashUp?.currency ?? 'USD');
    notesController = TextEditingController(text: cashUp?.notes ?? '');

    _loadUsers();
  }

  @override
  void dispose() {
    amountController.dispose();
    paymentMethodController.dispose();
    currencyController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final authService = context.read<AuthController>().authService;

    final repository = UserRepository(
      remote: UserRemoteDataSource(
        apiClient: ApiClient(authService: authService),
      ),
      local: UserLocalDataSource(),
    );

    final loadedUsers = await repository.refreshUsers();
    debugPrint( "Loaded users: ${loadedUsers.toString()}");

    if (!mounted) return;

    setState(() {
      users = loadedUsers;
      loadingUsers = false;
    });
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final cashUp = CashUpModel(
      id: widget.cashUp?.id ?? 0,
      userId: userId ?? 0,
      vehicleId: widget.cashUp?.vehicleId ?? 0,
      driverFirstName: widget.cashUp?.driverFirstName ?? '',
      driverLastName: widget.cashUp?.driverLastName ?? '',
      dateOfCashUp: widget.cashUp?.dateOfCashUp,
      amount: _toDouble(amountController),
      startDate: startDate,
      endDate: endDate,
      excessDeficit: widget.cashUp?.excessDeficit ?? 0,
      paymentMethod: paymentMethodController.text.trim(),
      currency: currencyController.text.trim(),
      notes: notesController.text.trim(),
      createdAt: widget.cashUp?.createdAt,
    );

    try {
      final controller = context.read<CashUpController>();

      if (widget.cashUp == null) {
        await controller.addCashUp(cashUp);
      } else {
        await controller.updateCashUp(cashUp);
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
    final editing = widget.cashUp != null;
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
        child: loadingUsers
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            editing ? 'Edit Cash Up' : 'Record Cash Up',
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
                        DropdownButtonFormField<int>(
                          initialValue: userId,
                          decoration: _inputDecoration('Driver/User'),
                          items: users
                              .where((user) => user.position == 1)
                              .map((user) {
                            return DropdownMenuItem(
                              value: user.id,
                              child: Text(
                                '${user.fullName} • ${user.username}',
                              ),
                            );
                          }).toList(),
                          validator: (value) =>
                              value == null ? 'Driver/User is required' : null,
                          onChanged: (value) => setState(() => userId = value),
                        ),
                      if (!editing) const SizedBox(height: 14),
                      _FormField(
                        controller: amountController,
                        label: 'Amount',
                        number: true,
                        requiredField: true,
                      ),
                      _DatePickerTile(
                        label: 'Start Date',
                        date: startDate,
                        onPick: (date) => setState(() => startDate = date),
                      ),
                      const SizedBox(height: 14),
                      _DatePickerTile(
                        label: 'End Date',
                        date: endDate,
                        onPick: (date) => setState(() => endDate = date),
                      ),
                      const SizedBox(height: 14),
                      _FormField(
                        controller: paymentMethodController,
                        label: 'Payment Method',
                        requiredField: true,
                      ),
                      _FormField(
                        controller: currencyController,
                        label: 'Currency',
                        requiredField: true,
                      ),
                      _FormField(
                        controller: notesController,
                        label: 'Notes',
                        maxLines: 3,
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
                          label: Text(saving ? 'Saving...' : 'Save Cash Up'),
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

class _CashUpsCard extends StatelessWidget {
  final List<CashUpModel> cashUps;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final ValueChanged<CashUpModel> onEdit;
  final ValueChanged<CashUpModel> onRequestReversal;
  final ValueChanged<CashUpModel> onApproveReversal;

  const _CashUpsCard({
    required this.cashUps,
    required this.loading,
    required this.searchChanged,
    required this.onEdit,
    required this.onRequestReversal,
    required this.onApproveReversal,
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
                  'All Cash Ups',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'View all driver cash submissions and performance metrics',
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
          else if (cashUps.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No cash ups recorded yet',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
              Column(
                children: cashUps
                    .map(
                      (cashUp) => _MobileCashUpTile(
                    cashUp: cashUp,
                    onEdit: () => onEdit(cashUp),
                    onRequestReversal: () => onRequestReversal(cashUp),
                    onApproveReversal: () => onApproveReversal(cashUp),
                  ),
                )
                    .toList(),
              )
            else
              _CashUpsTable(
                cashUps: cashUps,
                onEdit: onEdit,
                onRequestReversal: onRequestReversal,
                onApproveReversal: onApproveReversal,
              ),
        ],
      ),
    );
  }
}

class _CashUpsTable extends StatelessWidget {
  final List<CashUpModel> cashUps;
  final ValueChanged<CashUpModel> onEdit;
  final ValueChanged<CashUpModel> onRequestReversal;
  final ValueChanged<CashUpModel> onApproveReversal;

  const _CashUpsTable({
    required this.cashUps,
    required this.onEdit,
    required this.onRequestReversal,
    required this.onApproveReversal,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 42,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Driver')),
          DataColumn(label: Text('Period')),
          DataColumn(label: Text('Amount')),
          DataColumn(label: Text('Payment Method')),
          DataColumn(label: Text('Excess/Deficit')),
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Actions')),
        ],
        rows: cashUps.map((cashUp) {
          final excessColor =
          cashUp.excessDeficit >= 0 ? AppColors.green : AppColors.red;

          return DataRow(
            cells: [
              DataCell(Text(cashUp.driverName)),
              DataCell(
                Text(
                  '${_formatDate(cashUp.startDate)} - ${_formatDate(cashUp.endDate)}',
                ),
              ),
              DataCell(
                Text('${cashUp.currency} ${money.format(cashUp.amount)}'),
              ),
              DataCell(Text(cashUp.paymentMethod)),
              DataCell(
                Text(
                  '${cashUp.currency} ${money.format(cashUp.excessDeficit)}',
                  style: TextStyle(
                    color: excessColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              DataCell(Text(_formatDate(cashUp.dateOfCashUp))),
              DataCell(
                Wrap(
                  spacing: 6,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(cashUp),
                    ),
                    OutlinedButton(
                      onPressed: () => onRequestReversal(cashUp),
                      child: const Text('Request Reversal'),
                    ),
                    OutlinedButton(
                      onPressed: () => onApproveReversal(cashUp),
                      child: const Text('Approve'),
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
          firstDate: DateTime(2020),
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
  final Color? valueColor;

  const _InfoLine(this.label, this.value, {this.valueColor});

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
              style: TextStyle(
                color: valueColor ?? AppColors.textDark,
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
              'You are viewing saved cash ups. Online refresh is unavailable.',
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

InputDecoration _inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );
}

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd/MM/yyyy').format(date);
}

String _apiReportDate(DateTime date) {
  return Uri.encodeComponent(DateFormat('MM/dd/yyyy').format(date));
}
