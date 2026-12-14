import "package:flutter/material.dart";
import "../localization/patient_strings.dart";

class TheraProviderPlaceholder extends StatelessWidget {
  const TheraProviderPlaceholder({
    super.key,
    this.doctor = false,
    this.kind = "center",
  });
  final bool doctor;
  final String kind;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xffeaf0fe),
    child: SizedBox(
      height: 144,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (doctor)
            Image.asset(
              "assets/images/reference-doctor.webp",
              fit: BoxFit.cover,
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final right = kind == "laboratory" || kind == "pharmacy";
                final bottom = kind == "radiology" || kind == "pharmacy";
                return ClipRect(
                  child: Stack(
                    children: [
                      Positioned(
                        left: right ? -constraints.maxWidth : 0,
                        top: bottom ? -constraints.maxHeight : 0,
                        width: constraints.maxWidth * 2,
                        height: constraints.maxHeight * 2,
                        child: Image.asset(
                          "assets/images/provider-facilities.png",
                          fit: BoxFit.fill,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ColoredBox(
              color: const Color(0xeeffffff),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  "صورة توضيحية".tr(context),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xff334155),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
