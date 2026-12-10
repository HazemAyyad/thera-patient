import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_states.dart';

class FacilityQrScanPage extends StatefulWidget {
  const FacilityQrScanPage({super.key, this.canScan = true});
  final bool canScan;
  @override
  State<FacilityQrScanPage> createState() => _FacilityQrScanPageState();
}

class _FacilityQrScanPageState extends State<FacilityQrScanPage> {
  MobileScannerController? controller;
  bool scanned = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (widget.canScan) controller = MobileScannerController();
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TheraAccountPage(
    title: 'مسح رمز المنشأة',
    error: error,
    children: [
      const AccountNote('امسح الرمز المطبوع داخل المنشأة لتسجيل وصولك.'),
      if (widget.canScan)
        SizedBox(
          height: 300,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: MobileScanner(
              controller: controller,
              errorBuilder: (context, failure) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: TheraMessage(
                    message:
                        'تعذّر فتح الكاميرا. تحقق من الإذن أو اطلب من الاستقبال تسجيل وصولك.'
                            .tr(context),
                  ),
                ),
              ),
              onDetect: (capture) {
                if (scanned || capture.barcodes.isEmpty) return;
                final value = capture.barcodes.first.rawValue;
                if (value == null || !value.startsWith('THERA:')) {
                  final message = 'رمز غير صالح. امسح رمز THERA الخاص بالمنشأة.'
                      .tr(context);
                  if (mounted && error != message) {
                    setState(() => error = message);
                  }
                  return;
                }
                scanned = true;
                Navigator.pop(context, value);
              },
            ),
          ),
        )
      else
        const AccountNote('تسجيل الوصول متاح خلال يوم الموعد فقط.'),
      const AccountNote('عند تعذر الكاميرا، اطلب من الاستقبال تسجيل وصولك.'),
      AccountButton(
        label: 'العودة للموعد',
        secondary: true,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}
