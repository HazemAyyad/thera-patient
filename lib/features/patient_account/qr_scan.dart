import '../../core/localization/patient_strings.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class FacilityQrScanPage extends StatefulWidget {
  const FacilityQrScanPage({super.key});
  @override
  State<FacilityQrScanPage> createState() => _FacilityQrScanPageState();
}

class _FacilityQrScanPageState extends State<FacilityQrScanPage> {
  bool scanned = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const PatientText('امسح رمز المنشأة')),
    body: MobileScanner(
      onDetect: (capture) {
        if (scanned || capture.barcodes.isEmpty) return;
        final value = capture.barcodes.first.rawValue;
        if (value == null || !value.startsWith('THERA:')) return;
        scanned = true;
        Navigator.pop(context, value);
      },
    ),
  );
}
