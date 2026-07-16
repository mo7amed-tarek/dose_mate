import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/widgets/animated_glass_card.dart';
import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';
import 'package:dose_mate/features/vitals/presentation/cubit/vitals_cubit.dart';
import 'package:dose_mate/features/vitals/presentation/cubit/vitals_state.dart';

class VitalsPage extends StatefulWidget {
  const VitalsPage({super.key});

  @override
  State<VitalsPage> createState() => _VitalsPageState();
}

class _VitalsPageState extends State<VitalsPage> {
  @override
  void initState() {
    super.initState();
    context.read<VitalsCubit>().loadVitals();
  }

  void _showAddVitalDialog() {
    VitalType selectedType = VitalType.bloodPressure;
    final value1Controller = TextEditingController();
    final value2Controller = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('إضافة قياس جديد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<VitalType>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'نوع القياس'),
                    items: const [
                      DropdownMenuItem(value: VitalType.bloodPressure, child: Text('ضغط الدم')),
                      DropdownMenuItem(value: VitalType.bloodSugar, child: Text('مستوى السكر')),
                      DropdownMenuItem(value: VitalType.heartRate, child: Text('نبضات القلب')),
                      DropdownMenuItem(value: VitalType.weight, child: Text('الوزن')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          selectedType = val;
                        });
                      }
                    },
                  ),
                  SizedBox(height: 10.h),
                  if (selectedType == VitalType.bloodPressure) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: value1Controller,
                            decoration: const InputDecoration(labelText: 'الانقباضي (SYS)'),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: TextField(
                            controller: value2Controller,
                            decoration: const InputDecoration(labelText: 'الانبساطي (DIA)'),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    TextField(
                      controller: value1Controller,
                      decoration: InputDecoration(
                        labelText: selectedType == VitalType.weight ? 'الوزن (كجم)' : 
                                   selectedType == VitalType.bloodSugar ? 'مستوى السكر (mg/dL)' : 'النبض (bpm)',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                  SizedBox(height: 10.h),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () {
                  final val1 = double.tryParse(value1Controller.text);
                  final val2 = double.tryParse(value2Controller.text);
                  
                  if (val1 != null) {
                    final newVital = VitalsModel(
                      type: selectedType,
                      value1: val1,
                      value2: selectedType == VitalType.bloodPressure ? val2 : null,
                      timestamp: DateTime.now(),
                      notes: notesController.text.isNotEmpty ? notesController.text : null,
                    );
                    context.read<VitalsCubit>().addVital(newVital);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          );
        }
      ),
    );
  }

  String _getVitalTypeName(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure: return 'ضغط الدم';
      case VitalType.bloodSugar: return 'مستوى السكر';
      case VitalType.heartRate: return 'نبضات القلب';
      case VitalType.weight: return 'الوزن';
    }
  }

  IconData _getVitalTypeIcon(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure: return Icons.monitor_heart_rounded;
      case VitalType.bloodSugar: return Icons.water_drop_rounded;
      case VitalType.heartRate: return Icons.favorite_rounded;
      case VitalType.weight: return Icons.monitor_weight_rounded;
    }
  }

  Color _getVitalTypeColor(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure: return Colors.deepPurple;
      case VitalType.bloodSugar: return Colors.blue;
      case VitalType.heartRate: return Colors.red;
      case VitalType.weight: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('المؤشرات الحيوية'),
      ),
      body: BlocBuilder<VitalsCubit, VitalsState>(
        builder: (context, state) {
          if (state is VitalsLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is VitalsLoaded) {
            final vitals = state.vitals;
            if (vitals.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.monitor_heart_outlined, size: 64.sp, color: AppColors.textLight),
                    SizedBox(height: 16.h),
                    Text(
                      'لا توجد قياسات مسجلة\nأضف قياسات الضغط والسكر والوزن لمتابعتها',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16.sp, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: EdgeInsets.all(20.w),
              itemCount: vitals.length,
              itemBuilder: (context, index) {
                final vital = vitals[index];
                final dateStr = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(vital.timestamp);
                
                String valueStr = '';
                if (vital.type == VitalType.bloodPressure) {
                  valueStr = '${vital.value1.toInt()} / ${vital.value2?.toInt() ?? 0} mmHg';
                } else if (vital.type == VitalType.bloodSugar) {
                  valueStr = '${vital.value1.toInt()} mg/dL';
                } else if (vital.type == VitalType.heartRate) {
                  valueStr = '${vital.value1.toInt()} bpm';
                } else if (vital.type == VitalType.weight) {
                  valueStr = '${vital.value1.toStringAsFixed(1)} kg';
                }

                return AnimatedGlassCard(
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  borderRadius: 18,
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: _getVitalTypeColor(vital.type).withValues(alpha: 0.1),
                        child: Icon(_getVitalTypeIcon(vital.type), color: _getVitalTypeColor(vital.type)),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_getVitalTypeName(vital.type), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp)),
                                Text(valueStr, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp, color: AppColors.primary)),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            Text(dateStr, style: TextStyle(color: AppColors.textLight, fontSize: 12.sp)),
                            if (vital.notes != null) ...[
                              SizedBox(height: 4.h),
                              Text(vital.notes!, style: const TextStyle(color: AppColors.textSecondary)),
                            ]
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        onPressed: () => context.read<VitalsCubit>().deleteVital(vital.id),
                      ),
                    ],
                  ),
                );
              },
            );
          }
          return const SizedBox();
        },
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: AppColors.primaryGradient,
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _showAddVitalDialog,
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('إضافة قياس', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}
