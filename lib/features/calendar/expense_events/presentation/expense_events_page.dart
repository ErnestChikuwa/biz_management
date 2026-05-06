import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/expense_event_local_data_source.dart';
import '../data/expense_event_model.dart';
import '../data/expense_event_remote_data_source.dart';
import '../data/expense_event_repository.dart';
import 'expense_event_controller.dart';

class ExpenseEventsPage extends StatelessWidget {
  const ExpenseEventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => ExpenseEventController(
        repository: ExpenseEventRepository(
          remote: ExpenseEventRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: ExpenseEventLocalDataSource(),
        ),
      )..load(),
      child: const _ExpenseEventsView(),
    );
  }
}

class _ExpenseEventsView extends StatefulWidget {
  const _ExpenseEventsView();

  @override
  State<_ExpenseEventsView> createState() => _ExpenseEventsViewState();
}

class _ExpenseEventsViewState extends State<_ExpenseEventsView> {
  String search = '';
  DateTime? fromDate;
  DateTime? toDate;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ExpenseEventController>();

    final filtered = controller.currentEvents.where((event) {
      final query = search.toLowerCase();

      return event.eventName.toLowerCase().contains(query) ||
          event.delegatedPersonel.toLowerCase().contains(query) ||
          event.time.toLowerCase().contains(query);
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
                      onAdd: () => _showEventForm(context),
                    ),
                    const SizedBox(height: 22),
                    _DateFilterCard(
                      fromDate: fromDate,
                      toDate: toDate,
                      onFromPick: (date) => setState(() => fromDate = date),
                      onToPick: (date) => setState(() => toDate = date),
                      onFilter: () {
                        if (fromDate == null || toDate == null) return;

                        controller.filterByDateRange(
                          start: fromDate!,
                          end: toDate!,
                        );
                      },
                      onReset: () {
                        setState(() {
                          fromDate = null;
                          toDate = null;
                        });
                        controller.load();
                      },
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _EventsCard(
                      events: filtered,
                      loading:
                      controller.loading && controller.currentEvents.isEmpty,
                      selectedTab: controller.selectedTab,
                      activeCount: controller.activeEvents.length,
                      deletedCount: controller.deletedEvents.length,
                      searchChanged: (value) => setState(() => search = value),
                      onTabChanged: controller.changeTab,
                      onEdit: (event) => _showEventForm(context, event),
                      onDelete: (event) => _confirmDelete(context, event),
                      onConfirm: (event) => _run(
                        context,
                            () => controller.confirmAttendance(event.id),
                      ),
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

  Future<void> _showEventForm(
      BuildContext context, [
        ExpenseEventModel? event,
      ]) async {
    final controller = context.read<ExpenseEventController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _ExpenseEventFormSheet(event: event),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDelete(
      BuildContext context,
      ExpenseEventModel event,
      ) async {
    final controller = context.read<ExpenseEventController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete event?'),
        content: Text('Are you sure you want to delete ${event.eventName}?'),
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

    await _run(context, () => controller.deleteEvent(event.id));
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
                refreshing ? 'Expense Events • Syncing...' : 'Expense Events',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage expense-related events and budget tracking',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add Event'),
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

class _DateFilterCard extends StatelessWidget {
  final DateTime? fromDate;
  final DateTime? toDate;
  final ValueChanged<DateTime> onFromPick;
  final ValueChanged<DateTime> onToPick;
  final VoidCallback onFilter;
  final VoidCallback onReset;

  const _DateFilterCard({
    required this.fromDate,
    required this.toDate,
    required this.onFromPick,
    required this.onToPick,
    required this.onFilter,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;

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
            'Filter by Date Range',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          if (compact)
            Column(
              children: [
                _DatePickerTile(
                  label: 'From',
                  date: fromDate,
                  placeholder: 'dd/mm/yyyy',
                  onPick: onFromPick,
                ),
                const SizedBox(height: 14),
                _DatePickerTile(
                  label: 'To',
                  date: toDate,
                  placeholder: 'dd/mm/yyyy',
                  onPick: onToPick,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onFilter,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.darkNavy,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Filter'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onReset,
                        child: const Text('Reset'),
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _DatePickerTile(
                    label: 'From',
                    date: fromDate,
                    placeholder: 'dd/mm/yyyy',
                    onPick: onFromPick,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _DatePickerTile(
                    label: 'To',
                    date: toDate,
                    placeholder: 'dd/mm/yyyy',
                    onPick: onToPick,
                  ),
                ),
                const SizedBox(width: 14),
                ElevatedButton(
                  onPressed: onFilter,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkNavy,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Filter'),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: onReset,
                  child: const Text('Reset'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _EventsCard extends StatelessWidget {
  final List<ExpenseEventModel> events;
  final bool loading;
  final ExpenseEventTab selectedTab;
  final int activeCount;
  final int deletedCount;
  final ValueChanged<String> searchChanged;
  final ValueChanged<ExpenseEventTab> onTabChanged;
  final ValueChanged<ExpenseEventModel> onEdit;
  final ValueChanged<ExpenseEventModel> onDelete;
  final ValueChanged<ExpenseEventModel> onConfirm;

  const _EventsCard({
    required this.events,
    required this.loading,
    required this.selectedTab,
    required this.activeCount,
    required this.deletedCount,
    required this.searchChanged,
    required this.onTabChanged,
    required this.onEdit,
    required this.onDelete,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 760;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Active Events',
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.darkNavy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    selectedTab == ExpenseEventTab.active
                        ? '$activeCount events'
                        : '$deletedCount deleted',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                _TabButton(
                  title: 'Active',
                  selected: selectedTab == ExpenseEventTab.active,
                  onTap: () => onTabChanged(ExpenseEventTab.active),
                ),
                const SizedBox(width: 8),
                _TabButton(
                  title: 'Deleted',
                  selected: selectedTab == ExpenseEventTab.deleted,
                  onTap: () => onTabChanged(ExpenseEventTab.deleted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: SizedBox(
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
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            )
          else if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No expense events found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
              Column(
                children: events
                    .map(
                      (event) => _MobileExpenseEventTile(
                    event: event,
                    deleted: selectedTab == ExpenseEventTab.deleted,
                    onEdit: () => onEdit(event),
                    onDelete: () => onDelete(event),
                    onConfirm: () => onConfirm(event),
                  ),
                )
                    .toList(),
              )
            else
              _ExpenseEventsTable(
                events: events,
                deleted: selectedTab == ExpenseEventTab.deleted,
                onEdit: onEdit,
                onDelete: onDelete,
                onConfirm: onConfirm,
              ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return selected
        ? ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.darkNavy,
        foregroundColor: Colors.white,
      ),
      child: Text(title),
    )
        : OutlinedButton(
      onPressed: onTap,
      child: Text(title),
    );
  }
}

class _ExpenseEventsTable extends StatelessWidget {
  final List<ExpenseEventModel> events;
  final bool deleted;
  final ValueChanged<ExpenseEventModel> onEdit;
  final ValueChanged<ExpenseEventModel> onDelete;
  final ValueChanged<ExpenseEventModel> onConfirm;

  const _ExpenseEventsTable({
    required this.events,
    required this.deleted,
    required this.onEdit,
    required this.onDelete,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 64,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Event Name')),
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Expected Amount')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Actions')),
        ],
        rows: events.map((event) {
          return DataRow(
            cells: [
              DataCell(Text(event.eventName)),
              DataCell(Text(_formatDate(event.dateOfEvent))),
              DataCell(
                Text(
                  money.format(event.expectedExpenditureAmount),
                  style: const TextStyle(
                    color: AppColors.red,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              DataCell(
                deleted
                    ? Text(event.deletedBy ?? '-')
                    : _StatusChip(event: event),
              ),
              DataCell(
                deleted
                    ? const Text('-')
                    : Row(
                  children: [
                    if (!event.isConfirmed)
                      TextButton.icon(
                        onPressed: () => onConfirm(event),
                        icon: const Icon(
                          LucideIcons.checkCircle,
                          size: 16,
                          color: AppColors.green,
                        ),
                        label: const Text(
                          'Confirm',
                          style: TextStyle(color: AppColors.green),
                        ),
                      ),
                    TextButton(
                      onPressed: () => onEdit(event),
                      child: const Text('Edit'),
                    ),
                    IconButton(
                      icon: const Icon(
                        LucideIcons.trash2,
                        color: AppColors.red,
                        size: 18,
                      ),
                      onPressed: () => onDelete(event),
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

class _MobileExpenseEventTile extends StatelessWidget {
  final ExpenseEventModel event;
  final bool deleted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onConfirm;

  const _MobileExpenseEventTile({
    required this.event,
    required this.deleted,
    required this.onEdit,
    required this.onDelete,
    required this.onConfirm,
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
              const Icon(LucideIcons.dollarSign, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  event.eventName,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (!deleted) _StatusChip(event: event),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Date', _formatDate(event.dateOfEvent)),
          _InfoLine('Time', event.time),
          _InfoLine('Duration', event.duration),
          _InfoLine('End Time', event.endTime),
          _InfoLine('Delegated', event.delegatedPersonel),
          _InfoLine(
            'Expected Amount',
            money.format(event.expectedExpenditureAmount),
            valueColor: AppColors.red,
          ),
          if (deleted) _InfoLine('Deleted By', event.deletedBy ?? '-'),
          if (!deleted) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!event.isConfirmed)
                  OutlinedButton.icon(
                    onPressed: onConfirm,
                    icon: const Icon(
                      LucideIcons.checkCircle,
                      size: 16,
                      color: AppColors.green,
                    ),
                    label: const Text('Confirm'),
                  ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(LucideIcons.pencil, size: 16),
                  label: const Text('Edit'),
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    LucideIcons.trash2,
                    color: AppColors.red,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ExpenseEventModel event;

  const _StatusChip({
    required this.event,
  });

  @override
  Widget build(BuildContext context) {
    if (event.isConfirmed) {
      return const Chip(
        label: Text('Confirmed'),
        visualDensity: VisualDensity.compact,
        labelStyle: TextStyle(
          color: AppColors.green,
          fontWeight: FontWeight.w900,
        ),
      );
    }

    final now = DateTime.now();
    final eventDate = DateTime(
      event.dateOfEvent.year,
      event.dateOfEvent.month,
      event.dateOfEvent.day,
    );
    final today = DateTime(now.year, now.month, now.day);

    String label = 'Upcoming';
    Color color = AppColors.navy;

    if (eventDate.isBefore(today)) {
      label = 'Past';
      color = Colors.orange;
    } else if (eventDate.isAtSameMomentAs(today)) {
      label = 'Today';
      color = AppColors.green;
    }

    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(
        color: color,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _ExpenseEventFormSheet extends StatefulWidget {
  final ExpenseEventModel? event;

  const _ExpenseEventFormSheet({
    this.event,
  });

  @override
  State<_ExpenseEventFormSheet> createState() => _ExpenseEventFormSheetState();
}

class _ExpenseEventFormSheetState extends State<_ExpenseEventFormSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController eventNameController;
  late final TextEditingController amountController;
  late final TextEditingController delegatedController;
  late final TextEditingController timeController;
  late final TextEditingController durationController;

  DateTime eventDate = DateTime.now();
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final event = widget.event;

    eventNameController = TextEditingController(text: event?.eventName ?? '');
    amountController = TextEditingController(
      text: event?.expectedExpenditureAmount.toString() ?? '',
    );
    delegatedController = TextEditingController(
      text: event?.delegatedPersonel ?? '',
    );
    timeController = TextEditingController(text: event?.time ?? '09:30:00');
    durationController =
        TextEditingController(text: event?.duration ?? '01:00:00');

    eventDate = event?.dateOfEvent ?? DateTime.now();
  }

  @override
  void dispose() {
    eventNameController.dispose();
    amountController.dispose();
    delegatedController.dispose();
    timeController.dispose();
    durationController.dispose();
    super.dispose();
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final current = _parseTime(controller.text);

    final picked = await showTimePicker(
      context: context,
      initialTime: current,
    );

    if (picked == null) return;

    controller.text =
    '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}:00';
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');

    if (parts.length < 2) {
      return const TimeOfDay(hour: 9, minute: 30);
    }

    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 30,
    );
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final event = ExpenseEventModel(
      id: widget.event?.id ?? 0,
      dateOfEvent: eventDate,
      time: timeController.text.trim(),
      duration: durationController.text.trim(),
      endTime: widget.event?.endTime ?? '',
      eventName: eventNameController.text.trim(),
      expectedExpenditureAmount: _toDouble(amountController),
      delegatedPersonel: delegatedController.text.trim(),
      isConfirmed: widget.event?.isConfirmed ?? false,
      confirmedAt: widget.event?.confirmedAt,
      createdAt: widget.event?.createdAt,
      modifiedAt: widget.event?.modifiedAt,
    );

    try {
      final controller = context.read<ExpenseEventController>();

      if (widget.event == null) {
        await controller.addEvent(event);
      } else {
        await controller.updateEvent(event);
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
    final editing = widget.event != null;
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
                      editing ? 'Edit Expense Event' : 'Add Expense Event',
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
                  controller: eventNameController,
                  label: 'Event Name',
                  requiredField: true,
                ),
                _DatePickerTile(
                  label: 'Date of Event',
                  date: eventDate,
                  placeholder: 'dd/mm/yyyy',
                  onPick: (date) => setState(() => eventDate = date),
                ),
                const SizedBox(height: 14),
                _TimeField(
                  controller: timeController,
                  label: 'Time',
                  onTap: () => _pickTime(timeController),
                ),
                _TimeField(
                  controller: durationController,
                  label: 'Duration',
                  onTap: () => _pickTime(durationController),
                ),
                _FormField(
                  controller: amountController,
                  label: 'Expected Expenditure Amount',
                  number: true,
                  requiredField: true,
                ),
                _FormField(
                  controller: delegatedController,
                  label: 'Delegated Personnel',
                  requiredField: true,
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
                    label: Text(saving ? 'Saving...' : 'Save Event'),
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
  final bool number;

  const _FormField({
    required this.controller,
    required this.label,
    this.requiredField = false,
    this.number = false,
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
        decoration: _inputDecoration(label),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final VoidCallback onTap;

  const _TimeField({
    required this.controller,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        readOnly: true,
        onTap: onTap,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }
          return null;
        },
        decoration: _inputDecoration(label).copyWith(
          suffixIcon: const Icon(LucideIcons.clock),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final String label;
  final DateTime? date;
  final String placeholder;
  final ValueChanged<DateTime> onPick;

  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.placeholder,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );

        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: _inputDecoration(label).copyWith(
          suffixIcon: const Icon(LucideIcons.calendarDays),
        ),
        child: Text(
          date == null ? placeholder : _formatDate(date),
          style: TextStyle(
            color: date == null ? AppColors.textMuted : AppColors.textDark,
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoLine(
      this.label,
      this.value, {
        this.valueColor,
      });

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
              'You are viewing saved expense events. Online refresh is unavailable.',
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

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd/MM/yyyy').format(date);
}