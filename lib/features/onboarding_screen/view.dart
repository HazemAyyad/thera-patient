import 'package:dr_hakeem/features/onboarding_screen/cubit.dart';
import 'package:dr_hakeem/features/onboarding_screen/state.dart';
import 'package:dr_hakeem/features/onboarding_screen/widgets/onboarding_first_screen.dart';
import 'package:dr_hakeem/features/onboarding_screen/widgets/onboarding_second_screen.dart';
import 'package:dr_hakeem/features/onboarding_screen/widgets/onboarding_third_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/routing/page_router.dart';
import '../login/view.dart';
import '../register_pages/first_register_screen/view.dart';

class OnBoardingScreensPage extends StatelessWidget {
  const OnBoardingScreensPage({super.key, this.onComplete});
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    void finish(Widget page) {
      onComplete?.call();
      MagicRouter.navigateTo(page);
    }

    return BlocProvider(
      create: (BuildContext context) => OnboardingScreenCubit(),
      child: Scaffold(
        body: BlocBuilder<OnboardingScreenCubit, OnboardingScreenState>(
          builder: (context, state) {
            final controller = BlocProvider.of<OnboardingScreenCubit>(context);
            return Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: controller.pageController,
                    scrollDirection: Axis.horizontal,
                    children: [
                      OnboardingFirstScreen(
                        onSkip: () => finish(const FirstRegisterPage()),
                        controller: controller.pageController,
                      ),
                      OnboardingSecondScreen(
                        onSkip: () => finish(const FirstRegisterPage()),
                        controller: controller.pageController,
                      ),
                      OnboardingThirdScreen(
                        onRegister: () => finish(const FirstRegisterPage()),
                        onLogin: () => finish(const LoginPage()),
                        controller: controller.pageController,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10),
              ],
            );
          },
        ),
      ),
    );
  }
}
