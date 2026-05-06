import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/social_event_local_data_source.dart';
import '../data/social_event_model.dart';
import '../data/social_event_remote_data_source.dart';
import '../data/social_event_repository.dart';
import 'social_event_controller.dart';

class SocialEventsPage extends StatelessWidget {
  const SocialEventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => SocialEventController(
        repository: SocialEventRepository(
          remote: SocialEventRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: SocialEventLocalDataSource(),
        ),
      )..load(),
      child: const _SocialEventsView(),
    );
  }
}

class _SocialEventsView extends StatefulWidget {
  const _SocialEventsView();

  @override
  State<_SocialEventsView> createState() => _SocialEventsViewState();
}

class _SocialEventsViewState extends State<_SocialEventsView> {
  String search = '';
  DateTime? fromDate;
  DateTime? toDate;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SocialEventController>();

    final filtered = controller.currentEvents.where((event) {
      final query = search.toLowerCase();

      return event.eventName.toLowerCase().contains(query) ||
          event.category.toLowerCase().contains(query) ||
          event.startTime.toLowerCase().contains(query) ||
          event.endTime.toLowerCase().contains(query);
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

  Future<void> _showEventForm(
      BuildContext context, [
        SocialEventModel? event,
      ]) async {
    final controller = context.read<SocialEventController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _SocialEventFormSheet(event: event),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDelete(
      BuildContext context,
      SocialEventModel event,
      ) async {
    final controller = context.read<SocialEventController>();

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

    try {
      await controller.deleteEvent(event.id);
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
                refreshing ? 'Social Events • Syncing...' : 'Social Events',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Organize and manage company social gatherings',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final button = ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Create Event'),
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

    final children = [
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
    ];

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
          compact
              ? Column(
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
              : Row(children: children),
        ],
      ),
    );
  }
}
class _EventsCard extends StatelessWidget {
  final List<SocialEventModel> events;
  final bool loading;
  final SocialEventTab selectedTab;
  final int activeCount;
  final int deletedCount;
  final ValueChanged<String> searchChanged;
  final ValueChanged<SocialEventTab> onTabChanged;
  final ValueChanged<SocialEventModel> onEdit;
  final ValueChanged<SocialEventModel> onDelete;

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
                    selectedTab == SocialEventTab.active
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
                  selected: selectedTab == SocialEventTab.active,
                  onTap: () => onTabChanged(SocialEventTab.active),
                ),
                const SizedBox(width: 8),
                _TabButton(
                  title: 'Deleted',
                  selected: selectedTab == SocialEventTab.deleted,
                  onTap: () => onTabChanged(SocialEventTab.deleted),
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
                'No events found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
              Column(
                children: events
                    .map(
                      (event) => _MobileEventTile(
                    event: event,
                    deleted: selectedTab == SocialEventTab.deleted,
                    onEdit: () => onEdit(event),
                    onDelete: () => onDelete(event),
                  ),
                )
                    .toList(),
              )
            else
              _EventsTable(
                events: events,
                deleted: selectedTab == SocialEventTab.deleted,
                onEdit: onEdit,
                onDelete: onDelete,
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
class _EventsTable extends StatelessWidget {
  final List<SocialEventModel> events;
  final bool deleted;
  final ValueChanged<SocialEventModel> onEdit;
  final ValueChanged<SocialEventModel> onDelete;

  const _EventsTable({
    required this.events,
    required this.deleted,
    required this.onEdit,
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
        columns: [
          const DataColumn(label: Text('Event Name')),
          const DataColumn(label: Text('Category')),
          const DataColumn(label: Text('Date')),
          const DataColumn(label: Text('Time')),
          DataColumn(label: Text(deleted ? 'Deleted By' : 'Status')),
          const DataColumn(label: Text('Actions')),
        ],
        rows: events.map((event) {
          return DataRow(
            cells: [
              DataCell(Text(event.eventName)),
              DataCell(Text(event.category)),
              DataCell(Text(_formatDate(event.dateOfEvent))),
              DataCell(Text('${event.startTime} - ${event.endTime}')),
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

class _MobileEventTile extends StatelessWidget {
  final SocialEventModel event;
  final bool deleted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileEventTile({
    required this.event,
    required this.deleted,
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
              const Icon(LucideIcons.calendarDays, color: AppColors.navy),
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
          _InfoLine('Category', event.category),
          _InfoLine('Date', _formatDate(event.dateOfEvent)),
          _InfoLine('Time', '${event.startTime} - ${event.endTime}'),
          if (deleted) _InfoLine('Deleted By', event.deletedBy ?? '-'),
          if (!deleted) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(LucideIcons.pencil, size: 16),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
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
  final SocialEventModel event;

  const _StatusChip({
    required this.event,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final eventDate = DateTime(
      event.dateOfEvent.year,
      event.dateOfEvent.month,
      event.dateOfEvent.day,
    );
    final today = DateTime(now.year, now.month, now.day);

    String label = 'Upcoming';
    Color color = AppColors.green;

    if (eventDate.isBefore(today)) {
      label = 'Past';
      color = Colors.orange;
    } else if (eventDate.isAtSameMomentAs(today)) {
      label = 'Today';
      color = AppColors.navy;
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
class _SocialEventFormSheet extends StatefulWidget {
  final SocialEventModel? event;

  const _SocialEventFormSheet({
    this.event,
  });

  @override
  State<_SocialEventFormSheet> createState() => _SocialEventFormSheetState();
}

class _SocialEventFormSheetState extends State<_SocialEventFormSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController categoryController;
  late final TextEditingController startTimeController;
  late final TextEditingController endTimeController;

  DateTime eventDate = DateTime.now();
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final event = widget.event;

    nameController = TextEditingController(text: event?.eventName ?? '');
    categoryController = TextEditingController(text: event?.category ?? '');
    startTimeController = TextEditingController(text: event?.startTime ?? '14:30:00');
    endTimeController = TextEditingController(text: event?.endTime ?? '15:30:00');
    eventDate = event?.dateOfEvent ?? DateTime.now();
  }

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    startTimeController.dispose();
    endTimeController.dispose();
    super.dispose();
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
    if (parts.length < 2) return const TimeOfDay(hour: 14, minute: 30);

    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 14,
      minute: int.tryParse(parts[1]) ?? 30,
    );
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final event = SocialEventModel(
      id: widget.event?.id ?? 0,
      eventName: nameController.text.trim(),
      category: categoryController.text.trim(),
      dateOfEvent: eventDate,
      startTime: startTimeController.text.trim(),
      endTime: endTimeController.text.trim(),
      createdAt: widget.event?.createdAt,
      modifiedAt: widget.event?.modifiedAt,
    );

    try {
      final controller = context.read<SocialEventController>();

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
                      editing ? 'Edit Social Event' : 'Create Social Event',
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
                  label: 'Event Name',
                  requiredField: true,
                ),
                _FormField(
                  controller: categoryController,
                  label: 'Category',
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
                  controller: startTimeController,
                  label: 'Start Time',
                  onTap: () => _pickTime(startTimeController),
                ),
                _TimeField(
                  controller: endTimeController,
                  label: 'End Time',
                  onTap: () => _pickTime(endTimeController),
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
              'You are viewing saved social events. Online refresh is unavailable.',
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