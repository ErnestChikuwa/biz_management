import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_colors.dart';
import 'auth/presentation/auth_controller.dart';
import 'dashboard/presentation/widgets/app_shell.dart';

enum ReportFilterType { text, dateRange }

class ReportFilter {
  final String keyName;
  final String label;
  final ReportFilterType type;
  final bool required;
  final String? startQueryName;
  final String? endQueryName;

  const ReportFilter.text({
    required this.keyName,
    required this.label,
    this.required = false,
  }) : type = ReportFilterType.text,
       startQueryName = null,
       endQueryName = null;

  const ReportFilter.dateRange({
    this.keyName = 'dateRange',
    this.label = 'Date Range',
    this.required = false,
    this.startQueryName = 'startDate',
    this.endQueryName = 'endDate',
  }) : type = ReportFilterType.dateRange;
}

class ReportDefinition {
  final String title;
  final String description;
  final String endpoint;
  final IconData icon;
  final List<ReportFilter> filters;
  final List<String> amountFields;
  final List<String> dateFields;
  final List<String> groupFields;

  const ReportDefinition({
    required this.title,
    required this.description,
    required this.endpoint,
    required this.icon,
    this.filters = const [],
    this.amountFields = const [],
    this.dateFields = const [],
    this.groupFields = const [],
  });

  bool get needsInput {
    return filters.any((filter) => filter.required);
  }
}

class ReportModule {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<ReportDefinition> reports;

  const ReportModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.reports,
  });
}

class ReportModules {
  static const usersDepartments = ReportModule(
    title: 'Users & Departments',
    subtitle: 'User access, positions, and department registers',
    icon: LucideIcons.users,
    reports: [
      ReportDefinition(
        title: 'Users Register',
        description: 'All system users',
        endpoint: '/Users',
        icon: LucideIcons.user,
        groupFields: ['department', 'position', 'role'],
      ),
      ReportDefinition(
        title: 'Department Register',
        description: 'All departments',
        endpoint: '/Departments',
        icon: LucideIcons.building2,
        groupFields: ['name', 'departmentName'],
      ),
    ],
  );

  static const inDrive = ReportModule(
    title: 'InDrive',
    subtitle: 'Vehicle asset, cashup, and audit reporting',
    icon: LucideIcons.car,
    reports: [
      ReportDefinition(
        title: 'Vehicle Asset Register',
        description: 'Active vehicles',
        endpoint: '/indrive/Vehicles/load-vehicles',
        icon: LucideIcons.car,
        amountFields: ['purchasePrice', 'dailyIncome', 'value'],
        dateFields: ['purchaseDate', 'createdAt'],
        groupFields: ['status', 'make', 'model'],
      ),
      ReportDefinition(
        title: 'Sold Vehicles',
        description: 'Sold fleet assets',
        endpoint: '/indrive/Vehicles/load-sold-vehicles',
        icon: LucideIcons.badgeDollarSign,
        amountFields: ['sellingPrice', 'salePrice', 'purchasePrice'],
        dateFields: ['soldDate', 'saleDate', 'purchaseDate'],
        groupFields: ['make', 'model', 'status'],
      ),
      ReportDefinition(
        title: 'Deleted Vehicle Audit',
        description: 'Deleted vehicles',
        endpoint: '/indrive/Vehicles/load-deleted-vehicles',
        icon: LucideIcons.fileX,
        amountFields: ['purchasePrice', 'dailyIncome'],
        dateFields: ['deletedAt', 'purchaseDate'],
        groupFields: ['deletedBy', 'make', 'model'],
      ),
      ReportDefinition(
        title: 'Cashup List',
        description: 'All cashups',
        endpoint: '/indrive/CashUps',
        icon: LucideIcons.receipt,
        amountFields: ['amount', 'totalAmount', 'cashAmount', 'dailyIncome'],
        dateFields: ['cashUpDate', 'date', 'createdAt'],
        groupFields: ['status', 'userName', 'driverName', 'vehicleName'],
      ),
      ReportDefinition(
        title: 'Cashup Status',
        description: 'Cashup status breakdown',
        endpoint: '/indrive/CashUps',
        icon: LucideIcons.badgeCheck,
        amountFields: ['amount', 'totalAmount', 'cashAmount'],
        groupFields: ['status', 'approvalStatus', 'reversalStatus'],
      ),
      ReportDefinition(
        title: 'Driver/User Cashups',
        description: 'Cashups grouped by driver or user',
        endpoint: '/indrive/CashUps',
        icon: LucideIcons.users,
        amountFields: ['amount', 'totalAmount', 'cashAmount'],
        groupFields: ['driverName', 'userName', 'createdBy'],
      ),
      ReportDefinition(
        title: 'All Vehicles Income Statement',
        description: 'InDrive income summary',
        endpoint: '/indrive/IncomeStatement/all-vehicles',
        icon: LucideIcons.fileBarChart,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: [
          'totalCashUps',
          'totalOtherIncomes',
          'totalIncome',
          'totalExpenses',
          'netIncome',
        ],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'Vehicle Income Statement',
        description: 'Income statement by vehicle',
        endpoint: '/indrive/IncomeStatement/vehicle/{vehicleId}',
        icon: LucideIcons.car,
        filters: [
          ReportFilter.text(
            keyName: 'vehicleId',
            label: 'Vehicle ID',
            required: true,
          ),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: [
          'totalCashUps',
          'totalOtherIncomes',
          'totalIncome',
          'totalExpenses',
          'netIncome',
        ],
        groupFields: ['vehicleName', 'numberPlate'],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'Vehicle Cashbook',
        description: 'Cashbook formula by vehicle',
        endpoint: '/indrive/cashbook/vehicle/{vehicleId}',
        icon: LucideIcons.bookOpen,
        filters: [
          ReportFilter.text(
            keyName: 'vehicleId',
            label: 'Vehicle ID',
            required: true,
          ),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: ['totalCashUps', 'totalExpenses', 'netCashPosition'],
        groupFields: ['vehicleName', 'numberPlate'],
        dateFields: ['startDate', 'endDate'],
      ),
    ],
  );

  static const financial = ReportModule(
    title: 'Financial',
    subtitle: 'Expenses, other income, orders, and cashbook reporting',
    icon: LucideIcons.trendingUp,
    reports: [
      ReportDefinition(
        title: 'Expenses Table',
        description: 'All expenses',
        endpoint: '/universal/Expenses/get-all-expenses',
        icon: LucideIcons.receipt,
        amountFields: ['amount', 'totalAmount'],
        dateFields: ['date', 'expenseDate', 'createdAt'],
        groupFields: ['category', 'paymentMethod', 'classification'],
      ),
      ReportDefinition(
        title: 'Expenses By Category',
        description: 'Category filter',
        endpoint: '/universal/Expenses/load-expenses-by-category/{category}',
        icon: LucideIcons.pieChart,
        filters: [
          ReportFilter.text(
            keyName: 'category',
            label: 'Category',
            required: true,
          ),
        ],
        amountFields: ['amount', 'totalAmount'],
        groupFields: ['category', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Expense Classifications',
        description: 'Classification breakdown',
        endpoint: '/universal/Expenses/load-classifications',
        icon: LucideIcons.layers,
        groupFields: ['classification', 'name'],
      ),
      ReportDefinition(
        title: 'Payment Methods',
        description: 'Expense payment methods',
        endpoint: '/universal/Expenses/load-payment-methods',
        icon: LucideIcons.creditCard,
        groupFields: ['paymentMethod', 'name'],
      ),
      ReportDefinition(
        title: 'Other Income',
        description: 'Other income table',
        endpoint: '/universal/OtherIncomes/load-all',
        icon: LucideIcons.wallet,
        amountFields: ['amount', 'totalAmount'],
        dateFields: ['date', 'incomeDate', 'createdAt'],
        groupFields: ['department', 'category', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Transfer Outs',
        description: 'All outgoing transfers',
        endpoint: '/universal/TransferOut/get-all-transfer-outs',
        icon: LucideIcons.send,
        amountFields: ['amount'],
        dateFields: ['transferDate', 'createdAt', 'updatedAt'],
        groupFields: ['domain', 'destination', 'createdBy'],
      ),
      ReportDefinition(
        title: 'Transfer Outs By Domain',
        description: 'Outgoing transfers for one domain',
        endpoint: '/universal/TransferOut/get-transfer-outs-by-domain/{domain}',
        icon: LucideIcons.filter,
        filters: [
          ReportFilter.text(keyName: 'domain', label: 'Domain', required: true),
        ],
        amountFields: ['amount'],
        dateFields: ['transferDate', 'createdAt', 'updatedAt'],
        groupFields: ['destination', 'reason', 'createdBy'],
      ),
      ReportDefinition(
        title: 'Transfer Outs By Date',
        description: 'Outgoing transfers in a date range',
        endpoint: '/universal/TransferOut/get-transfer-outs-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [
          ReportFilter.text(keyName: 'domain', label: 'Domain'),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: ['amount'],
        dateFields: ['transferDate', 'createdAt', 'updatedAt'],
        groupFields: ['domain', 'destination', 'reason'],
      ),
      ReportDefinition(
        title: 'Deleted Transfer Outs',
        description: 'Deleted transfer audit',
        endpoint: '/universal/TransferOut/get-deleted-transfer-outs',
        icon: LucideIcons.fileX,
        filters: [ReportFilter.text(keyName: 'domain', label: 'Domain')],
        amountFields: ['amount'],
        dateFields: ['transferDate', 'createdAt', 'updatedAt'],
        groupFields: ['domain', 'destination', 'createdBy'],
      ),
      ReportDefinition(
        title: 'Cashbook Summary',
        description: 'Cashbook movements',
        endpoint: '/butchery/CashBook/get-cashbook',
        icon: LucideIcons.bookOpen,
        amountFields: ['amount', 'debit', 'credit', 'balance'],
        dateFields: ['date', 'transactionDate', 'createdAt'],
        groupFields: ['type', 'transactionType', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Orders Report',
        description: 'All supplier orders',
        endpoint: '/Orders/get-all-orders',
        icon: LucideIcons.clipboardList,
        amountFields: ['amount', 'totalAmount', 'balance'],
        dateFields: ['orderDate', 'date', 'createdAt'],
        groupFields: ['supplierName', 'status', 'paymentStatus'],
      ),
      ReportDefinition(
        title: 'Supplier Order History',
        description: 'Orders by supplier',
        endpoint: '/Orders/get-orders-by-supplier/{supplierId}',
        icon: LucideIcons.history,
        filters: [
          ReportFilter.text(
            keyName: 'supplierId',
            label: 'Supplier ID',
            required: true,
          ),
        ],
        amountFields: ['amount', 'totalAmount', 'balance'],
        groupFields: ['status', 'paymentStatus'],
      ),
      ReportDefinition(
        title: 'Supplier Outstanding Balance',
        description: 'Balance by supplier',
        endpoint: '/Orders/get-supplier-outstanding-balance/{supplierId}',
        icon: LucideIcons.circleDollarSign,
        filters: [
          ReportFilter.text(
            keyName: 'supplierId',
            label: 'Supplier ID',
            required: true,
          ),
        ],
        amountFields: ['balance', 'outstandingBalance', 'amount'],
      ),
      ReportDefinition(
        title: 'Order Payments',
        description: 'Payments by order',
        endpoint: '/Orders/get-order-payments/{orderId}',
        icon: LucideIcons.creditCard,
        filters: [
          ReportFilter.text(
            keyName: 'orderId',
            label: 'Order ID',
            required: true,
          ),
        ],
        amountFields: ['amount', 'paidAmount', 'balance'],
        dateFields: ['paymentDate', 'date', 'createdAt'],
        groupFields: ['paymentMethod', 'status'],
      ),
    ],
  );

  static const calendar = ReportModule(
    title: 'Calendar',
    subtitle: 'Social, expense, and income event reporting',
    icon: LucideIcons.calendarDays,
    reports: [
      ReportDefinition(
        title: 'Social Events',
        description: 'All social events',
        endpoint: '/calendar/SocialEvents/get-all-social-events',
        icon: LucideIcons.calendarDays,
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'eventType', 'department'],
      ),
      ReportDefinition(
        title: 'Live Social Events',
        description: 'Upcoming social events',
        endpoint: '/calendar/SocialEvents/get-live-events',
        icon: LucideIcons.activity,
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'eventType', 'department'],
      ),
      ReportDefinition(
        title: 'Social Events By Date',
        description: 'Social date range',
        endpoint: '/calendar/SocialEvents/get-events-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [ReportFilter.dateRange(required: true)],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'eventType', 'department'],
      ),
      ReportDefinition(
        title: 'Expense Calendar',
        description: 'All expense events',
        endpoint: '/calendar/ExpenseEvents/get-all-expense-events',
        icon: LucideIcons.receipt,
        amountFields: ['amount', 'estimatedAmount', 'cost'],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Upcoming Expense Events',
        description: 'Live expense events',
        endpoint: '/calendar/ExpenseEvents/get-live-events',
        icon: LucideIcons.calendarClock,
        amountFields: ['amount', 'estimatedAmount', 'cost'],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Expense Events By Date',
        description: 'Expense date range',
        endpoint: '/calendar/ExpenseEvents/get-events-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: ['amount', 'estimatedAmount', 'cost'],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Deleted Expense Events',
        description: 'Expense event audit',
        endpoint: '/calendar/ExpenseEvents/get-deleted-expense-events',
        icon: LucideIcons.fileX,
        amountFields: ['amount', 'estimatedAmount', 'cost'],
        dateFields: ['deletedAt', 'eventDate', 'date'],
        groupFields: ['deletedBy', 'status', 'category'],
      ),
      ReportDefinition(
        title: 'Expected Income Calendar',
        description: 'All income events',
        endpoint: '/calendar/IncomeEvents/get-all-income-events',
        icon: LucideIcons.trendingUp,
        amountFields: ['amount', 'expectedAmount', 'income'],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Upcoming Income',
        description: 'Live income events',
        endpoint: '/calendar/IncomeEvents/get-live-events',
        icon: LucideIcons.calendarClock,
        amountFields: ['amount', 'expectedAmount', 'income'],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Income Events By Date',
        description: 'Income date range',
        endpoint: '/calendar/IncomeEvents/get-events-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: ['amount', 'expectedAmount', 'income'],
        dateFields: ['eventDate', 'date', 'startDate'],
        groupFields: ['status', 'category', 'department'],
      ),
    ],
  );

  static const butchery = ReportModule(
    title: 'Butchery',
    subtitle: 'Sales, stock, purchases, bulk sales, and cash movement reports',
    icon: LucideIcons.shoppingCart,
    reports: [
      ReportDefinition(
        title: 'Sales Table',
        description: 'All sales',
        endpoint: '/butchery/Sales/load-sales',
        icon: LucideIcons.shoppingBag,
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['saleDate', 'date', 'createdAt'],
        groupFields: ['category', 'currency', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Sales By Date Range',
        description: 'Sales date range',
        endpoint: '/butchery/Sales/load-sales-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['saleDate', 'date', 'createdAt'],
        groupFields: ['category', 'currency', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Sales By Category',
        description: 'Category filter',
        endpoint: '/butchery/Sales/load-sales-by-category/{category}',
        icon: LucideIcons.pieChart,
        filters: [
          ReportFilter.text(
            keyName: 'category',
            label: 'Category',
            required: true,
          ),
        ],
        amountFields: ['amount', 'totalAmount', 'price'],
        groupFields: ['category', 'currency'],
      ),
      ReportDefinition(
        title: 'Sales By Currency',
        description: 'Currency filter',
        endpoint: '/butchery/Sales/load-sales-by-currency/{currency}',
        icon: LucideIcons.coins,
        filters: [
          ReportFilter.text(
            keyName: 'currency',
            label: 'Currency',
            required: true,
          ),
        ],
        amountFields: ['amount', 'totalAmount', 'price'],
        groupFields: ['currency', 'category'],
      ),
      ReportDefinition(
        title: 'Reversed Sales Audit',
        description: 'Reversed sales',
        endpoint: '/butchery/Sales/load-reversed-sales',
        icon: LucideIcons.undo2,
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['reversedAt', 'saleDate', 'date'],
        groupFields: ['reversedBy', 'category', 'currency'],
      ),
      ReportDefinition(
        title: 'Total Bulk Sales KPI',
        description: 'Total bulk sales amount',
        endpoint: '/butchery/BulkSales/get-total-sales-amount',
        icon: LucideIcons.circleDollarSign,
      ),
      ReportDefinition(
        title: 'Bulk Sales Table',
        description: 'All bulk sales',
        endpoint: '/butchery/BulkSales/get-all-bulk-sales',
        icon: LucideIcons.package,
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['saleDate', 'date', 'createdAt'],
        groupFields: ['customerName', 'productName', 'currency'],
      ),
      ReportDefinition(
        title: 'Deleted Bulk Sales Audit',
        description: 'Deleted bulk sales',
        endpoint: '/butchery/BulkSales/get-deleted-sales',
        icon: LucideIcons.fileX,
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['deletedAt', 'saleDate', 'date'],
        groupFields: ['deletedBy', 'customerName', 'productName'],
      ),
      ReportDefinition(
        title: 'Stock On Hand',
        description: 'Current stock',
        endpoint: '/butchery/CurrentStocksManagement/load-all-current-stocks',
        icon: LucideIcons.boxes,
        amountFields: ['value', 'valuation', 'quantity', 'price'],
        groupFields: ['productName', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Stock Additions',
        description: 'Stock additions',
        endpoint: '/butchery/CurrentStocksManagement/load-stock-additions',
        icon: LucideIcons.plusCircle,
        amountFields: ['quantity', 'value', 'amount'],
        dateFields: ['date', 'createdAt'],
        groupFields: ['productName', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Stock Deductions',
        description: 'Stock deductions',
        endpoint: '/butchery/CurrentStocksManagement/load-stock-deductions',
        icon: LucideIcons.minusCircle,
        amountFields: ['quantity', 'value', 'amount'],
        dateFields: ['date', 'createdAt'],
        groupFields: ['productName', 'category', 'department'],
      ),
      ReportDefinition(
        title: 'Product Valuation',
        description: 'Valuation by product',
        endpoint:
            '/butchery/CurrentStocksManagement/get-product-valuation/{productId}',
        icon: LucideIcons.calculator,
        filters: [
          ReportFilter.text(
            keyName: 'productId',
            label: 'Product ID',
            required: true,
          ),
        ],
        amountFields: ['value', 'valuation', 'totalValue', 'amount'],
      ),
      ReportDefinition(
        title: 'Purchases Table',
        description: 'All purchases',
        endpoint: '/butchery/Purchases/load-purchases',
        icon: LucideIcons.shoppingCart,
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['purchaseDate', 'date', 'createdAt'],
        groupFields: ['department', 'productName', 'supplierName'],
      ),
      ReportDefinition(
        title: 'Purchases By Date Range',
        description: 'Purchases date range',
        endpoint: '/butchery/Purchases/load-purchases-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['purchaseDate', 'date', 'createdAt'],
        groupFields: ['department', 'productName', 'supplierName'],
      ),
      ReportDefinition(
        title: 'Purchases By Department',
        description: 'Department filter',
        endpoint:
            '/butchery/Purchases/load-purchases-by-department/{department}',
        icon: LucideIcons.building2,
        filters: [
          ReportFilter.text(
            keyName: 'department',
            label: 'Department',
            required: true,
          ),
        ],
        amountFields: ['amount', 'totalAmount', 'price'],
        groupFields: ['department', 'productName', 'supplierName'],
      ),
      ReportDefinition(
        title: 'Purchases By Product',
        description: 'Product filter',
        endpoint: '/butchery/Purchases/load-purchases-by-product/{productId}',
        icon: LucideIcons.box,
        filters: [
          ReportFilter.text(
            keyName: 'productId',
            label: 'Product ID',
            required: true,
          ),
        ],
        amountFields: ['amount', 'totalAmount', 'price'],
        groupFields: ['productName', 'department', 'supplierName'],
      ),
      ReportDefinition(
        title: 'Purchases Product Date Range',
        description: 'Product and dates',
        endpoint:
            '/butchery/Purchases/load-purchases-by-product-and-date-range',
        icon: LucideIcons.filter,
        filters: [
          ReportFilter.text(
            keyName: 'productId',
            label: 'Product ID',
            required: true,
          ),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: ['amount', 'totalAmount', 'price'],
        groupFields: ['productName', 'department', 'supplierName'],
      ),
      ReportDefinition(
        title: 'Reversed Purchases Audit',
        description: 'Reversed purchases',
        endpoint: '/butchery/Purchases/load-reversed-purchases',
        icon: LucideIcons.undo2,
        amountFields: ['amount', 'totalAmount', 'price'],
        dateFields: ['reversedAt', 'purchaseDate', 'date'],
        groupFields: ['reversedBy', 'department', 'productName'],
      ),
      ReportDefinition(
        title: 'Cashbook Movements',
        description: 'Inflow and outflow',
        endpoint: '/butchery/CashBook/get-cashbook',
        icon: LucideIcons.bookOpen,
        amountFields: ['amount', 'debit', 'credit', 'balance'],
        dateFields: ['date', 'transactionDate', 'createdAt'],
        groupFields: ['type', 'transactionType', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Butchery Income Statement',
        description: 'Income statement formula summary',
        endpoint: '/butchery/IncomeStatement/statement',
        icon: LucideIcons.fileBarChart,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: [
          'totalSales',
          'totalBulkSales',
          'totalOtherIncomes',
          'totalIncome',
          'totalPurchases',
          'netIncome',
        ],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'Butchery Cashbook Formula',
        description: 'Cashbook formula statement',
        endpoint: '/butchery/cashbook/statement',
        icon: LucideIcons.bookOpen,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: [
          'totalSales',
          'totalBulkSales',
          'totalInflows',
          'totalPurchases',
          'totalExpenses',
          'totalTransfersOut',
          'totalOutflows',
          'netCashPosition',
        ],
        dateFields: ['startDate', 'endDate'],
      ),
    ],
  );

  static const realEstate = ReportModule(
    title: 'Real Estate',
    subtitle: 'Asset, tenant, and rental collection reporting',
    icon: LucideIcons.home,
    reports: [
      ReportDefinition(
        title: 'Asset Register',
        description: 'All real estate assets',
        endpoint: '/realestate/AssetManagement/load-assets',
        icon: LucideIcons.building2,
        amountFields: ['value', 'purchasePrice', 'assetValue'],
        dateFields: ['purchaseDate', 'createdAt'],
        groupFields: ['status', 'assetStatus', 'type'],
      ),
      ReportDefinition(
        title: 'Asset Status',
        description: 'Status breakdown',
        endpoint: '/realestate/AssetManagement/load-assets',
        icon: LucideIcons.pieChart,
        amountFields: ['value', 'purchasePrice', 'assetValue'],
        groupFields: ['status', 'assetStatus', 'type'],
      ),
      ReportDefinition(
        title: 'Asset Value Summary',
        description: 'Asset values',
        endpoint: '/realestate/AssetManagement/load-assets',
        icon: LucideIcons.circleDollarSign,
        amountFields: ['value', 'purchasePrice', 'assetValue'],
        groupFields: ['type', 'status', 'assetStatus'],
      ),
      ReportDefinition(
        title: 'Capital Expenditure',
        description: 'Capital expenditure table',
        endpoint: '/realestate/AssetManagement/load-capital-expenditures',
        icon: LucideIcons.hammer,
        amountFields: ['amount', 'cost', 'totalAmount'],
        dateFields: ['date', 'expenditureDate', 'createdAt'],
        groupFields: ['assetName', 'category', 'type'],
      ),
      ReportDefinition(
        title: 'Filtered Capital Expenditure',
        description: 'Filter capital expenditure records',
        endpoint: '/realestate/AssetManagement/filter-capital-expenditures',
        icon: LucideIcons.filter,
        filters: [
          ReportFilter.text(keyName: 'assetId', label: 'Asset ID'),
          ReportFilter.text(keyName: 'category', label: 'Category'),
          ReportFilter.text(keyName: 'minAmount', label: 'Min Amount'),
          ReportFilter.text(keyName: 'maxAmount', label: 'Max Amount'),
          ReportFilter.dateRange(required: true),
          ReportFilter.text(keyName: 'sortBy', label: 'Sort By'),
          ReportFilter.text(keyName: 'sortDirection', label: 'Sort Direction'),
          ReportFilter.text(keyName: 'page', label: 'Page'),
          ReportFilter.text(keyName: 'pageSize', label: 'Page Size'),
        ],
        amountFields: ['amount', 'totalCount'],
        dateFields: ['dateOfCapture', 'createdAt', 'updatedAt'],
        groupFields: ['category', 'assetName'],
      ),
      ReportDefinition(
        title: 'All Properties Income Statement',
        description: 'Real estate income summary',
        endpoint: '/realestate/IncomeStatement/all-properties',
        icon: LucideIcons.fileBarChart,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: [
          'totalRentalCollections',
          'totalOtherIncomes',
          'totalIncome',
          'totalExpenses',
          'netIncome',
        ],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'Property Income Statement',
        description: 'Income statement by property',
        endpoint: '/realestate/IncomeStatement/property/{assetId}',
        icon: LucideIcons.building2,
        filters: [
          ReportFilter.text(
            keyName: 'assetId',
            label: 'Asset ID',
            required: true,
          ),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: [
          'totalRentalCollections',
          'totalOtherIncomes',
          'totalIncome',
          'totalExpenses',
          'netIncome',
        ],
        groupFields: ['assetName'],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'All Properties Cashbook',
        description: 'Real estate cashbook formula',
        endpoint: '/realestate/cashbook/all',
        icon: LucideIcons.bookOpen,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: [
          'totalRentalCollections',
          'totalExpenses',
          'totalCapex',
          'totalTransfersOut',
          'netCashPosition',
        ],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'Property Cashbook',
        description: 'Cashbook formula by property',
        endpoint: '/realestate/cashbook/property/{assetId}',
        icon: LucideIcons.calculator,
        filters: [
          ReportFilter.text(
            keyName: 'assetId',
            label: 'Asset ID',
            required: true,
          ),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: [
          'totalRentalCollections',
          'totalExpenses',
          'totalCapex',
          'totalTransfersOut',
          'netCashPosition',
        ],
        groupFields: ['assetName'],
        dateFields: ['startDate', 'endDate'],
      ),
      ReportDefinition(
        title: 'Rental Income',
        description: 'All rental payments',
        endpoint: '/realestate/get-all-rental-payments',
        icon: LucideIcons.wallet,
        amountFields: ['amount', 'paidAmount', 'balance'],
        dateFields: ['paymentDate', 'date', 'createdAt'],
        groupFields: ['assetName', 'tenantName', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Rental Payments By Asset',
        description: 'Asset filter',
        endpoint: '/realestate/get-rental-payments-by-asset/{assetId}',
        icon: LucideIcons.building,
        filters: [
          ReportFilter.text(
            keyName: 'assetId',
            label: 'Asset ID',
            required: true,
          ),
        ],
        amountFields: ['amount', 'paidAmount', 'balance'],
        groupFields: ['assetName', 'tenantName', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Rental Payments By Date',
        description: 'Date range collections',
        endpoint: '/realestate/get-rental-payments-by-date-range',
        icon: LucideIcons.calendarRange,
        filters: [ReportFilter.dateRange(required: true)],
        amountFields: ['amount', 'paidAmount', 'balance'],
        dateFields: ['paymentDate', 'date', 'createdAt'],
        groupFields: ['assetName', 'tenantName', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Rental Asset Date Range',
        description: 'Asset and dates',
        endpoint:
            '/realestate/get-rental-payments-by-asset-and-date-range/{assetId}',
        icon: LucideIcons.filter,
        filters: [
          ReportFilter.text(
            keyName: 'assetId',
            label: 'Asset ID',
            required: true,
          ),
          ReportFilter.dateRange(required: true),
        ],
        amountFields: ['amount', 'paidAmount', 'balance'],
        groupFields: ['assetName', 'tenantName', 'paymentMethod'],
      ),
      ReportDefinition(
        title: 'Tenant Register',
        description: 'All tenants',
        endpoint: '/realestate/TenantsManagement/load-tenants',
        icon: LucideIcons.userCircle,
        amountFields: ['rentAmount', 'balance', 'deposit'],
        dateFields: ['startDate', 'createdAt'],
        groupFields: ['status', 'assetName', 'tenantType'],
      ),
      ReportDefinition(
        title: 'Tenant Movement History',
        description: 'History by tenant',
        endpoint:
            '/realestate/TenantsManagement/load-tenant-history/{tenantId}',
        icon: LucideIcons.history,
        filters: [
          ReportFilter.text(
            keyName: 'tenantId',
            label: 'Tenant ID',
            required: true,
          ),
        ],
        amountFields: ['rentAmount', 'balance', 'amount'],
        dateFields: ['date', 'startDate', 'endDate'],
        groupFields: ['status', 'assetName', 'action'],
      ),
      ReportDefinition(
        title: 'Rent Collection Schedule',
        description: 'Schedules with optional filters',
        endpoint: '/realestate/RentCollectionSchedule/get-all',
        icon: LucideIcons.calendarCheck,
        filters: [
          ReportFilter.text(keyName: 'assetId', label: 'Asset ID'),
          ReportFilter.text(keyName: 'tenantId', label: 'Tenant ID'),
          ReportFilter.text(keyName: 'status', label: 'Status'),
          ReportFilter.dateRange(
            label: 'Due Date Range',
            startQueryName: 'dueDateFrom',
            endQueryName: 'dueDateTo',
          ),
        ],
        amountFields: ['amountDue', 'amountPaid', 'totalOutstandingAmount'],
        dateFields: ['dueDate', 'periodStart', 'periodEnd', 'lastCheckedAt'],
        groupFields: ['status', 'assetName', 'tenantName'],
      ),
      ReportDefinition(
        title: 'Overdue Rent Schedule',
        description: 'Overdue rent schedule entries',
        endpoint: '/realestate/RentCollectionSchedule/overdue',
        icon: LucideIcons.alertCircle,
        amountFields: ['amountDue', 'amountPaid'],
        dateFields: ['dueDate', 'periodStart', 'periodEnd', 'lastCheckedAt'],
        groupFields: ['assetName', 'tenantName', 'status'],
      ),
      ReportDefinition(
        title: 'Schedule By Asset',
        description: 'Rent schedule for one asset',
        endpoint: '/realestate/RentCollectionSchedule/by-asset/{assetId}',
        icon: LucideIcons.building,
        filters: [
          ReportFilter.text(
            keyName: 'assetId',
            label: 'Asset ID',
            required: true,
          ),
          ReportFilter.text(keyName: 'status', label: 'Status'),
        ],
        amountFields: ['amountDue', 'amountPaid'],
        dateFields: ['dueDate', 'periodStart', 'periodEnd', 'lastCheckedAt'],
        groupFields: ['status', 'tenantName'],
      ),
      ReportDefinition(
        title: 'Schedule By Tenant',
        description: 'Rent schedule for one tenant',
        endpoint: '/realestate/RentCollectionSchedule/by-tenant/{tenantId}',
        icon: LucideIcons.userCircle,
        filters: [
          ReportFilter.text(
            keyName: 'tenantId',
            label: 'Tenant ID',
            required: true,
          ),
        ],
        amountFields: ['amountDue', 'amountPaid'],
        dateFields: ['dueDate', 'periodStart', 'periodEnd', 'lastCheckedAt'],
        groupFields: ['status', 'assetName'],
      ),
      ReportDefinition(
        title: 'Rent Schedule Summary',
        description: 'Rent schedule status totals',
        endpoint: '/realestate/RentCollectionSchedule/summary',
        icon: LucideIcons.pieChart,
        amountFields: ['totalOutstandingAmount', 'due', 'overdue'],
      ),
    ],
  );
}

class ReportsPage extends StatelessWidget {
  final ReportModule module;

  const ReportsPage({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => ReportsController(
        apiClient: ApiClient(authService: authService),
        module: module,
      )..loadSelectedReport(),
      child: _ReportsView(module: module),
    );
  }
}

class ReportsController extends ChangeNotifier {
  final ApiClient apiClient;
  final ReportModule module;

  ReportsController({required this.apiClient, required this.module});

  int selectedIndex = 0;
  bool loading = false;
  String search = '';
  String? error;
  Object? scalarValue;
  List<Map<String, dynamic>> rows = [];
  final Map<String, String> textFilters = {};
  DateTime? startDate;
  DateTime? endDate;

  ReportDefinition get selectedReport => module.reports[selectedIndex];

  List<Map<String, dynamic>> get visibleRows {
    final query = search.trim().toLowerCase();
    if (query.isEmpty) return rows;

    return rows.where((row) {
      return row.values.any((value) {
        return _displayValue(value).toLowerCase().contains(query);
      });
    }).toList();
  }

  int get totalRecords => rows.length;

  double get totalAmount {
    for (final field in selectedReport.amountFields) {
      final total = rows.fold<double>(
        0,
        (sum, row) => sum + _toDouble(row[field]),
      );
      if (total > 0) return total;
    }

    return rows.fold<double>(0, (sum, row) {
      return sum +
          row.entries.fold<double>(0, (inner, entry) {
            final key = entry.key.toLowerCase();
            if (!key.contains('amount') &&
                !key.contains('total') &&
                !key.contains('value') &&
                !key.contains('price') &&
                !key.contains('income') &&
                !key.contains('balance')) {
              return inner;
            }
            return inner + _toDouble(entry.value);
          });
    });
  }

  Map<String, int> get chartGroups {
    final fields = selectedReport.groupFields;
    if (fields.isEmpty || rows.isEmpty) return {};

    final groupField = fields.firstWhere(
      (field) => rows.any((row) => row[field] != null),
      orElse: () => fields.first,
    );

    final groups = <String, int>{};
    for (final row in rows) {
      final label = _displayValue(row[groupField]);
      if (label == '-' || label.trim().isEmpty) continue;
      groups[label] = (groups[label] ?? 0) + 1;
    }

    final entries = groups.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Map.fromEntries(entries.take(6));
  }

  void selectReport(int index) {
    selectedIndex = index;
    error = null;
    rows = [];
    scalarValue = null;
    search = '';
    textFilters.clear();
    startDate = null;
    endDate = null;
    notifyListeners();
    loadSelectedReport();
  }

  void updateSearch(String value) {
    search = value;
    notifyListeners();
  }

  void updateTextFilter(String key, String value) {
    textFilters[key] = value;
    notifyListeners();
  }

  void updateDateRange(DateTimeRange? range) {
    startDate = range?.start;
    endDate = range?.end;
    notifyListeners();
  }

  Future<void> loadSelectedReport() async {
    error = null;
    scalarValue = null;

    if (_hasMissingRequiredFilters()) {
      rows = [];
      error = 'Enter the required filters, then run the report.';
      notifyListeners();
      return;
    }

    final endpoint = _endpointForSelectedReport();
    if (endpoint == null) {
      rows = [];
      error = 'Enter the required filters, then run the report.';
      notifyListeners();
      return;
    }

    loading = true;
    notifyListeners();

    try {
      final response = await apiClient.dio.get(
        endpoint,
        queryParameters: _queryParametersForSelectedReport(),
      );

      final parsed = _parseResponse(response);
      rows = parsed.rows;
      scalarValue = parsed.scalarValue;
    } catch (e) {
      rows = [];
      scalarValue = null;
      error = _friendlyError(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  String? _endpointForSelectedReport() {
    var endpoint = selectedReport.endpoint;

    for (final filter in selectedReport.filters) {
      if (filter.type != ReportFilterType.text) continue;
      final token = '{${filter.keyName}}';
      if (!endpoint.contains(token)) continue;

      final value = textFilters[filter.keyName]?.trim() ?? '';
      if (value.isEmpty) return null;
      endpoint = endpoint.replaceAll(token, Uri.encodeComponent(value));
    }

    return endpoint;
  }

  bool _hasMissingRequiredFilters() {
    for (final filter in selectedReport.filters) {
      if (!filter.required) continue;

      if (filter.type == ReportFilterType.dateRange) {
        if (startDate == null || endDate == null) return true;
        continue;
      }

      final value = textFilters[filter.keyName]?.trim() ?? '';
      if (value.isEmpty) return true;
    }

    return false;
  }

  Map<String, dynamic> _queryParametersForSelectedReport() {
    final params = <String, dynamic>{};

    for (final filter in selectedReport.filters) {
      if (filter.type == ReportFilterType.dateRange) {
        if (startDate != null && endDate != null) {
          params[filter.startQueryName ?? 'startDate'] = startDate!
              .toIso8601String();
          params[filter.endQueryName ?? 'endDate'] = endDate!.toIso8601String();
        }
        continue;
      }

      if (selectedReport.endpoint.contains('{${filter.keyName}}')) continue;

      final value = textFilters[filter.keyName]?.trim();
      if (value != null && value.isNotEmpty) {
        params[filter.keyName] = value;
      }
    }

    return params;
  }

  _ParsedReportResponse _parseResponse(Response<dynamic> response) {
    final data = response.data;

    if (data is List) {
      return _ParsedReportResponse(rows: data.map(_normalizeRow).toList());
    }

    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final listEntry = map.entries
          .where((entry) => entry.value is List)
          .firstOrNull;

      if (listEntry != null) {
        return _ParsedReportResponse(
          rows: (listEntry.value as List).map(_normalizeRow).toList(),
        );
      }

      return _ParsedReportResponse(rows: [_flattenMap(map)]);
    }

    return _ParsedReportResponse(scalarValue: data);
  }

  Map<String, dynamic> _normalizeRow(Object? item) {
    if (item is Map) return _flattenMap(Map<String, dynamic>.from(item));
    return {'value': item};
  }

  Map<String, dynamic> _flattenMap(Map<String, dynamic> map) {
    final flattened = <String, dynamic>{};

    for (final entry in map.entries) {
      final value = entry.value;
      if (value is Map) {
        for (final nested in value.entries) {
          flattened['${entry.key}.${nested.key}'] = nested.value;
        }
      } else {
        flattened[entry.key] = value;
      }
    }

    return flattened;
  }

  String _friendlyError(Object error) {
    if (error is DioException) {
      return error.response?.data?.toString() ??
          error.message ??
          'Could not load report data.';
    }

    return error.toString();
  }
}

class _ParsedReportResponse {
  final List<Map<String, dynamic>> rows;
  final Object? scalarValue;

  const _ParsedReportResponse({this.rows = const [], this.scalarValue});
}

class _ReportsView extends StatelessWidget {
  final ReportModule module;

  const _ReportsView({required this.module});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ReportsController>();

    return AppShell(
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.loadSelectedReport,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ReportsHeader(module: module),
                const SizedBox(height: 20),
                _ReportPicker(controller: controller),
                const SizedBox(height: 18),
                _FilterBar(controller: controller),
                const SizedBox(height: 18),
                if (controller.error != null) ...[
                  _ReportBanner(message: controller.error!),
                  const SizedBox(height: 18),
                ],
                _ReportSummary(controller: controller),
                const SizedBox(height: 18),
                _ReportBody(controller: controller),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportsHeader extends StatelessWidget {
  final ReportModule module;

  const _ReportsHeader({required this.module});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.darkNavy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: AppColors.yellow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(module.icon, color: AppColors.textDark),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${module.title} Reports',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  module.subtitle,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportPicker extends StatelessWidget {
  final ReportsController controller;

  const _ReportPicker({required this.controller});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 780;

    if (compact) {
      return DropdownButtonFormField<int>(
        initialValue: controller.selectedIndex,
        decoration: _inputDecoration('Report'),
        items: [
          for (var i = 0; i < controller.module.reports.length; i++)
            DropdownMenuItem(
              value: i,
              child: Text(controller.module.reports[i].title),
            ),
        ],
        onChanged: (value) {
          if (value != null) controller.selectReport(value);
        },
      );
    }

    return SizedBox(
      height: 106,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final report = controller.module.reports[index];
          final selected = index == controller.selectedIndex;

          return InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => controller.selectReport(index),
            child: Container(
              width: 250,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected ? AppColors.darkNavy : AppColors.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? AppColors.darkNavy : AppColors.borderYellow,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    report.icon,
                    color: selected ? AppColors.yellow : AppColors.navy,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          report.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? Colors.white : AppColors.textDark,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          report.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected
                                ? Colors.white70
                                : AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemCount: controller.module.reports.length,
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final ReportsController controller;

  const _FilterBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final report = controller.selectedReport;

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
            width: 280,
            child: TextField(
              decoration: _inputDecoration(
                'Search report rows',
              ).copyWith(prefixIcon: const Icon(LucideIcons.search)),
              onChanged: controller.updateSearch,
            ),
          ),
          for (final filter in report.filters)
            if (filter.type == ReportFilterType.text)
              SizedBox(
                width: 220,
                child: TextField(
                  decoration: _inputDecoration(
                    filter.label,
                  ).copyWith(suffixText: filter.required ? 'required' : null),
                  onChanged: (value) {
                    controller.updateTextFilter(filter.keyName, value);
                  },
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: () async {
                  final now = DateTime.now();
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    initialDateRange:
                        controller.startDate == null ||
                            controller.endDate == null
                        ? DateTimeRange(
                            start: now.subtract(const Duration(days: 30)),
                            end: now,
                          )
                        : DateTimeRange(
                            start: controller.startDate!,
                            end: controller.endDate!,
                          ),
                  );
                  controller.updateDateRange(picked);
                },
                icon: const Icon(LucideIcons.calendarDays, size: 18),
                label: Text(_dateRangeText(controller)),
              ),
          ElevatedButton.icon(
            onPressed: controller.loading
                ? null
                : controller.loadSelectedReport,
            icon: controller.loading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.play, size: 18),
            label: const Text('Run'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkNavy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  String _dateRangeText(ReportsController controller) {
    if (controller.startDate == null || controller.endDate == null) {
      return 'Date range';
    }

    final format = DateFormat('dd/MM/yyyy');
    return '${format.format(controller.startDate!)} - ${format.format(controller.endDate!)}';
  }
}

class _ReportSummary extends StatelessWidget {
  final ReportsController controller;

  const _ReportSummary({required this.controller});

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: r'$');

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;

        return GridView.count(
          crossAxisCount: compact ? 1 : 3,
          childAspectRatio: compact ? 3.2 : 2.8,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          children: [
            _SummaryTile(
              title: 'Report',
              value: controller.selectedReport.title,
              icon: controller.selectedReport.icon,
            ),
            _SummaryTile(
              title: 'Records',
              value: NumberFormat.decimalPattern().format(
                controller.visibleRows.length,
              ),
              icon: LucideIcons.list,
            ),
            _SummaryTile(
              title: 'Amount / Value',
              value: controller.scalarValue == null
                  ? money.format(controller.totalAmount)
                  : _displayValue(controller.scalarValue),
              icon: LucideIcons.circleDollarSign,
            ),
          ],
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SummaryTile({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.softYellow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.navy, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  final ReportsController controller;

  const _ReportBody({required this.controller});

  @override
  Widget build(BuildContext context) {
    if (controller.loading && controller.rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (controller.scalarValue != null && controller.rows.isEmpty) {
      return _ScalarReport(value: controller.scalarValue);
    }

    final rows = controller.visibleRows;
    if (rows.isEmpty) {
      return const _EmptyReport();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final showChart =
            constraints.maxWidth >= 900 && controller.chartGroups.isNotEmpty;

        if (!showChart) {
          return _ReportTable(rows: rows);
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: _ReportTable(rows: rows)),
            const SizedBox(width: 16),
            Expanded(child: _ReportChart(groups: controller.chartGroups)),
          ],
        );
      },
    );
  }
}

class _ReportTable extends StatelessWidget {
  final List<Map<String, dynamic>> rows;

  const _ReportTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final columns = _columnsForRows(rows);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingTextStyle: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w900,
          ),
          columns: [
            for (final column in columns)
              DataColumn(label: Text(_labelForKey(column))),
          ],
          rows: [
            for (final row in rows.take(250))
              DataRow(
                cells: [
                  for (final column in columns)
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          _displayValue(row[column]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<String> _columnsForRows(List<Map<String, dynamic>> rows) {
    final keys = <String>{};
    for (final row in rows.take(10)) {
      keys.addAll(row.keys);
    }

    final ordered = keys.toList();
    ordered.sort((a, b) {
      if (a == 'id') return -1;
      if (b == 'id') return 1;
      return a.compareTo(b);
    });

    return ordered.take(10).toList();
  }
}

class _ReportChart extends StatelessWidget {
  final Map<String, int> groups;

  const _ReportChart({required this.groups});

  @override
  Widget build(BuildContext context) {
    final max = groups.values.fold<int>(0, (value, next) {
      return next > value ? next : value;
    });

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Breakdown',
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          for (final entry in groups.entries) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(entry.value.toString()),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: max == 0 ? 0 : entry.value / max,
                minHeight: 8,
                backgroundColor: AppColors.softYellow,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _ScalarReport extends StatelessWidget {
  final Object? value;

  const _ScalarReport({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Text(
        _displayValue(value),
        style: const TextStyle(
          color: AppColors.textDark,
          fontSize: 32,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: const Column(
        children: [
          Icon(LucideIcons.fileSearch, color: AppColors.textMuted, size: 38),
          SizedBox(height: 12),
          Text(
            'No report data to show.',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportBanner extends StatelessWidget {
  final String message;

  const _ReportBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softYellow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.info, color: AppColors.navy),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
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

InputDecoration _inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
  );
}

String _displayValue(Object? value) {
  if (value == null) return '-';
  if (value is DateTime) return DateFormat('dd/MM/yyyy').format(value);

  final text = value.toString();
  final parsedDate = DateTime.tryParse(text);
  if (parsedDate != null && text.contains('-')) {
    return DateFormat('dd/MM/yyyy').format(parsedDate);
  }

  return text.trim().isEmpty ? '-' : text;
}

double _toDouble(Object? value) {
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _labelForKey(String key) {
  final spaced = key
      .replaceAll('.', ' ')
      .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (match) {
        return '${match.group(1)} ${match.group(2)}';
      })
      .replaceAll('_', ' ');

  return spaced
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part.substring(0, 1).toUpperCase() + part.substring(1))
      .join(' ');
}
