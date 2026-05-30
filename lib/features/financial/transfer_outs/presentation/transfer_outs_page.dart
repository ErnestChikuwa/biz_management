import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/transfer_out_model.dart';
import '../data/transfer_out_remote_data_source.dart';
import 'transfer_out_controller.dart';

class TransferOutsPage extends StatelessWidget {
  const TransferOutsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => TransferOutController(
        remote: TransferOutRemoteDataSource(
          apiClient: ApiClient(authService: authService),
        ),
      )..load(),
      child: const _TransferOutsView(),
    );
  }
}

class _TransferOutsView extends StatelessWidget {
  const _TransferOutsView();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TransferOutController>();
    final money = NumberFormat.currency(symbol: r'$');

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
                    _Header(onAdd: () => _showForm(context)),
                    const SizedBox(height: 18),
                    _Filters(controller: controller),
                    const SizedBox(height: 18),
                    if (controller.error != null) ...[
                      _Banner(message: controller.error!),
                      const SizedBox(height: 18),
                    ],
                    _Stats(
                      count: controller.transferOuts.length,
                      total: money.format(controller.totalAmount),
                      deleted: controller.deletedTransferOuts.length,
                    ),
                    const SizedBox(height: 18),
                    _TransferOutCard(
                      title: 'Transfer Outs',
                      emptyText: 'No transfer outs found.',
                      transferOuts: controller.transferOuts,
                      loading: controller.loading,
                      onEdit: (item) => _showForm(context, item),
                      onDelete: (item) => _delete(context, item),
                    ),
                    const SizedBox(height: 18),
                    _DeletedTransferOutCard(
                      transferOuts: controller.deletedTransferOuts,
                      onRestore: (item) => _run(
                        context,
                        () => controller.restoreTransferOut(item.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.saving)
              Container(
                color: Colors.black.withValues(alpha: .08),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showForm(
    BuildContext context, [
    TransferOutModel? transferOut,
  ]) async {
    final controller = context.read<TransferOutController>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: controller,
        child: _TransferOutForm(transferOut: transferOut),
      ),
    );
  }

  Future<void> _delete(BuildContext context, TransferOutModel item) async {
    final auth = context.read<AuthController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete transfer out?'),
        content: Text('Delete the transfer to ${item.destination}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(LucideIcons.trash2, size: 18),
            label: const Text('Delete'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await _run(
      context,
      () => context.read<TransferOutController>().deleteTransferOut(
        item.id,
        auth.user?.username ?? 'System',
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Action completed successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onAdd;

  const _Header({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.darkNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transfer Outs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Record and audit cash moved out of business domains',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add Transfer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.textDark,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  final TransferOutController controller;

  const _Filters({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: TextField(
              decoration: _inputDecoration('Domain'),
              onChanged: controller.setDomainFilter,
            ),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                initialDateRange: DateTimeRange(
                  start:
                      controller.startDate ??
                      now.subtract(const Duration(days: 30)),
                  end: controller.endDate ?? now,
                ),
              );
              controller.setDateRange(picked?.start, picked?.end);
            },
            icon: const Icon(LucideIcons.calendarDays, size: 18),
            label: Text(_rangeText(controller)),
          ),
          TextButton.icon(
            onPressed: () {
              controller.setDateRange(null, null);
              controller.load();
            },
            icon: const Icon(LucideIcons.x, size: 18),
            label: const Text('Clear Dates'),
          ),
          ElevatedButton.icon(
            onPressed: controller.loading ? null : controller.load,
            icon: const Icon(LucideIcons.search, size: 18),
            label: const Text('Apply'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkNavy,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  final int count;
  final String total;
  final int deleted;

  const _Stats({
    required this.count,
    required this.total,
    required this.deleted,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 760;
    return GridView.count(
      crossAxisCount: mobile ? 1 : 3,
      childAspectRatio: mobile ? 3 : 2.8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      children: [
        _StatTile(title: 'Records', value: count.toString()),
        _StatTile(title: 'Total Out', value: total),
        _StatTile(title: 'Deleted', value: deleted.toString()),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String title;
  final String value;

  const _StatTile({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferOutCard extends StatelessWidget {
  final String title;
  final String emptyText;
  final List<TransferOutModel> transferOuts;
  final bool loading;
  final ValueChanged<TransferOutModel> onEdit;
  final ValueChanged<TransferOutModel> onDelete;

  const _TransferOutCard({
    required this.title,
    required this.emptyText,
    required this.transferOuts,
    required this.loading,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 760;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const Divider(height: 1),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (transferOuts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                emptyText,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (mobile)
            for (final item in transferOuts)
              _MobileTransferTile(
                item: item,
                onEdit: () => onEdit(item),
                onDelete: () => onDelete(item),
              )
          else
            _TransferOutTable(
              transferOuts: transferOuts,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }
}

class _DeletedTransferOutCard extends StatelessWidget {
  final List<TransferOutModel> transferOuts;
  final ValueChanged<TransferOutModel> onRestore;

  const _DeletedTransferOutCard({
    required this.transferOuts,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: ExpansionTile(
        leading: const Icon(LucideIcons.archiveRestore),
        title: const Text(
          'Deleted Transfer Outs',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text('${transferOuts.length} records'),
        children: [
          if (transferOuts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(22),
              child: Text('No deleted transfer outs found.'),
            )
          else
            for (final item in transferOuts)
              ListTile(
                title: Text('${item.domain} to ${item.destination}'),
                subtitle: Text(_formatDate(item.transferDate)),
                trailing: IconButton(
                  tooltip: 'Restore',
                  icon: const Icon(LucideIcons.rotateCcw),
                  onPressed: () => onRestore(item),
                ),
              ),
        ],
      ),
    );
  }
}

class _TransferOutTable extends StatelessWidget {
  final List<TransferOutModel> transferOuts;
  final ValueChanged<TransferOutModel> onEdit;
  final ValueChanged<TransferOutModel> onDelete;

  const _TransferOutTable({
    required this.transferOuts,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: r'$');
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Domain')),
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Amount')),
          DataColumn(label: Text('Destination')),
          DataColumn(label: Text('Reason')),
          DataColumn(label: Text('Actions')),
        ],
        rows: [
          for (final item in transferOuts)
            DataRow(
              cells: [
                DataCell(Text(item.id.toString())),
                DataCell(Text(item.domain)),
                DataCell(Text(_formatDate(item.transferDate))),
                DataCell(Text(money.format(item.amount))),
                DataCell(Text(item.destination)),
                DataCell(Text(item.reason)),
                DataCell(
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'View latest',
                        icon: const Icon(LucideIcons.eye, size: 18),
                        onPressed: () => _showDetails(context, item.id),
                      ),
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(LucideIcons.pencil, size: 18),
                        onPressed: () => onEdit(item),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(
                          LucideIcons.trash2,
                          color: AppColors.red,
                          size: 18,
                        ),
                        onPressed: () => onDelete(item),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _showDetails(BuildContext context, int id) async {
    final controller = context.read<TransferOutController>();
    final item = await controller.getTransferOut(id);
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Transfer #${item.id}'),
        content: Text(
          '${item.domain}\n${_formatDate(item.transferDate)}\n'
          '${item.destination}\n${item.reason}\n${item.notes}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _MobileTransferTile extends StatelessWidget {
  final TransferOutModel item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileTransferTile({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: r'$');
    return ListTile(
      title: Text('${item.domain} to ${item.destination}'),
      subtitle: Text('${_formatDate(item.transferDate)} - ${item.reason}'),
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'edit') onEdit();
          if (value == 'delete') onDelete();
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      ),
      leading: Text(
        money.format(item.amount),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _TransferOutForm extends StatefulWidget {
  final TransferOutModel? transferOut;

  const _TransferOutForm({this.transferOut});

  @override
  State<_TransferOutForm> createState() => _TransferOutFormState();
}

class _TransferOutFormState extends State<_TransferOutForm> {
  final formKey = GlobalKey<FormState>();
  final domains = const ['RealEstate', 'Butchery', 'InDrive'];

  late String domain;
  late DateTime transferDate;
  late final TextEditingController amountController;
  late final TextEditingController destinationController;
  late final TextEditingController reasonController;
  late final TextEditingController notesController;

  @override
  void initState() {
    super.initState();
    final item = widget.transferOut;
    domain = item?.domain.isNotEmpty == true ? item!.domain : domains.first;
    transferDate = item?.transferDate ?? DateTime.now();
    amountController = TextEditingController(
      text: item?.amount.toString() ?? '',
    );
    destinationController = TextEditingController(
      text: item?.destination ?? '',
    );
    reasonController = TextEditingController(text: item?.reason ?? '');
    notesController = TextEditingController(text: item?.notes ?? '');
  }

  @override
  void dispose() {
    amountController.dispose();
    destinationController.dispose();
    reasonController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    final auth = context.read<AuthController>();
    final item = TransferOutModel(
      id: widget.transferOut?.id ?? 0,
      domain: domain,
      transferDate: transferDate,
      amount: double.tryParse(amountController.text.trim()) ?? 0,
      destination: destinationController.text.trim(),
      reason: reasonController.text.trim(),
      notes: notesController.text.trim(),
      createdBy:
          widget.transferOut?.createdBy ?? auth.user?.username ?? 'System',
    );

    try {
      await context.read<TransferOutController>().save(item);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.transferOut != null;
    final saving = context.watch<TransferOutController>().saving;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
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
                      editing ? 'Edit Transfer Out' : 'Add Transfer Out',
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(LucideIcons.x),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: domain,
                  decoration: _inputDecoration('Domain'),
                  items: domains
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: widget.transferOut == null
                      ? (value) => setState(() => domain = value ?? domain)
                      : null,
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: transferDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() => transferDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: _inputDecoration('Transfer Date').copyWith(
                      suffixIcon: const Icon(LucideIcons.calendarDays),
                    ),
                    child: Text(_formatDate(transferDate)),
                  ),
                ),
                const SizedBox(height: 14),
                _TextInput(
                  controller: amountController,
                  label: 'Amount',
                  number: true,
                  requiredField: true,
                ),
                _TextInput(
                  controller: destinationController,
                  label: 'Destination',
                  requiredField: true,
                ),
                _TextInput(
                  controller: reasonController,
                  label: 'Reason',
                  requiredField: true,
                ),
                _TextInput(
                  controller: notesController,
                  label: 'Notes',
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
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
                    label: Text(saving ? 'Saving...' : 'Save Transfer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkNavy,
                      foregroundColor: Colors.white,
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

class _TextInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool number;
  final bool requiredField;
  final int maxLines;

  const _TextInput({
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
            : null,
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

class _Banner extends StatelessWidget {
  final String message;

  const _Banner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE7E7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.red,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
  );
}

String _formatDate(DateTime date) {
  return DateFormat('dd/MM/yyyy').format(date);
}

String _rangeText(TransferOutController controller) {
  if (controller.startDate == null || controller.endDate == null) {
    return 'Date range';
  }
  return '${_formatDate(controller.startDate!)} - ${_formatDate(controller.endDate!)}';
}
