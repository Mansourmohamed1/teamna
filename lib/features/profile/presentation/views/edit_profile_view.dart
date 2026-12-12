import 'dart:io';

import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/validators/validation.dart';
import 'package:t2mna/features/create_team/presentation/widgets/custom_labeled_text_field.dart';
import 'package:t2mna/features/create_team/presentation/widgets/tip_info_card.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/leader_app_bar.dart';

import '../../data/datasources/profile_firebase_datasource.dart';
import '../../data/models/user_profile_model.dart';
import '../widgets/edit_profile_photo_row.dart';

class EditProfileView extends StatefulWidget {
  final UserProfileModel profile;

  const EditProfileView({super.key, required this.profile});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();

  final ProfileFirebaseDataSource _dataSource = ProfileFirebaseDataSource();

  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _bioController;
  late final TextEditingController _githubController;

  File? _selectedImage;
  bool _isSaving = false;

  static const int _maxBioLength = 160;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.profile.fullName);

    _roleController = TextEditingController(
      text: widget.profile.roleAndCity.split('·').first.trim(),
    );

    _bioController = TextEditingController(text: widget.profile.bio)
      ..addListener(_updateBioCounter);

    _githubController = TextEditingController(text: widget.profile.githubUrl);
  }

  void _updateBioCounter() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _bioController.dispose();
    _githubController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image != null && mounted) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not select image: $e')));
    }
  }

  Future<void> _onSaveChanges() async {
    if (_isSaving) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final city = widget.profile.roleAndCity.contains('·')
          ? widget.profile.roleAndCity.split('·').last.trim()
          : 'Cairo';

      final updatedName = _nameController.text.trim();
      final nameParts = updatedName.split(RegExp(r'\s+'));

      final updatedInitials = nameParts.length >= 2
          ? '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase()
          : updatedName
                .substring(0, updatedName.length >= 2 ? 2 : 1)
                .toUpperCase();

      // Keep the old photo URL unless a new image is selected.
      String? updatedPhotoUrl = widget.profile.photoUrl;

      // Upload the selected image to Cloudinary.
      if (_selectedImage != null) {
        updatedPhotoUrl = await _dataSource.uploadProfileImage(_selectedImage!);
      }

      final updatedProfile = UserProfileModel(
        initials: updatedInitials,
        fullName: updatedName,
        roleAndCity: '${_roleController.text.trim()} · $city',

        // Preserve Profile Wizard data.
        batchTag: widget.profile.batchTag,
        trackTag: widget.profile.trackTag,
        initiative: widget.profile.initiative,
        status: widget.profile.status,
        level: widget.profile.level,

        bio: _bioController.text.trim(),
        isVerified: widget.profile.isVerified,
        verificationTitle: widget.profile.verificationTitle,
        verificationDate: widget.profile.verificationDate,
        projectsCount: widget.profile.projectsCount,
        applicationsCount: widget.profile.applicationsCount,
        avgMatchPercentage: widget.profile.avgMatchPercentage,
        skills: widget.profile.skills,
        primarySkill: widget.profile.primarySkill,
        recentActivities: widget.profile.recentActivities,
        photoUrl: updatedPhotoUrl,
        githubUrl: _githubController.text.trim(),
      );

      // Save profile data and image URL in Firestore.
      await _dataSource.saveProfile(updatedProfile);

      if (!mounted) return;

      Navigator.pop(context, updatedProfile);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save profile: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: TeamnaHomeBackground(
        child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.screenHorizontalPadding.w,
          ),
          child: Column(
            children: [
              SizedBox(height: AppSizes.sm.h),
              const LeaderAppBar(title: 'Edit profile'),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: AppSizes.lg.h,
                    bottom: AppSizes.lg.h,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EditProfilePhotoRow(
                          initials: widget.profile.initials,
                          photoUrl: widget.profile.photoUrl,
                          selectedImage: _selectedImage,
                          onChangeTap: _pickProfileImage,
                        ),

                        if (_selectedImage != null) ...[
                          SizedBox(height: AppSizes.sm.h),
                          Text(
                            'New profile photo selected',
                            style: TextStyles.caption.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.greenColor,
                            ),
                          ),
                        ],

                        SizedBox(height: AppSizes.xl.h),

                        CustomLabeledTextField(
                          label: 'Full name',
                          hintText: 'Nour Adel',
                          controller: _nameController,
                          prefixIcon: Icons.person_outline_rounded,
                          validator: (val) => AppValidators.required(
                            val,
                            message: 'Full name is required',
                          ),
                        ),

                        SizedBox(height: AppSizes.lg.h),

                        CustomLabeledTextField(
                          label: 'Role',
                          hintText: 'Flutter Developer',
                          controller: _roleController,
                          prefixIcon: Icons.edit_outlined,
                          validator: (val) => AppValidators.required(
                            val,
                            message: 'Role is required',
                          ),
                        ),

                        SizedBox(height: AppSizes.lg.h),

                        CustomLabeledTextField(
                          label: 'Short bio',
                          hintText: 'Tell teams about what you build...',
                          controller: _bioController,
                          maxLines: 3,
                          maxLength: _maxBioLength,
                        ),

                        SizedBox(height: 4.h),

                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${_bioController.text.length} / $_maxBioLength',
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              fontSize: 11.sp,
                              color: AppColors.blurcl,
                            ),
                          ),
                        ),

                        SizedBox(height: AppSizes.md.h),

                        CustomLabeledTextField(
                          label: 'GitHub',
                          hintText: 'github.com/username',
                          controller: _githubController,
                          prefixIcon: Icons.alt_route_rounded,
                        ),

                        SizedBox(height: AppSizes.lg.h),

                        TipInfoCard(
                          title: 'Initiative and track are locked',
                          description:
                              '${widget.profile.initiative.isNotEmpty ? widget.profile.initiative : 'Initiative not added'} · ${widget.profile.trackTag} · ${widget.profile.batchTag}',
                          icon: Icons.lock_outline_rounded,
                          iconColor: AppColors.primaryColor,
                          backgroundColor: AppColors.purple500.withValues(
                            alpha: 0.14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Padding(
                padding: EdgeInsets.only(
                  top: AppSizes.sm.h,
                  bottom: AppSizes.md.h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      text: _isSaving ? 'Saving...' : 'Save changes',
                      width: double.infinity,
                      onPressed: _onSaveChanges,
                    ),

                    SizedBox(height: AppSizes.sm.h),

                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        'Discard',
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.orangeColor,
                          fontWeight: FontWeight.w600,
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
      ),
    );
  }
}
