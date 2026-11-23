import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:dr_hakeem/features/onboarding_screen/view.dart';
import 'package:dr_hakeem/features/splash/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplashCubit extends Cubit<SplashState> {
  SplashCubit() : super(SplashStateInit());

  double scale = 0.4;
  double logoSize = 80;
  Color backgroundColor = const Color(0xFF00A99D);

  Future<void> startAnimation(
    BuildContext context, {
    VoidCallback? onComplete,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (isClosed) return;
    scale = 0.8;
    logoSize = 100;
    emit(SplashStateUpdated());

    await Future.delayed(const Duration(milliseconds: 600));
    if (isClosed) return;
    scale = 1.2;
    logoSize = 130;
    emit(SplashStateUpdated());

    await Future.delayed(const Duration(milliseconds: 800));
    if (isClosed) return;
    scale = 1.6;
    logoSize = 160;
    emit(SplashStateUpdated());

    await Future.delayed(const Duration(milliseconds: 700));
    if (isClosed) return;
    backgroundColor = Colors.white;
    emit(SplashStateUpdated());

    await Future.delayed(const Duration(seconds: 1));
    if (context.mounted) {
      if (onComplete != null) {
        onComplete();
      } else {
        MagicRouter.navigateTo(const OnBoardingScreensPage());
      }
    }
  }
}
