import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_list_card.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_proj_details_screen.dart';

class DraftProjectsScreen extends StatelessWidget {
  const DraftProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        final cubit = context.read<HomeCubit>();
        final drafts = state is HomeLoaded
            ? state.summary.draftProjects
            : (cubit.lastSummary?.draftProjects ?? const <HomeProjectEntity>[]);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            iconTheme: const IconThemeData(color: AppColors.primaryColor),
            title: Text(
              'Draft Projects (${drafts.length})',
              style: TextStyles.subtitle.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: TeamnaHomeBackground(
            child: MainAppBarContent(
              toolbarHeight: kToolbarHeight,
              child: drafts.isEmpty
                  ? Center(
                      child: Text(
                        'No saved drafts yet.',
                        style: TextStyles.body.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.all(AppDesign.padding),
                      itemCount: drafts.length,
                      separatorBuilder: (_, _) => SizedBox(height: 12.h),
                      itemBuilder: (context, index) {
                        final draft = drafts[index];
                        return DraftListCard(
                          draft: draft,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: cubit,
                                child: DraftProjectDetailsScreen(draft: draft),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}
