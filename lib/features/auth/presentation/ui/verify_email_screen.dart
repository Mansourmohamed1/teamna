import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_state.dart';
import 'package:t2mna/features/auth/presentation/ui/widgets/auth_footer_link.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class VerifyEmailScreen extends StatelessWidget {
  final String email;

  const VerifyEmailScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthEmailVerified) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            RouteNames.profileWizard,
            (route) => false,
          );
        } else if (state is AuthEmailNotVerified) {
          AppToast.showToast(
            context: context,
            title: 'Email not verified',
            description:
                'Email not verified yet. Please check your inbox or spam.',
            type: ToastificationType.warning,
          );
        } else if (state is AuthVerificationEmailSent) {
          AppToast.showToast(
            context: context,
            title: 'Verification email sent',
            description: 'Verification email resent successfully.',
            type: ToastificationType.success,
          );
        } else if (state is AuthError) {
          AppToast.showToast(
            context: context,
            title: 'Something went wrong',
            description: state.message,
            type: ToastificationType.error,
          );
        } else if (state is AuthLoggedOut) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            RouteNames.login,
            (route) => false,
          );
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.screenHorizontalPadding,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.mark_email_unread_outlined,
                        size: 80.sp,
                        color: AppColors.primaryColor,
                      ),
                      SizedBox(height: AppSizes.xl.h),
                      Text(
                        'Verify your email',
                        textAlign: TextAlign.center,
                        style: TextStyles.headline2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        'We sent a verification link to:\n$email\nOpen it, click the link, then tap Continue.',
                        textAlign: TextAlign.center,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.greyColor,
                        ),
                      ),
                      SizedBox(height: AppSizes.xl.h),
                      isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.orangeColor,
                              ),
                            )
                          : AppButton(
                              text: "I've verified my email",
                              onPressed: () => context
                                  .read<AuthCubit>()
                                  .checkEmailVerified(),
                              backgroundColor: AppColors.orangeColor,
                            ),
                      SizedBox(height: AppSizes.lg.h),
                      AuthFooterLink(
                        text: "Didn't receive the email?",
                        linkText: 'Resend',
                        onTap: isLoading
                            ? () {}
                            : () => context
                                  .read<AuthCubit>()
                                  .resendVerificationEmail(),
                      ),
                      SizedBox(height: AppSizes.sm.h),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.read<AuthCubit>().logout(),
                        child: Text(
                          'Wrong email? Log out',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.greyColor,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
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
