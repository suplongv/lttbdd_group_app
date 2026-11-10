import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/formatters.dart';
import '../providers/expense_provider.dart';
import '../models/models.dart';

class CategoryDetailScreen extends StatelessWidget {
  final ExpenseCategory category;
  const CategoryDetailScreen({super.key, required this.category});

  void _showEditPresetDialog(BuildContext context, ExpenseProvider provider, PresetItem item) {
    final nameCtrl = TextEditingController(text: item.name);
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(0));
    final unitCtrl = TextEditingController(text: item.unit);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Chỉnh sửa mục chi tiêu mẫu',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên mục',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Giá mặc định (₫)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: unitCtrl,
                decoration: const InputDecoration(
                  labelText: 'Đơn vị tính',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              provider.deletePresetItem(item.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Đã xóa mục "${item.name}"')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Xóa'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF223B20),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final name = nameCtrl.text.trim();
              final price = double.tryParse(
                priceCtrl.text.trim().replaceAll(',', '').replaceAll('.', ''),
              );
              final unit = unitCtrl.text.trim();
              if (name.isNotEmpty && price != null && price > 0) {
                provider.updatePresetItem(
                  item.id,
                  name: name,
                  price: price,
                  unit: unit.isEmpty ? item.unit : unit,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã cập nhật mục "$name"'),
                    backgroundColor: const Color(0xFF223B20),
                  ),
                );
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final presets = provider.presets.where((p) => p.categoryId == category.id).toList();

    return Scaffold(
      appBar: AppBar(title: Text(category.name)),
      body: presets.isEmpty
          ? Center(
              child: Text(
                'Chưa có mục chi tiêu mẫu nào trong danh mục này.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: presets.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final item = presets[i];
                return InkWell(
                  onTap: () => _showEditPresetDialog(context, provider, item),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                '${formatVND(item.price)} / ${item.unit}',
                                style: const TextStyle(
                                  color: Color(0xFF223B20),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit_outlined, size: 18, color: Colors.grey.shade600),
                          tooltip: 'Chỉnh sửa giá',
                          onPressed: () => _showEditPresetDialog(context, provider, item),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            provider.quickRecordPreset(item);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Đã ghi: ${item.name}')),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF223B20),
                            foregroundColor: const Color(0xFFD6E6B8),
                          ),
                          child: const Text('Ghi ngay'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}