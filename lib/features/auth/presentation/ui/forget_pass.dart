import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/app_text_field.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/validators/validation.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_state.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onResetPassword(BuildContext context) {
    if (!_formKey.currentState!.validate()) return;

    context.read<AuthCubit>().resetPassword(
      email: _emailController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
          AppToast.showToast(
            context: context,
            title: 'Password reset failed',
            description: state.message,
            type: ToastificationType.error,
          );
        }

        if (state is AuthPasswordResetSent) {
          AppToast.showToast(
            context: context,
            title: 'Reset link sent',
            description: 'Password reset link sent! Check your inbox or spam.',
            type: ToastificationType.success,
          );
          Navigator.pop(context);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: Stack(
            children: [
              Positioned(
                top: 0,
                right: 0,
                child: Image.asset(
                  'assets/images/Ellipse (1).png',
                  width: 150.w,
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.screenHorizontalPadding,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: AppSizes.radiusXxl.h),
                        GestureDetector(
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 36.r,
                            height: 36.r,
                            decoration: const BoxDecoration(
                              color: AppColors.whiteColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              size: AppSizes.iconMedium,
                            ),
                          ),
                        ),
                        SizedBox(height: AppSizes.xl.h),
                        Text(
                          'Forgot password?',
                          style: TextStyles.headline2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.primaryColor,
                          ),
                        ),
                        const SizedBox(height: AppSizes.sm),
                        Text(
                          'Enter your email address and we will send you a link to reset your password.',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.greyColor,
                          ),
                        ),
                        SizedBox(height: AppSizes.xl.h),
                        AppTextField(
                          label: 'Email',
                          hint: 'you@example.com',
                          prefixIcon: Icons.mail_outline,
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: AppValidators.email,
                        ),
                        SizedBox(height: AppSizes.xl.h),
                        isLoading
                            ? const Center(
                                child: const AppLoadingIndicator(),
                              )
                            : AppButton(
                                text: 'Send reset link',
                                onPressed: () => _onResetPassword(context),
                                backgroundColor: AppColors.orangeColor,
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
