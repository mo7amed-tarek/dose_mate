import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/theme/app_animations.dart';
import 'package:dose_mate/core/widgets/animated_glass_card.dart';
import 'package:dose_mate/core/widgets/shimmer_loading.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_state.dart';

class MedicationsListPage extends StatefulWidget {
  const MedicationsListPage({super.key});

  @override
  State<MedicationsListPage> createState() => _MedicationsListPageState();
}

class _MedicationsListPageState extends State<MedicationsListPage> {
  int _activeFilterIndex = 0;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  List<Medication> _filterMedications(List<Medication> meds) {
    return meds.where((med) {
      final matchesSearch = _searchQuery.isEmpty ||
          med.name.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_activeFilterIndex == 0) return matchesSearch;
      if (_activeFilterIndex == 1) return matchesSearch && med.isActive && !med.isExpired;
      return matchesSearch && (!med.isActive || med.isExpired);
    }).toList();
  }

  Color _parseHexColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return AppColors.primary;
    try {
      final hex = hexString.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  Widget _buildMedicationImage(Medication med, Color medColor) {
    if (med.imagePath != null && med.imagePath!.isNotEmpty) {
      final file = File(med.imagePath!);
      if (file.existsSync()) {
        return Container(
          width: 56.w,
          height: 56.w,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppColors.softShadow,
            border: Border.all(color: medColor.withValues(alpha: 0.2), width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(file, width: 56.w, height: 56.w, fit: BoxFit.cover),
          ),
        );
      }
    }

    final lowerName = med.name.toLowerCase();
    if (lowerName.contains('augmentin')) {
      return _buildMedIconContainer(medColor.withValues(alpha: 0.1), medColor);
    }
    if (lowerName.contains('vitamin')) {
      return _buildMedIconContainer(medColor.withValues(alpha: 0.1), medColor);
    }
    
    return _buildMedIconContainer(medColor.withValues(alpha: 0.1), medColor);
  }

  Widget _buildMedIconContainer(Color bg, Color icon) {
    return Container(
      width: 56.w,
      height: 56.w,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(Icons.medication_rounded, color: icon, size: 24.sp),
    );
  }

  String _getDurationText(Medication med) {
    if (!med.isActive) return 'موقوف';
    if (med.isExpired) return 'منتهي';
    if (med.endDate != null) {
      final days = med.endDate!.difference(DateTime.now()).inDays;
      if (days <= 0) return 'اليوم الأخير';
      return '$days أيام متبقية';
    }
    return 'مستمر';
  }

  String _formatTimeLabel(DoseTime dt) {
    final displayHour = dt.hour == 0 ? 12 : dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final period = dt.hour < 12 ? 'صباحاً' : 'مساءً';
    return '$period ${displayHour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _getScheduleLabel(Medication med) {
    switch (med.scheduleType) {
      case ScheduleType.daily:
        return 'يومي';
      case ScheduleType.weekly:
        if (med.daysOfWeek == null || med.daysOfWeek!.isEmpty) return 'أسبوعي';
        const labels = {1: 'إث', 2: 'ثل', 3: 'أر', 4: 'خم', 5: 'جم', 6: 'سب', 7: 'أح'};
        return med.daysOfWeek!.map((d) => labels[d] ?? '').join(' ');
      case ScheduleType.interval:
        return 'كل ${med.intervalDays ?? 2} يوم';
      case ScheduleType.monthly:
        return 'شهري يوم ${med.monthlyDay ?? 1}';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
              child: Row(
                children: [
                  Text(
                    'الأدوية',
                    style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(width: 10.w),
                  Container(
                    width: 8.w,
                    height: 8.w,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.pushNamed(context, '/add_medication'),
                      icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                      iconSize: 20.sp,
                      tooltip: 'إضافة دواء',
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 14.h),

            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: AppColors.cardShadow,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن دواء...',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.textLight, size: 20.sp),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close_rounded, size: 18.sp, color: AppColors.textLight),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
              child: Row(
                children: [
                  _buildPillTab(0, 'الكل'),
                  SizedBox(width: 8.w),
                  _buildPillTab(1, 'الحالية'),
                  SizedBox(width: 8.w),
                  _buildPillTab(2, 'المنتهية'),
                ],
              ),
            ),

            SizedBox(height: 12.h),

            Expanded(
              child: BlocBuilder<MedicationCubit, MedicationState>(
                buildWhen: (previous, current) =>
                    current is MedicationLoaded || current is MedicationSuccess || current is MedicationLoading,
                builder: (context, state) {
                  if (state is MedicationLoading) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: ShimmerList(itemCount: 4, itemHeight: 96.h, spacing: 10.h),
                    );
                  }

                  List<Medication> allMeds = [];
                  if (state is MedicationLoaded) {
                    allMeds = state.medications;
                  } else if (state is MedicationSuccess) {
                    allMeds = state.medications;
                  }

                  final filtered = _filterMedications(allMeds);

                  if (filtered.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.all(20.w),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              allMeds.isEmpty ? Icons.medication_outlined : Icons.hourglass_empty_rounded,
                              size: 48.sp,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            allMeds.isEmpty ? 'لا توجد أدوية بعد\nأضف دواءك الأول من زرار +' : 'لا توجد أدوية مطابقة',
                            style: TextStyle(fontSize: 16.sp, color: AppColors.textSecondary, height: 1.5),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final med = filtered[index];
                      return _StaggeredCard(
                        index: index,
                        child: _buildMedicationCard(med),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicationCard(Medication med) {
    final medColor = _parseHexColor(med.colorHex);
    final isActive = med.isActive && !med.isExpired;
    final statusColor = isActive ? medColor : AppColors.textLight;
    final statusBg = isActive ? medColor.withValues(alpha: 0.1) : AppColors.surfaceContainer;
    final durationText = _getDurationText(med);

    return Dismissible(
      key: ValueKey(med.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          gradient: AppColors.errorGradient,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_rounded, color: Colors.white, size: 28.sp),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('تأكيد الحذف'),
            content: Text('هل تريد حذف الدواء "${med.name}"؟'),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('حذف', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        context.read<MedicationCubit>().deleteMedication(med.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الدواء')),
        );
      },
      child: AnimatedGlassCard(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.all(14.w),
        borderRadius: 18,
        borderColor: medColor.withValues(alpha: 0.25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildMedicationImage(med, medColor),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        med.name,
                        style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        med.notes ?? '${med.doseAmount.toInt()} جرعة',
                        style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: medColor.withValues(alpha: 0.15), width: 1),
                  ),
                  child: Text(
                    durationText,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 20.h, color: AppColors.borderLight),
            Row(
              children: [
              Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.schedule_rounded, size: 14.sp, color: AppColors.textLight),
                                  SizedBox(width: 4.w),
                                  Expanded(
                                    child: Text(
                                      med.doseTimes.map((t) => _formatTimeLabel(t)).join(' • '),
                                      style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 2.h),
                              Row(
                                children: [
                                  Icon(Icons.date_range_rounded, size: 14.sp, color: AppColors.textLight),
                                  SizedBox(width: 4.w),
                                  Text(
                                    _getScheduleLabel(med),
                                    style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                if (med.isLowStock)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${med.remainingStock} متبقي',
                      style: TextStyle(fontSize: 11.sp, color: AppColors.error, fontWeight: FontWeight.bold),
                    ),
                  ),
                SizedBox(width: 8.w),
                InkWell(
                  onTap: () => Navigator.pushNamed(context, '/edit_medication', arguments: med),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: EdgeInsets.all(6.w),
                    child: Icon(Icons.edit_outlined, size: 18.sp, color: AppColors.textLight),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillTab(int index, String label) {
    final isSelected = _activeFilterIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeFilterIndex = index),
        child: AnimatedContainer(
          duration: AppAnimations.fast,
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.primaryGradient : null,
            color: isSelected ? null : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? Colors.transparent : AppColors.border,
              width: 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.textSecondary,
              fontSize: 14.sp,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _StaggeredCard extends StatefulWidget {
  final int index;
  final Widget child;

  const _StaggeredCard({required this.index, required this.child});

  @override
  State<_StaggeredCard> createState() => _StaggeredCardState();
}

class _StaggeredCardState extends State<_StaggeredCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.0, 0.0, 0.2, 1.0),
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curved);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved);
    Future.delayed(Duration(milliseconds: 50 * widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(offset: _slide.value, child: child),
        );
      },
    );
  }
}
