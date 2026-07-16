import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/medication_model.dart';
import '../cubit/medication_cubit.dart';
import '../cubit/medication_state.dart';

class AddMedicationPage extends StatefulWidget {
  const AddMedicationPage({super.key});

  @override
  State<AddMedicationPage> createState() => _AddMedicationPageState();
}

class _AddMedicationPageState extends State<AddMedicationPage> {
  int _currentStep = 0;

  final TextEditingController _nameController = TextEditingController();
  String _selectedForm = 'قرص (Tablet)';
  final TextEditingController _strengthController = TextEditingController();
  String _selectedInstruction = 'بعد الأكل';
  int _timesPerDay = 3;
  int _durationDays = 7;
  int _totalStock = 21;
  String _selectedColor = '#14B8A6';

  File? _capturedImage;
  final ImagePicker _picker = ImagePicker();

  final List<Color> _colorOptions = [
    const Color(0xFF14B8A6),
    const Color(0xFF3B82F6),
    const Color(0xFFF59E0B),
    const Color(0xFFEF4444),
    const Color(0xFF8B5CF6),
    const Color(0xFF10B981),
    const Color(0xFFEC4899),
    const Color(0xFFF97316),
  ];

  List<TimeOfDay> _selectedTimes = [];
  ScheduleType _scheduleType = ScheduleType.daily;
  final Set<int> _selectedDaysOfWeek = {1, 2, 3, 4, 5, 6, 7};
  int _intervalDays = 2;
  int _monthlyDay = DateTime.now().day;

  static const Map<int, String> _weekDays = {
    1: 'الإثنين', 2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس',
    5: 'الجمعة', 6: 'السبت', 7: 'الأحد',
  };
  final List<int> _dayNumbers = List.generate(31, (i) => i + 1);

  bool _nameError = false;
  bool _timesError = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      if (_nameError && _nameController.text.trim().isNotEmpty) {
        setState(() { _nameError = false; });
      }
    });
    _distributeTimes();
  }

  void _distributeTimes() {
    final times = <TimeOfDay>[];
    if (_timesPerDay == 1) {
      times.add(const TimeOfDay(hour: 8, minute: 0));
    } else {
      final step = 24 ~/ _timesPerDay;
      for (int i = 0; i < _timesPerDay; i++) {
        final hour = (step * i) % 24;
        times.add(TimeOfDay(hour: hour, minute: 0));
      }
    }
    _selectedTimes = times;
  }

  MedicationForm _getMedicationForm() {
    switch (_selectedForm) {
      case 'قرص (Tablet)':
        return MedicationForm.tablet;
      case 'كبسولة (Capsule)':
        return MedicationForm.tablet;
      case 'شراب (Liquid)':
        return MedicationForm.syrup;
      case 'حقنة (Injection)':
        return MedicationForm.injection;
      case 'دهان (Cream)':
        return MedicationForm.cream;
      default:
        return MedicationForm.tablet;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _strengthController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'صباحاً' : 'مساءً';
    final minuteStr = time.minute.toString().padLeft(2, '0');
    return '$hour:$minuteStr $period';
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && !_selectedTimes.contains(picked)) {
      setState(() {
        _selectedTimes.add(picked);
        _timesPerDay = _selectedTimes.length;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 800,
      );
      if (image != null) {
        setState(() { _capturedImage = File(image.path); });
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'تعذّر الوصول إلى الكاميرا أو معرض الصور.';
        if (e is PlatformException) {
          if (e.code == 'camera_access_denied') {
            errorMessage = 'تم رفض الإذن بالوصول للكاميرا. يرجى الانتقال إلى إعدادات الهاتف وتفعيل إذن الكاميرا لتتمكن من التقاط صورة الدواء.';
          } else if (e.code == 'photo_access_denied') {
            errorMessage = 'تم رفض الإذن بالوصول لمعرض الصور. يرجى الانتقال إلى إعدادات الهاتف وتفعيل إذن الوصول للصور لتتمكن من اختيار صورة الدواء.';
          } else {
            errorMessage = 'حدث خطأ أثناء الوصول للكاميرا: ${e.message ?? e.code}';
          }
        } else {
          errorMessage = 'حدث خطأ غير متوقع: $e';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Widget _imagePickerOption({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: iconColor.withValues(alpha: 0.08),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 4.w),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconColor, size: 22.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    if (subtitle != null) ...[
                      SizedBox(height: 2.h),
                      Text(subtitle, style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 20.sp, color: AppColors.textLight),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40.w, height: 4.h, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
              SizedBox(height: 20.h),
              Text('اختر مصدر الصورة', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 16.h),
              _imagePickerOption(
                icon: Icons.camera_alt_rounded, iconBg: AppColors.primaryLight, iconColor: AppColors.primary,
                title: 'الكاميرا', subtitle: 'التقط صورة الآن',
                onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.camera); },
              ),
              SizedBox(height: 4.h),
              _imagePickerOption(
                icon: Icons.photo_library_rounded, iconBg: const Color(0xFFF0FDF4), iconColor: const Color(0xFF16A34A),
                title: 'معرض الصور', subtitle: 'اختر من الصور الموجودة',
                onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.gallery); },
              ),
              if (_capturedImage != null) ...[
                const Divider(height: 20),
                _imagePickerOption(
                  icon: Icons.delete_outline, iconBg: const Color(0xFFFEF2F2), iconColor: AppColors.error,
                  title: 'حذف الصورة الحالية', subtitle: null,
                  onTap: () { Navigator.pop(ctx); setState(() { _capturedImage = null; }); },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MedicationCubit, MedicationState>(
      listener: (context, state) {
        if (state is MedicationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: AppColors.success),
          );
          Navigator.pop(context);
        } else if (state is MedicationError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: AppColors.error),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(_currentStep == 0 ? 'إضافة دواء جديد' : 'مواعيد الجرعات'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (_currentStep > 0) {
                setState(() { _currentStep--; });
              } else {
                Navigator.pop(context);
              }
            },
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                child: Row(
                  children: [
                    _buildStepDot(0, 'التفاصيل'),
                    _buildStepLine(0),
                    _buildStepDot(1, 'المواعيد'),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.all(24.w),
                  child: _currentStep == 0 ? _buildDetailsStep() : _buildScheduleStep(),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(24.w),
                child: Row(
                  children: [
                    if (_currentStep > 0) ...[
                      Expanded(
                        flex: 1,
                        child: OutlinedButton(
                          onPressed: () { setState(() { _currentStep--; }); },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('السابق'),
                        ),
                      ),
                      SizedBox(width: 12.w),
                    ],
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _onNextPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          _currentStep == 1 ? 'حفظ الجدول' : 'التالي',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepDot(int index, String label) {
    final bool isActive = _currentStep == index;
    final bool isDone = _currentStep > index;
    return Column(
      children: [
        Container(
          width: 32.w, height: 32.w,
          decoration: BoxDecoration(
            color: isDone ? AppColors.success : isActive ? AppColors.primary : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: isDone ? AppColors.success : isActive ? AppColors.primary : AppColors.border, width: 2),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : Text('${index + 1}', style: TextStyle(color: isActive ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.bold)),
          ),
        ),
        SizedBox(height: 4.h),
        Text(label, style: TextStyle(fontSize: 12.sp, color: isActive ? AppColors.primary : AppColors.textLight, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }

  Widget _buildStepLine(int index) {
    final bool isDone = _currentStep > index;
    return Expanded(child: Container(height: 2.h, color: isDone ? AppColors.success : AppColors.border));
  }

  Widget _buildDetailsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: GestureDetector(
            onTap: _showImageSourceDialog,
            child: Container(
              width: 110.w, height: 110.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _capturedImage != null ? AppColors.primary : AppColors.border, width: _capturedImage != null ? 2 : 1.5),
                boxShadow: AppColors.cardShadow,
              ),
              child: _capturedImage != null
                  ? Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(_capturedImage!, width: 110.w, height: 110.w, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 6.h, right: 6.w,
                          child: Container(
                            padding: EdgeInsets.all(4.w),
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), shape: BoxShape.circle),
                            child: Icon(Icons.edit, color: Colors.white, size: 14.sp),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.w),
                          decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                          child: Icon(Icons.camera_alt_rounded, color: AppColors.primary, size: 26.sp),
                        ),
                        SizedBox(height: 8.h),
                        Text('تصوير الدواء', style: TextStyle(fontSize: 12.sp, color: AppColors.primary, fontWeight: FontWeight.bold)),
                        Text('اختياري', style: TextStyle(fontSize: 10.sp, color: AppColors.textLight)),
                      ],
                    ),
            ),
          ),
        ),
        SizedBox(height: 20.h),

        Text('اسم الدواء', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        SizedBox(height: 8.h),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            hintText: 'مثال: Augmentin 1g',
            errorText: _nameError ? 'هذا الحقل مطلوب' : null,
            errorBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppColors.error)),
          ),
        ),
        SizedBox(height: 16.h),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الشكل الدوائي', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  SizedBox(height: 8.h),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedForm,
                    isExpanded: true,
                    items: ['قرص (Tablet)', 'كبسولة (Capsule)', 'شراب (Liquid)', 'حقنة (Injection)', 'دهان (Cream)']
                        .map((f) => DropdownMenuItem(value: f, child: Text(f, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (val) { setState(() { _selectedForm = val!; }); },
                    decoration: InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12.w)),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('التركيز (اختياري)', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  SizedBox(height: 8.h),
                  TextField(controller: _strengthController, decoration: const InputDecoration(hintText: '500mg')),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),

        Text('إرشادات الاستخدام', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        SizedBox(height: 8.h),
        DropdownButtonFormField<String>(
          initialValue: _selectedInstruction,
          isExpanded: true,
          items: ['بعد الأكل', 'قبل الأكل', 'أثناء الأكل', 'على الريق', 'عند اللزوم']
              .map((inst) => DropdownMenuItem(value: inst, child: Text(inst))).toList(),
          onChanged: (val) { setState(() { _selectedInstruction = val!; }); },
          decoration: const InputDecoration(),
        ),
        SizedBox(height: 20.h),

        _buildCounterRow('مرات في اليوم', _timesPerDay, 'مرات',
          onMinus: () {
            if (_timesPerDay > 1) {
              setState(() { _timesPerDay--; _distributeTimes(); });
            }
          },
          onPlus: () {
            setState(() { _timesPerDay++; _distributeTimes(); });
          },
        ),
        SizedBox(height: 12.h),
        _buildCounterRow('مدة العلاج', _durationDays, 'يوم',
          onMinus: () { if (_durationDays > 1) setState(() { _durationDays--; }); },
          onPlus: () { setState(() { _durationDays++; }); },
        ),
        SizedBox(height: 12.h),
        _buildCounterRow('إجمالي الكمية', _totalStock, _getStockUnit(),
          onMinus: () { if (_totalStock > 1) setState(() { _totalStock--; }); },
          onPlus: () { setState(() { _totalStock++; }); },
        ),

        SizedBox(height: 20.h),

        Text('نوع الجدولة', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        SizedBox(height: 8.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: Column(
            children: [
              _scheduleTypeOption(ScheduleType.daily, 'يومي', 'تذكير يومي في الأوقات المحددة'),
              SizedBox(height: 4.h),
              _scheduleTypeOption(ScheduleType.weekly, 'أسبوعي', 'أيام محددة في الأسبوع'),
              if (_scheduleType == ScheduleType.weekly) ...[
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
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
              SizedBox(height: 4.h),
              _scheduleTypeOption(ScheduleType.interval, 'كل N يوم', 'جرعة كل عدد محدد من الأيام'),
              if (_scheduleType == ScheduleType.interval)
                Padding(
                  padding: EdgeInsets.only(top: 8.h, right: 16.w),
                  child: _buildCounterRow('كل', _intervalDays, 'يوم',
                    onMinus: () { if (_intervalDays > 1) setState(() { _intervalDays--; }); },
                    onPlus: () { setState(() { _intervalDays++; }); },
                  ),
                ),
              SizedBox(height: 4.h),
              _scheduleTypeOption(ScheduleType.monthly, 'شهري', 'يوم محدد من الشهر'),
              if (_scheduleType == ScheduleType.monthly) ...[
                SizedBox(height: 8.h),
                Padding(
                  padding: EdgeInsets.only(right: 16.w),
                  child: Row(
                    children: [
                      Text('يوم: ', style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary)),
                      SizedBox(width: 8.w),
                      SizedBox(
                        width: 100.w,
                        child: DropdownButtonFormField<int>(
                          initialValue: _monthlyDay,
                          items: _dayNumbers.map((d) => DropdownMenuItem(value: d, child: Text('$d'))).toList(),
                          onChanged: (val) { if (val != null) setState(() { _monthlyDay = val; }); },
                          decoration: InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h)),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text('من الشهر', style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        SizedBox(height: 20.h),

        Text('لون البطاقة', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 10.w,
          runSpacing: 8.h,
          children: _colorOptions.map((color) {
            final hex = '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
            final isSelected = _selectedColor.toUpperCase() == hex;
            return GestureDetector(
              onTap: () { setState(() { _selectedColor = hex; }); },
              child: Container(
                width: 36.w, height: 36.w,
                decoration: BoxDecoration(
                  color: color, shape: BoxShape.circle,
                  border: Border.all(color: isSelected ? AppColors.textPrimary : Colors.transparent, width: 3),
                ),
                child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCounterRow(String label, int value, String unit, {VoidCallback? onMinus, VoidCallback? onPlus}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _counterBtn(Icons.remove, onMinus),
              SizedBox(width: 12.w),
              Text('$value $unit', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold, color: AppColors.primary)),
              SizedBox(width: 12.w),
              _counterBtn(Icons.add, onPlus),
            ],
          ),
        ],
      ),
    );
  }

  String _getStockUnit() {
    switch (_selectedForm) {
      case 'قرص (Tablet)':
      case 'كبسولة (Capsule)':
        return 'حبة';
      case 'شراب (Liquid)':
        return 'زجاجة';
      case 'حقنة (Injection)':
        return 'أمبولة';
      case 'دهان (Cream)':
        return 'أنبوب';
      default:
        return 'حبة';
    }
  }

  Widget _counterBtn(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 32.w, height: 32.w,
        decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.textSecondary, size: 16.sp),
      ),
    );
  }

  String _getScheduleDescription() {
    switch (_scheduleType) {
      case ScheduleType.daily:
        return 'سيتم التذكير يومياً في هذه الأوقات.';
      case ScheduleType.weekly:
        final days = _selectedDaysOfWeek.map((d) => _weekDays[d]).join('، ');
        return 'سيتم التذكير في أيام: $days في هذه الأوقات.';
      case ScheduleType.interval:
        return 'سيتم التذكير كل $_intervalDays أيام في هذه الأوقات.';
      case ScheduleType.monthly:
        return 'سيتم التذكير يوم $_monthlyDay من كل شهر في هذه الأوقات.';
    }
  }

  Widget _scheduleTypeOption(ScheduleType type, String title, String subtitle) {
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
                    ? Center(
                        child: Container(
                          width: 12.w, height: 12.w,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    Text(subtitle, style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('اختر مواعيد التذكير بالجرعة للـ $_timesPerDay مرات:', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        SizedBox(height: 16.h),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _selectedTimes.length,
          itemBuilder: (context, index) {
            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () async {
                  final TimeOfDay? picked = await showTimePicker(context: context, initialTime: _selectedTimes[index]);
                  if (picked != null) { setState(() { _selectedTimes[index] = picked; }); }
                },
                borderRadius: BorderRadius.circular(12),
                splashColor: AppColors.primary.withValues(alpha: 0.06),
                child: Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Icon(Icons.access_time_rounded, color: AppColors.primary, size: 20.sp),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(_formatTimeOfDay(_selectedTimes[index]), style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        onPressed: () {
                          if (_selectedTimes.length > 1) {
                            setState(() { _selectedTimes.removeAt(index); _timesPerDay = _selectedTimes.length; });
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يجب إدخال موعد تذكير واحد على الأقل')));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        SizedBox(height: 12.h),
        Center(
          child: TextButton.icon(
            onPressed: () => _selectTime(context),
            icon: const Icon(Icons.add, color: AppColors.primary),
            label: Text('إضافة وقت', style: TextStyle(fontSize: 16.sp, color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ),

        if (_timesError)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Text('يجب إضافة موعد تذكير واحد على الأقل', style: TextStyle(fontSize: 13.sp, color: AppColors.error)),
          ),

        SizedBox(height: 16.h),
        Text(_getScheduleDescription(), style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary), textAlign: TextAlign.center),
      ],
    );
  }

  Future<void> _onNextPressed() async {
    if (_currentStep == 0) {
      setState(() { _nameError = _nameController.text.trim().isEmpty; });
      if (_nameError) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
        return;
      }
      setState(() { _currentStep = 1; });
    } else if (_currentStep == 1) {
      if (_scheduleType == ScheduleType.weekly && _selectedDaysOfWeek.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يرجى اختيار يوم واحد على الأقل في الأسبوع'), backgroundColor: AppColors.error),
        );
        return;
      }
      setState(() { _timesError = _selectedTimes.isEmpty; });
      if (_timesError) return;
      String? savedImagePath;
      if (_capturedImage != null) {
        try {
          final appDir = await getApplicationDocumentsDirectory();
          final fileName = 'med_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final savedImage = await _capturedImage!.copy('${appDir.path}/$fileName');
          savedImagePath = savedImage.path;
        } catch (e) {
          debugPrint('Error saving image: $e');
        }
      }

      final doseTimes = _selectedTimes.map((t) => DoseTime(
        hour: t.hour,
        minute: t.minute,
        label: t.period == DayPeriod.am ? 'الصباح' : 'المساء',
      )).toList();

      final fullName = _strengthController.text.trim().isNotEmpty
          ? '${_nameController.text.trim()} ${_strengthController.text.trim()}'
          : _nameController.text.trim();

      if (!mounted) return;
      try {
        await context.read<MedicationCubit>().addMedication(
          name: fullName,
          form: _getMedicationForm(),
          doseAmount: 1.0,
          doseUnit: DoseUnit.tablet,
          doseTimes: doseTimes,
          startDate: DateTime.now(),
          endDate: DateTime.now().add(Duration(days: _durationDays)),
          totalStock: _totalStock,
          notes: _selectedInstruction,
          colorHex: _selectedColor,
          imagePath: savedImagePath,
          scheduleType: _scheduleType,
          daysOfWeek: _scheduleType == ScheduleType.weekly ? _selectedDaysOfWeek.toList() : null,
          intervalDays: _scheduleType == ScheduleType.interval ? _intervalDays : null,
          monthlyDay: _scheduleType == ScheduleType.monthly ? _monthlyDay : null,
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحفظ: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }
}
