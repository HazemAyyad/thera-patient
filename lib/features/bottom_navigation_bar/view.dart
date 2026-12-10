import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/shared_widgets/thera_design_icon.dart';
import 'cubit.dart';
import 'state.dart';

class BottomNavigationBarPage extends StatelessWidget {
  const BottomNavigationBarPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => BottomNavigationBarCubit(),
    child: BlocBuilder<BottomNavigationBarCubit, BottomNavigationBarState>(
      builder: (context, state) {
        final controller = context.read<BottomNavigationBarCubit>();
        return Scaffold(
          backgroundColor: controller.index == 2
              ? const Color(0xfff5f7ff)
              : null,
          body: controller.screens[controller.index],
          bottomNavigationBar: SafeArea(
            top: false,
            child: Align(
              heightFactor: 1,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 526),
                margin: const EdgeInsets.fromLTRB(17, 0, 17, 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xffdfe5f6)),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x10243782),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final item in [
                      (0, 'house', 'الرئيسية'),
                      (1, 'search', 'البحث'),
                      (2, 'user-round', 'حسابي'),
                    ])
                      Semantics(
                        selected: controller.index == item.$1,
                        button: true,
                        child: Material(
                          color: controller.index == item.$1
                              ? const Color(0xffedf0ff)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                          child: InkWell(
                            key: ValueKey('navigation_${item.$1}'),
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => controller.updateIndex(item.$1),
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 48,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  TheraDesignIcon(
                                    item.$2,
                                    size: 18,
                                    color: controller.index == item.$1
                                        ? const Color(0xff3449ba)
                                        : const Color(0xff515f80),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.$3.tr(context),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: controller.index == item.$1
                                          ? const Color(0xff3449ba)
                                          : const Color(0xff515f80),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
