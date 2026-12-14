import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/create_team/presentation/widgets/custom_labeled_text_field.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/leader_app_bar.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/usecases/profile_usecases.dart';
import 'package:t2mna/features/profile/presentation/widgets/edit_links_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/edit_profile_photo_row.dart';
import 'package:t2mna/features/profile/presentation/widgets/edit_skills_section.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class EditProfileView extends StatefulWidget {
  final UserProfileModel profile;

  const EditProfileView({super.key, required this.profile});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  final ProfileUseCases _useCases = sl<ProfileUseCases>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _cityController;
  late final TextEditingController _bioController;
  late final TextEditingController _githubController;
  late final TextEditingController _linkedinController;
  late final TextEditingController _weeklyHoursController;

  late List<String> _skills;
  late List<CustomProfileLink> _customLinks;
  late String _availability;
  late String _workMode;
  late bool _lookingForProjects;
  late bool _showLinksPublicly;
  late bool _showStatsPublicly;
  late bool _showTrainingPublicly;

  File? _selectedImage;
  bool _isSaving = false;

  static const int _maxBioLength = 160;
  static const List<String> _availabilityOptions = [
    'Full-time',
    'Part-time',
    'Evenings & Weekends',
    'Flexible',
  ];
  static const List<String> _workModeOptions = ['Remote', 'Hybrid', 'On-site'];

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    final parts = p.roleAndCity.split('·');
    final initialRole = p.role.trim().isNotEmpty
        ? p.role.trim()
        : parts.first.trim();
    final initialCity = p.city.trim().isNotEmpty
        ? p.city.trim()
        : (parts.length > 1 ? parts.sublist(1).join('·').trim() : '');

    _nameController = TextEditingController(text: p.fullName);
    _roleController = TextEditingController(text: initialRole);
    _cityController = TextEditingController(text: initialCity);
    _bioController = TextEditingController(text: p.bio);
    _githubController = TextEditingController(text: p.githubUrl);
    _linkedinController = TextEditingController(text: p.linkedinUrl);
    _weeklyHoursController = TextEditingController(
      text: p.weeklyHours != null && p.weeklyHours! > 0
          ? '${p.weeklyHours}'
          : '',
    );

    _skills = List<String>.from(p.skills);
    _customLinks = List<CustomProfileLink>.from(p.customLinks);
    _availability = p.availability.trim();
    _workMode = p.workMode.trim();
    _lookingForProjects = p.lookingForProjects;
    _showLinksPublicly = p.showLinksPublicly;
    _showStatsPublicly = p.showStatsPublicly;
    _showTrainingPublicly = p.showTrainingPublicly;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _cityController.dispose();
    _bioController.dispose();
    _githubController.dispose();
    _linkedinController.dispose();
    _weeklyHoursController.dispose();
    super.dispose();
  }

  String? _validateOptionalUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (ExternalLinkService.normalizeAndValidate(trimmed) == null) {
      return 'Please enter a valid URL (e.g. https://example.com)';
    }
    return null;
  }

  Future<void> _pickProfileImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image != null && mounted) {
        setState(() => _selectedImage = File(image.path));
      }
    } catch (e) {
      if (!mounted) return;
      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description: 'Could not select image: $e',
        type: ToastificationType.error,
      );
    }
  }

  Future<void> _onSaveChanges() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      String? photoUrl = widget.profile.photoUrl;
      if (_selectedImage != null) {
        photoUrl = await _useCases.uploadProfileImage(_selectedImage!);
      }

      final role = _roleController.text.trim();
      final city = _cityController.text.trim();
      final roleAndCity = [role, city].where((e) => e.isNotEmpty).join(' · ');
      final weeklyHours = int.tryParse(_weeklyHoursController.text.trim());

      final updated = widget.profile.copyWith(
        fullName: _nameController.text.trim(),
        role: role,
        city: city,
        roleAndCity: roleAndCity,
        bio: _bioController.text.trim(),
        skills: _skills,
        primarySkill: _skills.isNotEmpty ? _skills.first : '',
        githubUrl: _githubController.text.trim(),
        linkedinUrl: _linkedinController.text.trim(),
        customLinks: _customLinks,
        availability: _availability,
        weeklyHours: weeklyHours,
        workMode: _workMode,
        lookingForProjects: _lookingForProjects,
        showLinksPublicly: _showLinksPublicly,
        showStatsPublicly: _showStatsPublicly,
        showTrainingPublicly: _showTrainingPublicly,
        photoUrl: photoUrl,
      );

      await _useCases.updateProfile(updated);

      if (!mounted) return;
      AppToast.showToast(
        context: context,
        title: 'Completed successfully',
        description: 'Profile updated successfully',
        type: ToastificationType.success,
      );
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description: 'Failed to update profile: $e',
        type: ToastificationType.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              const LeaderAppBar(title: 'Edit Profile'),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: 8.h),
                        WorkspaceSurface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const WorkspaceSectionHeader(
                                title: 'Personal & Professional Info',
                              ),
                              SizedBox(height: 12.h),
                              EditProfilePhotoRow(
                                initials: widget.profile.initials,
                                photoUrl: widget.profile.photoUrl,
                                selectedImage: _selectedImage,
                                onChangeTap: _pickProfileImage,
                              ),
                              SizedBox(height: 16.h),
                              CustomLabeledTextField(
                                label: 'Full Name',
                                hintText: 'Enter your full name',
                                controller: _nameController,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Full name is required'
                                    : null,
                              ),
                              SizedBox(height: 12.h),
                              CustomLabeledTextField(
                                label: 'Professional Title / Role',
                                hintText: 'e.g. Flutter Developer',
                                controller: _roleController,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Role is required'
                                    : null,
                              ),
                              SizedBox(height: 12.h),
                              CustomLabeledTextField(
                                label: 'City',
                                hintText: 'e.g. Cairo',
                                controller: _cityController,
                              ),
                              SizedBox(height: 12.h),
                              CustomLabeledTextField(
                                label: 'Bio',
                                hintText: 'Tell teams about your experience...',
                                controller: _bioController,
                                maxLines: 4,
                                maxLength: _maxBioLength,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 14.h),
                        EditSkillsSection(
                          skills: _skills,
                          onAddSkill: (skill) =>
                              setState(() => _skills.add(skill)),
                          onRemoveSkill: (skill) =>
                              setState(() => _skills.remove(skill)),
                        ),
                        SizedBox(height: 14.h),
                        EditLinksSection(
                          githubController: _githubController,
                          linkedinController: _linkedinController,
                          customLinks: _customLinks,
                          urlValidator: _validateOptionalUrl,
                          onAddCustomLink: (link) =>
                              setState(() => _customLinks.add(link)),
                          onEditCustomLink: (index, updated) =>
                              setState(() => _customLinks[index] = updated),
                          onRemoveCustomLink: (index) =>
                              setState(() => _customLinks.removeAt(index)),
                        ),
                        SizedBox(height: 14.h),
                        WorkspaceSurface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const WorkspaceSectionHeader(
                                title: 'Availability & Preferences',
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                'Availability',
                                style: WorkspaceTokens.captionStyle(
                                  context: context,
                                  fontSize: 12.sp,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Wrap(
                                spacing: 8.w,
                                runSpacing: 8.h,
                                children: _availabilityOptions.map((opt) {
                                  final selected = _availability == opt;
                                  return ChoiceChip(
                                    label: Text(opt),
                                    selected: selected,
                                    selectedColor: AppColors.lightPurpleColor,
                                    onSelected: (_) => setState(
                                      () => _availability = selected ? '' : opt,
                                    ),
                                  );
                                }).toList(),
                              ),
                              SizedBox(height: 12.h),
                              Text(
                                'Work Mode',
                                style: WorkspaceTokens.captionStyle(
                                  context: context,
                                  fontSize: 12.sp,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Wrap(
                                spacing: 8.w,
                                runSpacing: 8.h,
                                children: _workModeOptions.map((opt) {
                                  final selected = _workMode == opt;
                                  return ChoiceChip(
                                    label: Text(opt),
                                    selected: selected,
                                    selectedColor: AppColors.lightPurpleColor,
                                    onSelected: (_) => setState(
                                      () => _workMode = selected ? '' : opt,
                                    ),
                                  );
                                }).toList(),
                              ),
                              SizedBox(height: 12.h),
                              CustomLabeledTextField(
                                label: 'Weekly Hours',
                                hintText: 'e.g. 15',
                                controller: _weeklyHoursController,
                              ),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: AppColors.primaryColor,
                                title: const Text('Open to new projects'),
                                subtitle: const Text(
                                  'Let project leaders know you are available to collaborate',
                                ),
                                value: _lookingForProjects,
                                onChanged: (v) =>
                                    setState(() => _lookingForProjects = v),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 14.h),
                        WorkspaceSurface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const WorkspaceSectionHeader(
                                title: 'Privacy Settings',
                              ),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: AppColors.primaryColor,
                                title: const Text('Show social links publicly'),
                                subtitle: const Text(
                                  'Allow other developers to see and open your links',
                                ),
                                value: _showLinksPublicly,
                                onChanged: (v) =>
                                    setState(() => _showLinksPublicly = v),
                              ),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: AppColors.primaryColor,
                                title: const Text('Show statistics publicly'),
                                subtitle: const Text(
                                  'Display your projects and completed tasks count',
                                ),
                                value: _showStatsPublicly,
                                onChanged: (v) =>
                                    setState(() => _showStatsPublicly = v),
                              ),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: AppColors.primaryColor,
                                title: const Text(
                                  'Show training info publicly',
                                ),
                                subtitle: const Text(
                                  'Display your initiative, track, and batch details',
                                ),
                                value: _showTrainingPublicly,
                                onChanged: (v) =>
                                    setState(() => _showTrainingPublicly = v),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 20.h),
                        WorkspacePrimaryButton(
                          label: _isSaving ? 'Saving...' : 'Save Changes',
                          isLoading: _isSaving,
                          onPressed: _isSaving ? null : _onSaveChanges,
                        ),
                        SizedBox(height: 32.h),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
