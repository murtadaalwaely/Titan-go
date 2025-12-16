import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../medical/doctor_details_screen.dart'; // ✅ تم التصحيح

class DoctorsListScreen extends StatefulWidget {
  final String specialtyId;
  final String specialtyName;
  
  const DoctorsListScreen({
    super.key,
    required this.specialtyId,
    required this.specialtyName,
  });

  @override
  State<DoctorsListScreen> createState() => _DoctorsListScreenState();
}

class _DoctorsListScreenState extends State<DoctorsListScreen> {
  late bool isDark;
  late bool isArabic;
  String _searchQuery = '';
  String? _selectedGovernorateId;
  List<GovernorateModel> _governorates = [];

  @override
  void initState() {
    super.initState();
    _loadGovernorates();
  }

  Future<void> _loadGovernorates() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('provinces')
          .orderBy('order')
          .get();

      final List<GovernorateModel> govs = [];
      
      for (var doc in snapshot.docs) {
        final gov = GovernorateModel.fromDoc(doc);
        if (gov.active) {
          govs.add(gov);
        }
      }

      setState(() {
        _governorates = govs;
      });
    } catch (e) {
      print('Error loading governorates: $e');
      _governorates = [
        GovernorateModel(id: 'baghdad', nameAr: 'بغداد', nameEn: 'Baghdad', order: 1),
        GovernorateModel(id: 'basra', nameAr: 'البصرة', nameEn: 'Basra', order: 2),
        GovernorateModel(id: 'erbil', nameAr: 'أربيل', nameEn: 'Erbil', order: 3),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    isDark = Theme.of(context).brightness == Brightness.dark;
    isArabic = context.locale.languageCode == 'ar';

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          isArabic ? widget.specialtyName : _getEnglishSpecialtyName(widget.specialtyName),
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _DoctorsBackgroundPainter(isDark: isDark),
              ),
            ),
            Column(
              children: [
                // ───────── شريط البحث ─────────
                Container(
                  margin: const EdgeInsets.fromLTRB(16, kToolbarHeight + 16, 16, 0),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.08) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: isArabic ? 'ابحث عن طبيب...' : 'Search for doctor...',
                        hintStyle: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: AppColors.deepGreen,
                          size: 20,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        filled: true,
                        fillColor: Colors.transparent,
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ),
                
                // ───────── فلترة المحافظات ─────────
                if (_governorates.isNotEmpty)
                  Container(
                    height: 50,
                    margin: const EdgeInsets.only(top: 12, left: 16, right: 16),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      reverse: isArabic,
                      children: [
                        // خيار "الكل"
                        _buildGovernorateChip(
                          id: 'all',
                          name: isArabic ? 'الكل' : 'All',
                          isSelected: _selectedGovernorateId == null,
                        ),
                        const SizedBox(width: 8),
                        // المحافظات
                        ..._governorates.map((gov) {
                          final isSelected = _selectedGovernorateId == gov.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildGovernorateChip(
                              id: gov.id,
                              name: isArabic ? gov.nameAr : gov.nameEn,
                              isSelected: isSelected,
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                
                const SizedBox(height: 8),
                
                // ───────── قائمة الأطباء ─────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _DoctorsList(
                      specialtyId: widget.specialtyId,
                      isDark: isDark,
                      isArabic: isArabic,
                      searchQuery: _searchQuery,
                      selectedGovernorateId: _selectedGovernorateId,
                      governorates: _governorates,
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

  Widget _buildGovernorateChip({
    required String id,
    required String name,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          if (id == 'all') {
            _selectedGovernorateId = null;
          } else {
            _selectedGovernorateId = id;
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.deepGreen : 
              (isDark ? Colors.white.withOpacity(0.1) : Colors.grey[100]),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected ? AppColors.deepGreen : 
                (isDark ? Colors.white.withOpacity(0.2) : Colors.grey[300]!),
            width: 1,
          ),
        ),
        child: Text(
          name,
          style: TextStyle(
            color: isSelected ? Colors.white : 
                (isDark ? Colors.white : Colors.black87),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ───────── الحصول على اسم التخصص بالإنجليزية ─────────
  String _getEnglishSpecialtyName(String arabicName) {
    final Map<String, String> specialtyTranslations = {
      'حساسية': 'Allergy',
      'أسنان': 'Dentistry',
      'جلدية': 'Dermatology',
      'قلب': 'Cardiology',
      'عيون': 'Ophthalmology',
      'أطفال': 'Pediatrics',
      'نسائية': 'Gynecology',
      'عظام': 'Orthopedics',
      'جراحة': 'Surgery',
      'باطنية': 'Internal Medicine',
      'أنف وأذن وحنجرة': 'ENT',
      'أعصاب': 'Neurology',
      'طب الأسنان': 'Dentistry',
    };
    
    return specialtyTranslations[arabicName] ?? arabicName;
  }
}

// ─────────────────────────────────────────────
// Governorate Model
// ─────────────────────────────────────────────

class GovernorateModel {
  final String id;
  final String nameAr;
  final String nameEn;
  final int order;
  final bool active;

  GovernorateModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.order,
    this.active = true,
  });

  factory GovernorateModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return GovernorateModel(
      id: doc.id,
      nameAr: data['name_ar'] ?? '',
      nameEn: data['name_en'] ?? '',
      order: (data['order'] ?? 0).toInt(),
      active: data['active'] ?? true,
    );
  }
}

// ─────────────────────────────────────────────
// Doctors List
// ─────────────────────────────────────────────

class _DoctorsList extends StatelessWidget {
  final String specialtyId;
  final bool isDark;
  final bool isArabic;
  final String searchQuery;
  final String? selectedGovernorateId;
  final List<GovernorateModel> governorates;

  const _DoctorsList({
    required this.specialtyId,
    required this.isDark,
    required this.isArabic,
    required this.searchQuery,
    this.selectedGovernorateId,
    required this.governorates,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('doctors')
          .where('specialty_ids', arrayContains: specialtyId)
          .where('doctorActive', isEqualTo: true)
          .where('Active', isEqualTo: true)

          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSkeletonList();
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              isArabic ? 'فشل تحميل الأطباء' : 'Failed to load doctors',
            ),
          );
        }

        List<DoctorModel> allDoctors = snapshot.data?.docs
                .map((d) => DoctorModel.fromDoc(d, isArabic))
                .where((d) => d.isAvailable)
                .toList() ??
            [];

        List<DoctorModel> filteredDoctors = _filterDoctors(allDoctors);

        if (filteredDoctors.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  isArabic ? 'لا توجد نتائج' : 'No results found',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          physics: const BouncingScrollPhysics(),
          itemCount: filteredDoctors.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, index) {
            final doctor = filteredDoctors[index];
            return _DoctorCard(
              doctor: doctor,
              isArabic: isArabic,
              isDark: isDark,
              index: index,
              governorates: governorates,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DoctorDetailsScreen(doctorId: doctor.id),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  List<DoctorModel> _filterDoctors(List<DoctorModel> doctors) {
    List<DoctorModel> filtered = doctors;

    // فلترة حسب البحث النصي
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((doctor) {
        final displayName = doctor.getName(isArabic);
        final clinicName = doctor.getClinicName(isArabic);
        final specialtyName = doctor.getSpecialty(isArabic);
        final cityName = doctor.getCity(isArabic);
        final areaName = doctor.getArea(isArabic);
        
        return displayName.toLowerCase().contains(searchQuery.toLowerCase()) ||
            clinicName.toLowerCase().contains(searchQuery.toLowerCase()) ||
            specialtyName.toLowerCase().contains(searchQuery.toLowerCase()) ||
            cityName.toLowerCase().contains(searchQuery.toLowerCase()) ||
            areaName.toLowerCase().contains(searchQuery.toLowerCase());
      }).toList();
    }

    // فلترة حسب المحافظة
    if (selectedGovernorateId != null && selectedGovernorateId != 'all') {
      filtered = filtered.where((doctor) {
        return doctor.governorateId == selectedGovernorateId;
      }).toList();
    }

    return filtered;
  }

  Widget _buildSkeletonList() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => _DoctorCardSkeleton(isDark: isDark),
    );
  }
}

// ─────────────────────────────────────────────
// Doctor Model (محدث)
// ─────────────────────────────────────────────

class DoctorModel {
  final String id;
  
  // الأسماء
  final String nameAr;
  final String nameEn;
  
  // التخصص
  final String specialtyNameAr;
  final String specialtyNameEn;
  
  // العيادة
  final String clinicNameAr;
  final String clinicNameEn;
  final String clinicAddressAr;
  final String clinicAddressEn;
  
  // الموقع
  final String governorateId;
  final String cityNameAr;
  final String cityNameEn;
  final String areaNameAr;
  final String areaNameEn;
  
  // الخبرة
  final String experienceAr;
  final String experienceEn;
  
  // الأخرى
  final String photoUrl;
  final double rating;
  final bool adminActive;
  final bool doctorActive;

  final bool isArabic;

  bool get isAvailable => adminActive && doctorActive;

  DoctorModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.specialtyNameAr,
    required this.specialtyNameEn,
    required this.clinicNameAr,
    required this.clinicNameEn,
    required this.clinicAddressAr,
    required this.clinicAddressEn,
    required this.governorateId,
    required this.cityNameAr,
    required this.cityNameEn,
    required this.areaNameAr,
    required this.areaNameEn,
    required this.experienceAr,
    required this.experienceEn,
    required this.photoUrl,
    required this.rating,
    required this.adminActive,
    required this.doctorActive,
    required this.isArabic,
  });

  // ───────── دوال Getters ─────────
  
  String getName(bool isArabic) => isArabic ? nameAr : (nameEn.isNotEmpty ? nameEn : nameAr);
  
  String getSpecialty(bool isArabic) => isArabic ? specialtyNameAr : (specialtyNameEn.isNotEmpty ? specialtyNameEn : specialtyNameAr);
  
  String getClinicName(bool isArabic) => isArabic ? clinicNameAr : (clinicNameEn.isNotEmpty ? clinicNameEn : clinicNameAr);
  
  String getClinicAddress(bool isArabic) => isArabic ? clinicAddressAr : (clinicAddressEn.isNotEmpty ? clinicAddressEn : clinicAddressAr);
  
  String getExperience(bool isArabic) => isArabic ? experienceAr : (experienceEn.isNotEmpty ? experienceEn : experienceAr);
  
  String getCity(bool isArabic) => isArabic ? cityNameAr : (cityNameEn.isNotEmpty ? cityNameEn : cityNameAr);
  
  String getArea(bool isArabic) => isArabic ? areaNameAr : (areaNameEn.isNotEmpty ? areaNameEn : areaNameAr);
  
  String getGovernorateName(List<GovernorateModel> governorates, bool isArabic) {
    if (governorateId.isEmpty) return '';
    
    final gov = governorates.firstWhere(
      (g) => g.id == governorateId,
      orElse: () => GovernorateModel(
        id: governorateId,
        nameAr: governorateId,
        nameEn: governorateId,
        order: 0,
      ),
    );
    
    return isArabic ? gov.nameAr : gov.nameEn;
  }

  factory DoctorModel.fromDoc(DocumentSnapshot doc, bool isArabic) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return DoctorModel(
      id: doc.id,
      nameAr: data['name_ar'] ?? '',
      nameEn: data['name_en'] ?? '',
      specialtyNameAr: data['specialty_name_ar'] ?? '',
      specialtyNameEn: data['specialty_name_en'] ?? '',
      clinicNameAr: data['clinic_name'] ?? '',
      clinicNameEn: data['clinic_name_en'] ?? '',
      clinicAddressAr: data['clinic_address'] ?? '',
      clinicAddressEn: data['clinic_address_en'] ?? '',
      governorateId: data['province_id'] ?? '',
      cityNameAr: data['city_name_ar'] ?? '',
      cityNameEn: data['city_name_en'] ?? '',
      areaNameAr: data['area_name_ar'] ?? '',
      areaNameEn: data['area_name_en'] ?? '',
      experienceAr: data['experience_ar'] ?? '',
      experienceEn: data['experience_en'] ?? '',
      photoUrl: data['photo'] ?? '',
      rating: (data['rating'] ?? 0).toDouble(),
      adminActive: data['Active'] ?? true,
      doctorActive: data['doctorActive'] ?? true,
      isArabic: isArabic,
    );
  }
}

// ─────────────────────────────────────────────
// Doctor Card (محدث)
// ─────────────────────────────────────────────

class _DoctorCard extends StatelessWidget {
  final DoctorModel doctor;
  final bool isArabic;
  final bool isDark;
  final int index;
  final List<GovernorateModel> governorates;
  final VoidCallback onTap;

  const _DoctorCard({
    required this.doctor,
    required this.isArabic,
    required this.isDark,
    required this.index,
    required this.governorates,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + index * 60),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: isArabic
                  ? [
                      // التخطيط العربي: الصورة على اليمين، المحتوى على اليسار
                      _buildDoctorImage(),
                      const SizedBox(width: 14),
                      Expanded(child: _buildDoctorInfo(context)),
                      const SizedBox(width: 10),
                      Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: Colors.grey,
                      ),
                    ]
                  : [
                      // التخطيط الإنجليزي: الصورة على اليسار، المحتوى على اليمين
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: _buildDoctorInfo(context)),
                      const SizedBox(width: 14),
                      _buildDoctorImage(),
                    ],
            ),
          ),
        ),
      ),
    );
  }

 Widget _buildDoctorInfo(BuildContext context) {
  final t = Theme.of(context).textTheme;
  final governorateName = doctor.getGovernorateName(governorates, isArabic);
  final displayName = doctor.getName(isArabic);
  final specialtyName = doctor.getSpecialty(isArabic);
  final clinicName = doctor.getClinicName(isArabic);
  final clinicAddress = doctor.getClinicAddress(isArabic);
  final cityName = doctor.getCity(isArabic);
  final areaName = doctor.getArea(isArabic);
  final experience = doctor.getExperience(isArabic);

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // اسم الطبيب وشارة المحافظة
      Row(
        children: [
          Expanded(
            child: Text(
              displayName,
              style: t.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          if (governorateName.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.deepGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.deepGreen.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                governorateName,
                style: t.bodySmall?.copyWith(
                  color: AppColors.deepGreen,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      
      const SizedBox(height: 4),
      
      // التخصص
      Text(
        specialtyName,
        style: t.bodySmall?.copyWith(
          color: AppColors.deepGreen,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      
      // المدينة والمنطقة
      if (cityName.isNotEmpty || areaName.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Icon(Icons.location_city, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  [
                    if (cityName.isNotEmpty) cityName,
                    if (areaName.isNotEmpty) areaName,
                  ].join(isArabic ? ' - ' : ' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(
                    fontSize: 12,
                    color: Colors.grey[700],
                  ),
                ),
              ),
            ],
          ),
        ),
      
      const SizedBox(height: 6),
      
      // اسم العيادة
      Row(
        children: [
          Icon(Icons.business, size: 14, color: Colors.grey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              clinicName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
      
      const SizedBox(height: 2),
      
      // عنوان العيادة
      Row(
        children: [
          Icon(Icons.location_on, size: 14, color: Colors.grey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              clinicAddress,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
      
      const SizedBox(height: 8),
      
      // التقييم والخبرة - المقسّمة إلى سطرين إذا كان المحتوى طويلاً
      LayoutBuilder(
        builder: (context, constraints) {
          final isWideEnough = constraints.maxWidth > 250;
          
          if (isWideEnough && experience.isNotEmpty) {
            // إذا كانت الشاشة واسعة بما يكفي، ضع في سطر واحد
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // التقييم
                Flexible(
                  fit: FlexFit.loose,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, size: 16, color: Colors.amber),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${doctor.rating.toStringAsFixed(1)}%',
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // الخبرة
                Flexible(
                  fit: FlexFit.loose,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.work_history, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '$experience ${isArabic ? 'سنة' : 'years'}',
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          } else {
            // إذا كانت الشاشة ضيقة، ضع كل عنصر في سطر منفصل
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // التقييم
                Row(
                  children: [
                    Icon(Icons.star, size: 16, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      '${doctor.rating.toStringAsFixed(1)}%',
                      style: t.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 4),
                
                // الخبرة
                if (experience.isNotEmpty)
                  Row(
                    children: [
                      Icon(Icons.work_history, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '$experience ${isArabic ? 'سنة' : 'years'}',
                        style: t.bodySmall?.copyWith(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
              ],
            );
          }
        },
      ),
    ],
  );
}
  Widget _buildDoctorImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: CachedNetworkImage(
        imageUrl: doctor.photoUrl,
        width: 85,
        height: 85,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          width: 85,
          height: 85,
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[800] : Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.person,
            size: 40,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
        ),
        errorWidget: (_, __, ___) => Container(
          width: 85,
          height: 85,
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[800] : Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.person,
            size: 40,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Skeleton
// ─────────────────────────────────────────────

class _DoctorCardSkeleton extends StatelessWidget {
  final bool isDark;

  const _DoctorCardSkeleton({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Background Painter
// ─────────────────────────────────────────────

class _DoctorsBackgroundPainter extends CustomPainter {
  final bool isDark;

  _DoctorsBackgroundPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.2, size.height * 0.1),
        size.width * 0.7,
        [
          AppColors.deepGreen.withOpacity(isDark ? 0.22 : 0.15),
          Colors.transparent,
        ],
      );

    canvas.drawCircle(
      Offset(size.width * 0.2, size.height * 0.1),
      size.width * 0.7,
      paint,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}