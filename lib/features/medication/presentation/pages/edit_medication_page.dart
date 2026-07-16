import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/constants/app_colors.dart';
import '../cubit/medication_cubit.dart';

class EditMedicationPage extends StatefulWidget {
  const EditMedicationPage({super.key, required this.medication});

  final Medication medication;

  @override
  State<EditMedicationPage> createState() => _EditMedicationPageState();
}

class _EditMedicationPageState extends State<EditMedicationPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _strengthController;
  late final TextEditingController _totalStockController;
  late final TextEditingController _notesController;
  late MedicationForm _selectedForm;
  late bool _isActive;
  late List<DoseTime> _doseTimes;
  late ScheduleType _scheduleType;
  late Set<int> _selectedDaysOfWeek;
  late int _intervalDays;
  late int _monthlyDay;

  static const Map<int, String> _weekDays = {
    1: 'الإثنين', 2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس',
    5: 'الجمعة', 6: 'السبت', 7: 'الأحد',
  };

  @override
  void initState() {
    super.initState();
    final med = widget.medication;
    _nameController = TextEditingController(text: med.name);
    _strengthController = TextEditingController(text: med.doseAmount.toString());
    _totalStockController = TextEditingController(text: med.totalStock.toString());
    _notesController = TextEditingController(text: med.notes ?? '');
    _selectedForm = med.form;
    _isActive = med.isActive;
    _doseTimes = List.from(med.doseTimes);
    _scheduleType = med.scheduleType;
    _selectedDaysOfWeek = Set.from(med.daysOfWeek ?? {1, 2, 3, 4, 5, 6, 7});
    _intervalDays = med.intervalDays ?? 2;
    _monthlyDay = med.monthlyDay ?? DateTime.now().day;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _strengthController.dispose();
    _totalStockController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatTimeLabel(DoseTime dt) {
    final h = dt.hour;
    final displayHour = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final period = h < 12 ? 'ص' : 'م';
    return '$displayHour:${dt.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _addDoseTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) return;
    final h = picked.hour;
    final period = h < 12 ? 'ص' : 'م';
    final displayHour = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final label = '$displayHour:${picked.minute.toString().padLeft(2, '0')} $period';
    setState(() {
      _doseTimes.add(DoseTime(hour: h, minute: picked.minute, label: label));
    });
  }

  void _saveChanges() async {
    if (_nameController.text.trim().isEmpty || _doseTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال اسم الدواء وموعد جرعة واحد على الأقل')),
      );
      return;
    }
    if (_scheduleType == ScheduleType.weekly && _selectedDaysOfWeek.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار يوم واحد على الأقل في الأسبوع')),
      );
      return;
    }

    final newTotal = int.tryParse(_totalStockController.text.trim()) ?? widget.medication.totalStock;
    final updated = widget.medication.copyWith(
      name: _nameController.text.trim(),
      form: _selectedForm,
      doseAmount: double.tryParse(_strengthController.text.trim()) ?? widget.medication.doseAmount,
      totalStock: newTotal,
      remainingStock: newTotal.clamp(0, newTotal),
      doseTimes: _doseTimes,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      isActive: _isActive,
      scheduleType: _scheduleType,
      daysOfWeek: _scheduleType == ScheduleType.weekly ? _selectedDaysOfWeek.toList() : null,
      intervalDays: _scheduleType == ScheduleType.interval ? _intervalDays : null,
      monthlyDay: _scheduleType == ScheduleType.monthly ? _monthlyDay : null,
    );
    await context.read<MedicationCubit>().updateMedication(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تعديل الدواء بنجاح')),
      );
      Navigator.pop(context);
    }
  }

  Widget _scheduleTypeOption(ScheduleType type, String title) {
    final isSelected = _scheduleType == type;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () { setState(() { _scheduleType = type; }); },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 4.w),
          child: Row(
            children: [
              Container(
                width: 22.w, height: 22.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.textLight,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? Center(child: Container(
                        width: 12.w, height: 12.w,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
                      ))
                    : null,
              ),
              SizedBox(width: 12.w),
              Text(title, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل دواء'),
        backgroundColor: AppColors.primary,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'اسم الدواء'),
            ),
            SizedBox(height: 12.h),
            DropdownButtonFormField<MedicationForm>(
              initialValue: _selectedForm,
              decoration: const InputDecoration(labelText: 'الشكل الدوائي'),
              items: const [
                DropdownMenuItem(value: MedicationForm.tablet, child: Text('قرص')),
                DropdownMenuItem(value: MedicationForm.syrup, child: Text('شراب')),
                DropdownMenuItem(value: MedicationForm.injection, child: Text('حقنة')),
                DropdownMenuItem(value: MedicationForm.cream, child: Text('دهان')),
                DropdownMenuItem(value: MedicationForm.drops, child: Text('قطرة')),
                DropdownMenuItem(value: MedicationForm.inhaler, child: Text('بخاخ')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedForm = val);
              },
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _strengthController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الجرعة'),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _totalStockController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المخزون الكلي'),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
            ),
            SizedBox(height: 16.h),
            SwitchListTile(
              title: const Text('الدواء نشط'),
              subtitle: Text(_isActive ? 'التذكيرات مفعّلة' : 'التذكيرات موقوفة'),
              value: _isActive,
              onChanged: (val) => setState(() => _isActive = val),
              activeThumbColor: AppColors.primary,
            ),
            SizedBox(height: 16.h),
            Text('نوع الجدولة', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 1),
              ),
              child: Column(
                children: [
                  _scheduleTypeOption(ScheduleType.daily, 'يومي'),
                  _scheduleTypeOption(ScheduleType.weekly, 'أسبوعي'),
                  if (_scheduleType == ScheduleType.weekly) ...[
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 6.w, runSpacing: 6.h,
                      children: _weekDays.entries.map((entry) {
                        final isSelected = _selectedDaysOfWeek.contains(entry.key);
                        return FilterChip(
                          label: Text(entry.value, style: TextStyle(fontSize: 12.sp)),
                          selected: isSelected,
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _selectedDaysOfWeek.add(entry.key);
                              } else {
                                _selectedDaysOfWeek.remove(entry.key);
                              }
                            });
                          },
                          selectedColor: AppColors.primaryLight,
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected ? AppColors.primary : AppColors.textPrimary,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  _scheduleTypeOption(ScheduleType.interval, 'كل N يوم'),
                  if (_scheduleType == ScheduleType.interval) ...[
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Text('كل ', style: TextStyle(fontSize: 14.sp)),
                        SizedBox(
                          width: 80.w,
                          child: TextField(
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                              border: const OutlineInputBorder(),
                            ),
                            controller: TextEditingController(text: '$_intervalDays'),
                            onChanged: (val) {
                              final n = int.tryParse(val);
                              if (n != null && n > 0) _intervalDays = n;
                            },
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text('يوم', style: TextStyle(fontSize: 14.sp)),
                      ],
                    ),
                  ],
                  _scheduleTypeOption(ScheduleType.monthly, 'شهري'),
                  if (_scheduleType == ScheduleType.monthly) ...[
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Text('يوم: ', style: TextStyle(fontSize: 14.sp)),
                        SizedBox(width: 8.w),
                        SizedBox(
                          width: 100.w,
                          child: DropdownButtonFormField<int>(
                            initialValue: _monthlyDay,
                            items: List.generate(31, (i) => i + 1)
                                .map((d) => DropdownMenuItem(value: d, child: Text('$d'))).toList(),
                            onChanged: (val) { if (val != null) setState(() { _monthlyDay = val; }); },
                            decoration: InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 16.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('مواعيد الجرعات', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: _addDoseTime,
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة'),
                ),
              ],
            ),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: _doseTimes.asMap().entries.map((entry) {
                final index = entry.key;
                final dt = entry.value;
                return Chip(
                  label: Text(_formatTimeLabel(dt)),
                  deleteIcon: Icon(Icons.close, size: 18.sp),
                  onDeleted: _doseTimes.length > 1
                      ? () => setState(() => _doseTimes.removeAt(index))
                      : null,
                );
              }).toList(),
            ),
            SizedBox(height: 24.h),
            ElevatedButton(
              onPressed: _saveChanges,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('حفظ التغييرات'),
            ),
          ],
        ),
      ),
    );
  }
}
