import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../data/expense_model.dart';
import '../data/expense_remote_data_source.dart';
import 'expense_controller.dart';

class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => ExpenseController(
        remote: ExpenseRemoteDataSource(
          apiClient: ApiClient(authService: authService),
        ),
      )..load(),
      child: const _ExpensesView(),
    );
  }
}

class _ExpensesView extends StatefulWidget {
  const _ExpensesView();

  @override
  State<_ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends State<_ExpensesView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ExpenseController>();
    final query = search.trim().toLowerCase();
    final filtered = query.isEmpty
        ? controller.expenses
        : controller.expenses.where((expense) {
            return expense.category.toLowerCase().contains(query) ||
                expense.narration.toLowerCase().contains(query) ||
                expense.notes.toLowerCase().contains(query) ||
                expense.paymentMethod.toLowerCase().contains(query) ||
                expense.department.toLowerCase().contains(query);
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
                    _Header(
                      onAdd: () => _showExpenseForm(context),
                      onClassifications: () => _showClassifications(context),
                    ),
                    const SizedBox(height: 18),
                    _Filters(
                      classifications: controller.classifications,
                      selectedCategory: controller.categoryFilter,
                      onSearch: (value) => setState(() => search = value),
                      onCategoryChanged: (value) {
                        controller.setCategoryFilter(value);
                        controller.load();
                      },
                      onReset: () {
                        controller.setCategoryFilter(null);
                        setState(() => search = '');
                        controller.load();
                      },
                    ),
                    const SizedBox(height: 18),
                    _ReportDownloadCard(
                      categories: controller.classifications,
                      paymentMethods: controller.paymentMethods,
                      onDownload: (request) =>
                          _downloadReport(context, request),
                    ),
                    const SizedBox(height: 18),
                    if (controller.error != null) ...[
                      _Banner(message: controller.error!),
                      const SizedBox(height: 18),
                    ],
                    _Stats(
                      count: filtered.length,
                      total: controller.totalAmount,
                      categories: controller.classifications.length,
                      paymentMethods: controller.paymentMethods.length,
                    ),
                    const SizedBox(height: 18),
                    _ExpensesCard(
                      expenses: filtered,
                      loading: controller.loading,
                      onEdit: (expense) => _showExpenseForm(context, expense),
                      onDelete: (expense) => _deleteExpense(context, expense),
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

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action, {
    String message = 'Action completed successfully.',
  }) async {
    try {
      await action();
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showExpenseForm(
    BuildContext context, [
    ExpenseModel? expense,
  ]) async {
    final controller = context.read<ExpenseController>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: controller,
        child: _ExpenseForm(expense: expense),
      ),
    );
  }

  Future<void> _showClassifications(BuildContext context) async {
    final controller = context.read<ExpenseController>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: controller,
        child: const _ClassificationSheet(),
      ),
    );
  }

  Future<void> _deleteExpense(
    BuildContext context,
    ExpenseModel expense,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('Delete ${expense.narration}?'),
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
      () => context.read<ExpenseController>().deleteExpense(expense.id),
    );
  }

  Future<void> _downloadReport(
    BuildContext context,
    _ExpenseReportRequest request,
  ) async {
    await _run(
      context,
      () => context.read<ExpenseController>().downloadReport(
        scope: request.scope,
        format: request.format,
        startDate: request.startDate,
        endDate: request.endDate,
        category: request.category,
        userId: request.userId,
        vehicleId: request.vehicleId,
        paymentMethod: request.paymentMethod,
      ),
      message: 'Report downloaded successfully.',
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onAdd;
  final VoidCallback onClassifications;

  const _Header({required this.onAdd, required this.onClassifications});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 740;

    final title = const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Expenses',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 10),
        Text(
          'Capture expense movements and export financial reports',
          style: TextStyle(color: Colors.white70),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: onClassifications,
          icon: const Icon(LucideIcons.layers, size: 18),
          label: const Text('Categories'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white54),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        ElevatedButton.icon(
          onPressed: onAdd,
          icon: const Icon(LucideIcons.plus),
          label: const Text('Add Expense'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.yellow,
            foregroundColor: AppColors.textDark,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.darkNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 18), actions],
            )
          : Row(
              children: [
                Expanded(child: title),
                actions,
              ],
            ),
    );
  }
}

class _Filters extends StatelessWidget {
  final List<String> classifications;
  final String? selectedCategory;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onReset;

  const _Filters({
    required this.classifications,
    required this.selectedCategory,
    required this.onSearch,
    required this.onCategoryChanged,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: TextField(
              onChanged: onSearch,
              decoration: _inputDecoration(
                'Search expenses',
              ).copyWith(prefixIcon: const Icon(LucideIcons.search)),
            ),
          ),
          SizedBox(
            width: 240,
            child: DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              decoration: _inputDecoration('Category'),
              items: [
                for (final category in classifications)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: onCategoryChanged,
            ),
          ),
          TextButton.icon(
            onPressed: onReset,
            icon: const Icon(LucideIcons.x, size: 18),
            label: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  final int count;
  final double total;
  final int categories;
  final int paymentMethods;

  const _Stats({
    required this.count,
    required this.total,
    required this.categories,
    required this.paymentMethods,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;
    final money = NumberFormat.currency(symbol: r'$');

    return GridView.count(
      crossAxisCount: compact ? 1 : 4,
      childAspectRatio: compact ? 3 : 2.3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      children: [
        _StatTile(title: 'Records', value: count.toString()),
        _StatTile(title: 'Total', value: money.format(total)),
        _StatTile(title: 'Categories', value: categories.toString()),
        _StatTile(title: 'Methods', value: paymentMethods.toString()),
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
      decoration: _cardDecoration(),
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
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpensesCard extends StatelessWidget {
  final List<ExpenseModel> expenses;
  final bool loading;
  final ValueChanged<ExpenseModel> onEdit;
  final ValueChanged<ExpenseModel> onDelete;

  const _ExpensesCard({
    required this.expenses,
    required this.loading,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 760;

    return Container(
      width: double.infinity,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'Expense Register',
              style: TextStyle(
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
          else if (expenses.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'No expenses found.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (mobile)
            for (final expense in expenses)
              _MobileExpenseTile(
                expense: expense,
                onEdit: () => onEdit(expense),
                onDelete: () => onDelete(expense),
              )
          else
            _ExpensesTable(
              expenses: expenses,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }
}

class _ExpensesTable extends StatelessWidget {
  final List<ExpenseModel> expenses;
  final ValueChanged<ExpenseModel> onEdit;
  final ValueChanged<ExpenseModel> onDelete;

  const _ExpensesTable({
    required this.expenses,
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
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Amount')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Narration')),
          DataColumn(label: Text('Method')),
          DataColumn(label: Text('Department')),
          DataColumn(label: Text('Actions')),
        ],
        rows: [
          for (final expense in expenses)
            DataRow(
              cells: [
                DataCell(Text(expense.id.toString())),
                DataCell(Text(_formatDate(expense.expenseDate))),
                DataCell(Text(money.format(expense.amount))),
                DataCell(Text(expense.category)),
                DataCell(Text(expense.narration)),
                DataCell(Text(expense.paymentMethod)),
                DataCell(Text(expense.department)),
                DataCell(
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(LucideIcons.pencil, size: 18),
                        onPressed: () => onEdit(expense),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(
                          LucideIcons.trash2,
                          color: AppColors.red,
                          size: 18,
                        ),
                        onPressed: () => onDelete(expense),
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
}

class _MobileExpenseTile extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileExpenseTile({
    required this.expense,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: r'$');

    return ListTile(
      title: Text(expense.narration),
      subtitle: Text(
        '${expense.category} - ${_formatDate(expense.expenseDate)}',
      ),
      leading: Text(
        money.format(expense.amount),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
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
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  final ExpenseModel? expense;

  const _ExpenseForm({this.expense});

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final formKey = GlobalKey<FormState>();

  late DateTime expenseDate;
  late String category;
  late String paymentMethod;
  late final TextEditingController amountController;
  late final TextEditingController narrationController;
  late final TextEditingController notesController;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    final controller = context.read<ExpenseController>();
    expenseDate = expense?.expenseDate ?? DateTime.now();
    category = expense?.category.isNotEmpty == true
        ? expense!.category
        : (controller.classifications.isEmpty
              ? ''
              : controller.classifications.first);
    paymentMethod = expense?.paymentMethod.isNotEmpty == true
        ? expense!.paymentMethod
        : (controller.paymentMethods.isEmpty
              ? 'Cash'
              : controller.paymentMethods.first);
    amountController = TextEditingController(
      text: expense?.amount.toString() ?? '',
    );
    narrationController = TextEditingController(text: expense?.narration ?? '');
    notesController = TextEditingController(text: expense?.notes ?? '');
  }

  @override
  void dispose() {
    amountController.dispose();
    narrationController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    final auth = context.read<AuthController>();
    final userId =
        int.tryParse(auth.user?.id ?? '') ?? widget.expense?.userId ?? 0;
    final expense = ExpenseModel(
      id: widget.expense?.id ?? 0,
      userId: userId,
      userFirstName: widget.expense?.userFirstName ?? '',
      userLastName: widget.expense?.userLastName ?? '',
      expenseDate: expenseDate,
      createdAt: widget.expense?.createdAt,
      amount: double.tryParse(amountController.text.trim()) ?? 0,
      category: category.trim(),
      narration: narrationController.text.trim(),
      notes: notesController.text.trim(),
      paymentMethod: paymentMethod.trim(),
      department: widget.expense?.department ?? auth.user?.department ?? '',
    );

    try {
      await context.read<ExpenseController>().saveExpense(expense);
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
    final controller = context.watch<ExpenseController>();
    final editing = widget.expense != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
                      editing ? 'Edit Expense' : 'Add Expense',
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
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: expenseDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => expenseDate = picked);
                  },
                  child: InputDecorator(
                    decoration: _inputDecoration('Expense Date').copyWith(
                      suffixIcon: const Icon(LucideIcons.calendarDays),
                    ),
                    child: Text(_formatDate(expenseDate)),
                  ),
                ),
                const SizedBox(height: 14),
                _EditableDropdown(
                  label: 'Category',
                  value: category,
                  options: controller.classifications,
                  onChanged: (value) => setState(() => category = value),
                ),
                const SizedBox(height: 14),
                _EditableDropdown(
                  label: 'Payment Method',
                  value: paymentMethod,
                  options: controller.paymentMethods,
                  onChanged: (value) => setState(() => paymentMethod = value),
                ),
                const SizedBox(height: 14),
                _TextInput(
                  controller: amountController,
                  label: 'Amount',
                  number: true,
                  requiredField: true,
                ),
                _TextInput(
                  controller: narrationController,
                  label: 'Narration',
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
                    onPressed: controller.saving ? null : _save,
                    icon: controller.saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(LucideIcons.save),
                    label: Text(controller.saving ? 'Saving...' : 'Save'),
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

class _EditableDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const _EditableDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedOptions = _uniqueNonEmptyValues([
      ...options,
      if (value.trim().isNotEmpty) value,
    ]);

    if (normalizedOptions.isEmpty) {
      return TextFormField(
        initialValue: value,
        onChanged: onChanged,
        validator: (current) {
          if (current == null || current.trim().isEmpty) {
            return '$label is required';
          }
          return null;
        },
        decoration: _inputDecoration(label),
      );
    }

    final selectedValue = normalizedOptions.contains(value.trim())
        ? value.trim()
        : normalizedOptions.first;

    return DropdownButtonFormField<String>(
      initialValue: selectedValue,
      decoration: _inputDecoration(label),
      items: [
        for (final option in normalizedOptions)
          DropdownMenuItem(value: option, child: Text(option)),
      ],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
      validator: (current) {
        if (current == null || current.trim().isEmpty) {
          return '$label is required';
        }
        return null;
      },
    );
  }
}

class _TextInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool number;
  final bool requiredField;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  const _TextInput({
    required this.controller,
    required this.label,
    this.number = false,
    this.requiredField = false,
    this.maxLines = 1,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        onChanged: onChanged,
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

class _ClassificationSheet extends StatefulWidget {
  const _ClassificationSheet();

  @override
  State<_ClassificationSheet> createState() => _ClassificationSheetState();
}

class _ClassificationSheetState extends State<_ClassificationSheet> {
  final categoryController = TextEditingController();
  ExpenseClassification? selectedCategory;

  @override
  void dispose() {
    categoryController.dispose();
    super.dispose();
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function(ExpenseController controller) action,
    String message,
  ) async {
    try {
      await action(context.read<ExpenseController>());
      if (!context.mounted) return;
      setState(() {
        categoryController.clear();
        selectedCategory = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ExpenseController>();
    final selectedId = selectedCategory?.id ?? 0;
    final hasSelectedCategory = selectedId > 0;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Expense Categories',
                    style: TextStyle(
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
              _TextInput(
                controller: categoryController,
                label: selectedCategory == null
                    ? 'New Category'
                    : 'Selected Category',
                requiredField: true,
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: controller.saving
                        ? null
                        : () => _run(
                            context,
                            (controller) => controller.addClassification(
                              categoryController.text.trim(),
                            ),
                            'Category added successfully.',
                          ),
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: const Text('Add'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkNavy,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: controller.saving || !hasSelectedCategory
                        ? null
                        : () => _run(context, (controller) {
                            return controller.updateClassification(
                              id: selectedId,
                              category: categoryController.text.trim(),
                            );
                          }, 'Category updated successfully.'),
                    icon: const Icon(LucideIcons.save, size: 18),
                    label: const Text('Update'),
                  ),
                  OutlinedButton.icon(
                    onPressed: controller.saving || !hasSelectedCategory
                        ? null
                        : () => _confirmDelete(context, selectedCategory!),
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              if (controller.classificationItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No categories yet.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              else
                for (final category in controller.classificationItems)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: selectedCategory?.id == category.id,
                    selectedTileColor: AppColors.softYellow,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.softYellow,
                      foregroundColor: AppColors.textDark,
                      child: Text(category.id.toString()),
                    ),
                    title: Text(category.category),
                    trailing: selectedCategory?.id == category.id
                        ? const Icon(LucideIcons.check, color: AppColors.navy)
                        : null,
                    onTap: () {
                      setState(() {
                        selectedCategory = category;
                        categoryController.text = category.category;
                      });
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpenseClassification category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text('Delete ${category.category}?'),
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
      (controller) => controller.deleteClassification(category.id),
      'Category deleted successfully.',
    );
  }
}

class _ReportDownloadCard extends StatefulWidget {
  final List<String> categories;
  final List<String> paymentMethods;
  final ValueChanged<_ExpenseReportRequest> onDownload;

  const _ReportDownloadCard({
    required this.categories,
    required this.paymentMethods,
    required this.onDownload,
  });

  @override
  State<_ReportDownloadCard> createState() => _ReportDownloadCardState();
}

class _ReportDownloadCardState extends State<_ReportDownloadCard> {
  ExpenseReportScope scope = ExpenseReportScope.all;
  ExpenseReportFormat format = ExpenseReportFormat.pdf;
  DateTime startDate = DateTime(DateTime.now().year, 1, 1);
  DateTime endDate = DateTime.now();
  String? category;
  String? paymentMethod;
  final userIdController = TextEditingController();
  final vehicleIdController = TextEditingController();

  @override
  void dispose() {
    userIdController.dispose();
    vehicleIdController.dispose();
    super.dispose();
  }

  void _download() {
    widget.onDownload(
      _ExpenseReportRequest(
        scope: scope,
        format: format,
        startDate: startDate,
        endDate: endDate,
        category: category,
        userId: int.tryParse(userIdController.text.trim()),
        vehicleId: int.tryParse(vehicleIdController.text.trim()),
        paymentMethod: paymentMethod,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Expense Reports',
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<ExpenseReportScope>(
                  initialValue: scope,
                  decoration: _inputDecoration('Report Type'),
                  items: const [
                    DropdownMenuItem(
                      value: ExpenseReportScope.all,
                      child: Text('All'),
                    ),
                    DropdownMenuItem(
                      value: ExpenseReportScope.category,
                      child: Text('By Category'),
                    ),
                    DropdownMenuItem(
                      value: ExpenseReportScope.user,
                      child: Text('By User'),
                    ),
                    DropdownMenuItem(
                      value: ExpenseReportScope.vehicle,
                      child: Text('By Vehicle'),
                    ),
                    DropdownMenuItem(
                      value: ExpenseReportScope.paymentMethod,
                      child: Text('By Payment Method'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      scope = value;
                      if (scope != ExpenseReportScope.all) {
                        format = ExpenseReportFormat.pdf;
                      }
                    });
                  },
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<ExpenseReportFormat>(
                  initialValue: format,
                  decoration: _inputDecoration('Format'),
                  items: [
                    const DropdownMenuItem(
                      value: ExpenseReportFormat.pdf,
                      child: Text('PDF'),
                    ),
                    if (scope == ExpenseReportScope.all)
                      const DropdownMenuItem(
                        value: ExpenseReportFormat.excel,
                        child: Text('Excel'),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => format = value);
                  },
                ),
              ),
              _DateButton(
                label: 'Start',
                date: startDate,
                onPick: (value) => setState(() => startDate = value),
              ),
              _DateButton(
                label: 'End',
                date: endDate,
                onPick: (value) => setState(() => endDate = value),
              ),
              if (scope == ExpenseReportScope.category)
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: _inputDecoration('Category'),
                    items: [
                      for (final item in widget.categories)
                        DropdownMenuItem(value: item, child: Text(item)),
                    ],
                    onChanged: (value) => setState(() => category = value),
                  ),
                ),
              if (scope == ExpenseReportScope.user)
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: userIdController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('User ID'),
                  ),
                ),
              if (scope == ExpenseReportScope.vehicle)
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: vehicleIdController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Vehicle ID'),
                  ),
                ),
              if (scope == ExpenseReportScope.paymentMethod)
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<String>(
                    initialValue: paymentMethod,
                    decoration: _inputDecoration('Payment Method'),
                    items: [
                      for (final item in widget.paymentMethods)
                        DropdownMenuItem(value: item, child: Text(item)),
                    ],
                    onChanged: (value) {
                      setState(() => paymentMethod = value);
                    },
                  ),
                ),
              ElevatedButton.icon(
                onPressed: _download,
                icon: const Icon(LucideIcons.download, size: 18),
                label: const Text('Download'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onPick;

  const _DateButton({
    required this.label,
    required this.date,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) onPick(picked);
      },
      icon: const Icon(LucideIcons.calendarDays, size: 18),
      label: Text('$label ${_formatDate(date)}'),
    );
  }
}

class _ExpenseReportRequest {
  final ExpenseReportScope scope;
  final ExpenseReportFormat format;
  final DateTime startDate;
  final DateTime endDate;
  final String? category;
  final int? userId;
  final int? vehicleId;
  final String? paymentMethod;

  const _ExpenseReportRequest({
    required this.scope,
    required this.format,
    required this.startDate,
    required this.endDate,
    this.category,
    this.userId,
    this.vehicleId,
    this.paymentMethod,
  });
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

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: AppColors.borderYellow),
  );
}

List<String> _uniqueNonEmptyValues(Iterable<String> values) {
  final seen = <String>{};
  final unique = <String>[];

  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || seen.contains(trimmed)) continue;

    seen.add(trimmed);
    unique.add(trimmed);
  }

  return unique;
}

String _formatDate(DateTime date) {
  return DateFormat('dd/MM/yyyy').format(date);
}
