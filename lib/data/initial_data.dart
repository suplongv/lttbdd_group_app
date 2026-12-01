import 'package:flutter/material.dart';
import '../models/models.dart';

/// 12 danh mục Chi tiêu theo thiết kế Save For You
final List<ExpenseCategory> initialExpenseCategories = [
  ExpenseCategory(
    id: 'food',
    name: 'Ăn uống',
    iconName: 'restaurant',
    color: const Color(0xFFD94B5A),
    bgColor: const Color(0xFFFAD2D8),
    type: TransactionType.expense,
    description: 'Cơm trưa, ăn sáng, cafe, thực phẩm',
  ),
  ExpenseCategory(
    id: 'daily',
    name: 'Chi tiêu hàng ngày',
    iconName: 'daily',
    color: const Color(0xFF7E57C2),
    bgColor: const Color(0xFFE6D9F5),
    type: TransactionType.expense,
    description: 'Đồ dùng thiết yếu, siêu thị, tạp hóa',
  ),
  ExpenseCategory(
    id: 'clothes',
    name: 'Quần áo',
    iconName: 'clothes',
    color: const Color(0xFF3B82F6),
    bgColor: const Color(0xFFD3E5FA),
    type: TransactionType.expense,
    description: 'Trang phục, giày dép, phụ kiện',
  ),
  ExpenseCategory(
    id: 'cosmetics',
    name: 'Mỹ phẩm',
    iconName: 'cosmetics',
    color: const Color(0xFFD99B26),
    bgColor: const Color(0xFFFBE8C8),
    type: TransactionType.expense,
    description: 'Chăm sóc da, làm đẹp, nước hoa',
  ),
  ExpenseCategory(
    id: 'social',
    name: 'Phí giao lưu',
    iconName: 'social',
    color: const Color(0xFFC23E9B),
    bgColor: const Color(0xFFF5D5EC),
    type: TransactionType.expense,
    description: 'Tiệc tùng, gặp gỡ bạn bè, hiếu hỷ',
  ),
  ExpenseCategory(
    id: 'health',
    name: 'Y tế',
    iconName: 'health',
    color: const Color(0xFF2E9E60),
    bgColor: const Color(0xFFD2EFE0),
    type: TransactionType.expense,
    description: 'Thuốc men, khám sức khỏe, bảo hiểm',
  ),
  ExpenseCategory(
    id: 'education',
    name: 'Giáo dục',
    iconName: 'education',
    color: const Color(0xFFE66335),
    bgColor: const Color(0xFFFCE0D2),
    type: TransactionType.expense,
    description: 'Sách vở, khóa học, học phí',
  ),
  ExpenseCategory(
    id: 'utilities',
    name: 'Tiền điện, nước',
    iconName: 'utilities',
    color: const Color(0xFF4C6EF5),
    bgColor: const Color(0xFFDBE3F8),
    type: TransactionType.expense,
    description: 'Hóa đơn điện, nước, internet, 4G',
  ),
  ExpenseCategory(
    id: 'transport',
    name: 'Đi lại',
    iconName: 'transport',
    color: const Color(0xFF149EB3),
    bgColor: const Color(0xFFD0F0F5),
    type: TransactionType.expense,
    description: 'Xăng xe, gửi xe, Grab, vé tàu xe',
  ),
  ExpenseCategory(
    id: 'telecom',
    name: 'Phí liên lạc',
    iconName: 'telecom',
    color: const Color(0xFFD63384),
    bgColor: const Color(0xFFFAD6EA),
    type: TransactionType.expense,
    description: 'Cước điện thoại, nạp thẻ, gói data',
  ),
  ExpenseCategory(
    id: 'housing',
    name: 'Tiền nhà',
    iconName: 'housing',
    color: const Color(0xFF43A047),
    bgColor: const Color(0xFFD9F2D4),
    type: TransactionType.expense,
    description: 'Tiền thuê phòng, phí quản lý chung cư',
  ),
  ExpenseCategory(
    id: 'other',
    name: 'Khác',
    iconName: 'other',
    color: const Color(0xFF5C635E),
    bgColor: const Color(0xFFE3E5E3),
    type: TransactionType.expense,
    description: 'Các khoản chi tiêu phát sinh khác',
  ),
];

/// 7 danh mục Thu nhập theo thiết kế Save For You
final List<ExpenseCategory> initialIncomeCategories = [
  ExpenseCategory(
    id: 'salary',
    name: 'Tiền lương',
    iconName: 'salary',
    color: const Color(0xFFD9A418),
    bgColor: const Color(0xFFFBF0C9),
    type: TransactionType.income,
    description: 'Lương chính thức hàng tháng',
  ),
  ExpenseCategory(
    id: 'allowance',
    name: 'Tiền phụ cấp',
    iconName: 'allowance',
    color: const Color(0xFFD96858),
    bgColor: const Color(0xFFFADAD4),
    type: TransactionType.income,
    description: 'Phụ cấp ăn trưa, xăng xe, gia đình hỗ trợ',
  ),
  ExpenseCategory(
    id: 'bonus',
    name: 'Tiền thưởng',
    iconName: 'bonus',
    color: const Color(0xFF5B52D6),
    bgColor: const Color(0xFFDFDCF9),
    type: TransactionType.income,
    description: 'Thưởng dự án, thưởng lễ Tết',
  ),
  ExpenseCategory(
    id: 'side_income',
    name: 'Thu nhập phụ',
    iconName: 'side_income',
    color: const Color(0xFFD83A8A),
    bgColor: const Color(0xFFF9D4E6),
    type: TransactionType.income,
    description: 'Freelance, bán hàng online, làm thêm',
  ),
  ExpenseCategory(
    id: 'temp_income',
    name: 'Thu nhập tạm thời',
    iconName: 'temp_income',
    color: const Color(0xFF54728C),
    bgColor: const Color(0xFFDCE4EC),
    type: TransactionType.income,
    description: 'Khoản thu ngắn hạn, hoàn tiền',
  ),
  ExpenseCategory(
    id: 'investment',
    name: 'Đầu tư & Lãi',
    iconName: 'investment',
    color: const Color(0xFF239B62),
    bgColor: const Color(0xFFD1EFE1),
    type: TransactionType.income,
    description: 'Lãi tiết kiệm, cổ tức, đầu tư',
  ),
  ExpenseCategory(
    id: 'income_other',
    name: 'Khác',
    iconName: 'other',
    color: const Color(0xFF5C635E),
    bgColor: const Color(0xFFE3E5E3),
    type: TransactionType.income,
    description: 'Các khoản thu nhập khác',
  ),
];

final List<ExpenseCategory> initialCategories = [
  ...initialExpenseCategories,
  ...initialIncomeCategories,
];

final List<PresetItem> initialPresetItems = [
  PresetItem(id: 'p1', categoryId: 'food', name: 'Ăn sáng (Phở / Bánh mì)', price: 35000, marketPrice: 35000, unit: 'phần'),
  PresetItem(id: 'p2', categoryId: 'food', name: 'Cà phê sáng', price: 25000, marketPrice: 25000, unit: 'ly'),
  PresetItem(id: 'p3', categoryId: 'food', name: 'Cơm trưa văn phòng', price: 45000, marketPrice: 45000, unit: 'phần'),
  PresetItem(id: 'p4', categoryId: 'transport', name: 'Đổ xăng xe máy', price: 70000, marketPrice: 70000, unit: 'lần'),
  PresetItem(id: 'p5', categoryId: 'housing', name: 'Tiền thuê nhà', price: 3500000, marketPrice: 3500000, unit: 'tháng'),
  PresetItem(id: 'p6', categoryId: 'daily', name: 'Mua đồ siêu thị', price: 160000, marketPrice: 160000, unit: 'lần'),
];

/// Bộ dữ liệu DEMO ĐẦY ĐỦ dành riêng cho tài khoản Demo / Trải nghiệm nhanh
List<TransactionItem> buildDemoTransactions() {
  final now = DateTime.now();
  final list = [
    // 1. Thu nhập (Income)
    TransactionItem(
      id: 'demo_tx_1',
      categoryId: 'salary',
      categoryName: 'Tiền lương',
      amount: 15000000,
      type: TransactionType.income,
      date: DateTime(now.year, now.month, 1, 9, 0),
      note: 'Lương chuyển khoản tháng này',
    ),
    TransactionItem(
      id: 'demo_tx_2',
      categoryId: 'bonus',
      categoryName: 'Tiền thưởng',
      amount: 2500000,
      type: TransactionType.income,
      date: DateTime(now.year, now.month, 10, 14, 30),
      note: 'Thưởng hoàn thành xuất sắc dự án',
    ),
    TransactionItem(
      id: 'demo_tx_3',
      categoryId: 'side_income',
      categoryName: 'Thu nhập phụ',
      amount: 1200000,
      type: TransactionType.income,
      date: DateTime(now.year, now.month, 15, 18, 0),
      note: 'Freelance thiết kế ứng dụng',
    ),

    // 2. Chi tiêu (Expenses)
    TransactionItem(
      id: 'demo_tx_4',
      categoryId: 'housing',
      categoryName: 'Tiền nhà',
      amount: 3500000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, 2, 10, 0),
      note: 'Tiền thuê phòng chung cư tháng này',
    ),
    TransactionItem(
      id: 'demo_tx_5',
      categoryId: 'utilities',
      categoryName: 'Tiền điện, nước',
      amount: 680000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, 5, 15, 20),
      note: 'Tiền điện, nước & Wifi 4G',
    ),
    TransactionItem(
      id: 'demo_tx_6',
      categoryId: 'food',
      categoryName: 'Ăn uống',
      amount: 45000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day, 12, 15),
      note: 'Phở bò tái lăn & trà đá',
    ),
    TransactionItem(
      id: 'demo_tx_7',
      categoryId: 'food',
      categoryName: 'Ăn uống',
      amount: 35000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day, 8, 30),
      note: 'Cà phê muối sáng',
    ),
    TransactionItem(
      id: 'demo_tx_8',
      categoryId: 'transport',
      categoryName: 'Đi lại',
      amount: 80000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day > 1 ? now.day - 1 : 1, 17, 45),
      note: 'Đổ xăng xe máy',
    ),
    TransactionItem(
      id: 'demo_tx_9',
      categoryId: 'social',
      categoryName: 'Phí giao lưu',
      amount: 320000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day > 2 ? now.day - 2 : 1, 19, 30),
      note: 'Tiệc nướng BBQ cuối tuần cùng bạn bè',
    ),
    TransactionItem(
      id: 'demo_tx_10',
      categoryId: 'daily',
      categoryName: 'Chi tiêu hàng ngày',
      amount: 245000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day > 3 ? now.day - 3 : 1, 11, 0),
      note: 'Mua đồ dùng sinh hoạt siêu thị WinMart',
    ),
    TransactionItem(
      id: 'demo_tx_11',
      categoryId: 'clothes',
      categoryName: 'Quần áo',
      amount: 550000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day > 4 ? now.day - 4 : 1, 16, 20),
      note: 'Mua áo sơ mi công sở mới',
    ),
    TransactionItem(
      id: 'demo_tx_12',
      categoryId: 'education',
      categoryName: 'Giáo dục',
      amount: 499000,
      type: TransactionType.expense,
      date: DateTime(now.year, now.month, now.day > 5 ? now.day - 5 : 1, 20, 0),
      note: 'Mua khóa học Flutter & Dart trên Udemy',
    ),
  ];
  list.sort((a, b) => b.date.compareTo(a.date));
  return list;
}

List<SavingsGoal> buildDemoSavingsGoals() {
  return [
    SavingsGoal(
      id: 'demo_sav_1',
      name: 'Quỹ Khẩn Cấp (3-6 tháng)',
      targetAmount: 30000000,
      currentAmount: 12500000,
      icon: 'shield',
      note: 'Tiền mặt an toàn đề phòng rủi ro bất ngờ',
    ),
    SavingsGoal(
      id: 'demo_sav_2',
      name: 'Du lịch Đà Lạt cuối năm',
      targetAmount: 8000000,
      currentAmount: 5200000,
      icon: 'flight',
      note: 'Tích lũy vé máy bay & khách sạn',
    ),
    SavingsGoal(
      id: 'demo_sav_3',
      name: 'Đổi Laptop Macbook M3',
      targetAmount: 28000000,
      currentAmount: 9800000,
      icon: 'laptop',
      note: 'Quỹ nâng cấp thiết bị phục vụ công việc',
    ),
  ];
}

Map<String, double> buildDemoBudgets() {
  final now = DateTime.now();
  final m = now.month.toString().padLeft(2, '0');
  final prefix = '${now.year}-$m';

  return {
    '$prefix:total': 12000000,
    '$prefix:food': 3500000,
    '$prefix:housing': 3500000,
    '$prefix:transport': 1200000,
    '$prefix:social': 1500000,
    '$prefix:clothes': 1000000,
    '$prefix:utilities': 800000,
  };
}

// Giữ lại các hàm cũ tương thích
List<TransactionItem> buildInitialTransactions() => buildDemoTransactions();
final List<SavingsGoal> initialSavingsGoals = buildDemoSavingsGoals();
