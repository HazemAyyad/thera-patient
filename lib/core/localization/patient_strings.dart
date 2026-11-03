import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PatientLanguage {
  static final locale = ValueNotifier(const Locale('ar'));
  static Future<void> restore() async {
    final saved = await const FlutterSecureStorage().read(key: 'thera_locale');
    locale.value = Locale(saved == 'en' ? 'en' : 'ar');
  }

  static Future<void> toggle() async {
    locale.value = Locale(locale.value.languageCode == 'ar' ? 'en' : 'ar');
    await const FlutterSecureStorage().write(
      key: 'thera_locale',
      value: locale.value.languageCode,
    );
  }
}

const patientEnglish = {
  'أدويتي والتذكيرات': 'My medication and reminders',
  'أمان الحساب': 'Account security',
  'أنثى': 'Female',
  'أنقذ حياتي — الملخص الصحي': 'Emergency health summary',
  'أوافق على إنشاء الحساب ومعالجة بياناتي لتقديم الخدمة الطبية':
      'I agree to create an account and process my data to provide medical services.',
  'إرسال الطلب': 'Send request',
  'إرسال للمراجعة': 'Submit for review',
  'إضافة تذكير شخصي': 'Add personal reminder',
  'إضافة تذكير لهذه الوصفة': 'Add reminder for this prescription',
  'إعادة الجدولة': 'Reschedule',
  'إغلاق': 'Close',
  'إلغاء': 'Cancel',
  'إلغاء الموعد': 'Cancel appointment',
  'إنشاء الحساب': 'Create account',
  'إنشاء حساب المريض': 'Create patient account',
  'إنشاء حساب جديد': 'Create a new account',
  'إنهاء الجلسة': 'End session',
  'إيقاف إشعارات الهاتف': 'Disable push notifications',
  'إيقاف التذكيرات على هذا الجهاز': 'Disable reminders on this device',
  'ابحث باسم الطبيب أو الخدمة': 'Search by doctor or service',
  'اختر المستفيد النشط': 'Choose the active patient',
  'اختر الوقت المتاح': 'Choose an available time',
  'اختر ملفًا متاح الحجم لا يتجاوز 5 MB': 'Choose a readable file up to 5 MB',
  'اختيار إثبات الولاية': 'Choose guardianship evidence',
  'اختيار الطبيب يمنحه قراءة سجلك السابق. تستطيع سحب الموافقة فورًا.':
      'Selecting a doctor permits reading your previous record. You can revoke consent immediately.',
  'اختيار الموعد': 'Choose appointment',
  'اختيار الوقت': 'Choose time',
  'اختيار الوقت الجديد': 'Choose a new time',
  'استعادة الدخول': 'Recover access',
  'اسم التذكير': 'Reminder name',
  'اسم القاصر': 'Child name',
  'افتح حساب THERA المحفوظ': 'Unlock your saved THERA session',
  'الأدوية الشخصية': 'Self reported medication',
  'الأطباء والحجز والمواعيد': 'Doctors and appointments',
  'الأطباء والحجز ومواعيدي': 'Doctors, booking and my appointments',
  'الأطباء والخدمات': 'Doctors and services',
  'الإشعارات': 'Notifications',
  'الاسم': 'Name',
  'البريد الإلكتروني': 'Email',
  'التاريخ العائلي': 'Family medical history',
  'التالي': 'Next',
  'التحقق من محاولة الدفع السابقة': 'Check the previous payment attempt',
  'التخصص': 'Specialty',
  'التذكير لا يعدل الوصفة أو الجرعة المعتمدة.':
      'A reminder does not change the approved prescription or dose.',
  'التذكيرات تقريبية حسب سماح النظام. عند انتهاء التفويض، افتح التطبيق لمزامنة صلاحية التذكيرات.':
      'Reminder delivery depends on the operating system. Open the app after delegation ends to synchronize access.',
  'التقييم يخضع للمراجعة قبل النشر. تجنب ذكر بياناتك الطبية الخاصة.':
      'Reviews are moderated before publication. Avoid sharing private medical information.',
  'الجنس': 'Gender',
  'الجهاز لا يدعم فتح الحساب الآمن.':
      'This device does not support secure unlock.',
  'الحساسيات التي أدخلتها بنفسك': 'Self reported allergies',
  'الزيارات والمستندات المعتمدة': 'Visits and approved documents',
  'السابق': 'Previous',
  'السبب': 'Reason',
  'السجل الصحي والمستندات': 'Health record and documents',
  'العلاقة': 'Relationship',
  'العنوان': 'Address',
  'المدينة': 'City',
  'المدينة والتخصص والمفضلة': 'City, specialty and favorites',
  'المعلومات الشخصية والصحية': 'Personal and health information',
  'المفضلة': 'Favorites',
  'المفضلة فقط': 'Favorites only',
  'الموافقة تتيح إدارة الملف والحجز وقراءة السجل ومشاركته لمدة 30 يومًا، مع إمكانية السحب.':
      'Consent allows managing the profile, appointments, record access and sharing for 30 days. It can be revoked.',
  'الموافقة مسحوبة': 'Consent revoked',
  'الهاتف بصيغته الدولية +970...': 'Phone in international format +970...',
  'الهاتف موثّق': 'Phone verified',
  'الوصفات المعتمدة': 'Approved prescriptions',
  'الوصول إلى السجل والحجز والمشاركة لا يتاح قبل اعتماد التفويض، ويمكن سحبه.':
      'Record access, appointments and sharing require approved delegation. Access can be revoked.',
  'امسح رمز المنشأة': 'Scan the facility code',
  'انتهت مهلة الدفع': 'Payment hold expired',
  'بانتظار الدفع': 'Awaiting payment',
  'بانتظار الموافقة': 'Awaiting approval',
  'بدون مقدم': 'No deposit',
  'بصمة أو قفل الجهاز؛ لا يثبت هوية فرد آخر.':
      'Biometric or device lock; this does not verify another patient’s identity.',
  'بيانات أدخلها المريض أو المفوض، وتحتاج تأكيدًا طبيًا.':
      'Self reported information entered by the patient or delegate. Medical confirmation is required.',
  'تأكيد الإلغاء': 'Confirm cancellation',
  'تأكيد المستفيد والحجز': 'Confirm patient and appointment',
  'تأكيد تفعيل فتح THERA على هذا الجهاز':
      'Confirm enabling secure THERA unlock on this device',
  'تأكيد كلمة المرور الجديدة': 'Confirm new password',
  'تاريخ الميلاد YYYY-MM-DD': 'Date of birth YYYY-MM-DD',
  'تجربة دفع فاشل': 'Simulate failed payment',
  'تجربة دفع ناجح': 'Simulate successful payment',
  'تجربة نتيجة غير معروفة': 'Simulate unknown payment result',
  'تحديث': 'Refresh',
  'تحديث حالة الموعد': 'Refresh appointment status',
  'تحديث على الموعد': 'Appointment update',
  'تسجيل الخروج': 'Sign out',
  'تسجيل الدخول': 'Sign in',
  'تسجيل الوصول بالرمز المطبوع': 'Check in using the printed code',
  'تصفية الأطباء': 'Filter doctors',
  'تطبيق': 'Apply',
  'تعليق اختياري': 'Optional comment',
  'تغيير': 'Change',
  'تغيير كلمة المرور': 'Change password',
  'تفاصيل الموعد': 'Appointment details',
  'تفعيل إشعارات الهاتف': 'Enable push notifications',
  'تفعيل تذكيرات هذا الجهاز': 'Enable reminders on this device',
  'تفويض بالغ — موافقة صاحب الملف':
      'Adult delegation — approved by the patient',
  'تقييم الزيارة': 'Review visit',
  'تقييم زيارة مكتملة': 'Review a completed visit',
  'تم استدعاؤك': 'You have been called',
  'تم تغيير كلمة المرور وإغلاق الجلسات الأخرى.':
      'Password changed and other sessions ended.',
  'تنزيل المستند': 'Download document',
  'توثيق الهاتف': 'Verify phone',
  'توجد نسخة مصححة لاحقة لهذا المستند':
      'A later corrected version of this document exists.',
  'جاهز وينتظر': 'Ready and waiting',
  'جلسات الأجهزة': 'Device sessions',
  'جهة اتصال الطوارئ': 'Emergency contact',
  'حسب سياسة الحجز المسجلة': 'According to the saved booking policy',
  'حسب سياسة الطبيب': 'According to the doctor’s policy',
  'حفظ': 'Save',
  'داخل الزيارة': 'In consultation',
  'دخول': 'Sign in',
  'دفع المتبقي كاملًا إذا سمحت السياسة':
      'Pay the full balance when allowed by policy',
  'دفع كامل عند الحجز': 'Full payment on booking',
  'ذكر': 'Male',
  'رجوع': 'Back',
  'رفض': 'Reject',
  'رقم ملف THERA الذي يشاركه صاحبه معك':
      'THERA reference shared by the patient',
  'رمز التحقق': 'Verification code',
  'سحب': 'Revoke',
  'سحب الطلب أو التفويض': 'Withdraw request or delegation',
  'سيعكس المبلغ التجريبي. أي تحصيل حقيقي يعالجه الطبيب وفق السياسة المعتمدة.':
      'The simulated amount will be reversed. Any real collection is handled by the doctor under the agreed policy.',
  'طلب تفويض بالغ': 'Request adult delegation',
  'طلب رمز التحقق': 'Request verification code',
  'طلب ولاية ورعاية': 'Request guardianship',
  'طلبات التفويض': 'Delegation requests',
  'غير محدد': 'Unspecified',
  'غير مدفوع': 'Unpaid',
  'غير مسجلة': 'Not recorded',
  'فتح الجلسة المحفوظة بأمان الجهاز':
      'Unlock saved session using device security',
  'فصيلة الدم التي أدخلتها بنفسك': 'Self reported blood group',
  'كل التخصصات': 'All specialties',
  'كل المدن': 'All cities',
  'كلمة المرور': 'Password',
  'كلمة المرور الجديدة': 'New password',
  'كلمة المرور الحالية': 'Current password',
  'لا توجد أوقات متاحة': 'No available times',
  'لا توجد إشعارات بعد': 'No notifications yet',
  'لا توجد خدمات متاحة مطابقة للبحث': 'No available services match your search',
  'لا توجد طلبات': 'No requests',
  'لا توجد مستندات معتمدة أو زيارات مغلقة بعد':
      'No approved documents or closed visits yet',
  'لا توجد مواعيد بعد': 'No appointments yet',
  'لا يوجد وقت متاح في هذا اليوم': 'No available times on this day',
  'لدي حساب': 'I have an account',
  'لم يحضر': 'Did not attend',
  'لم يصل': 'Not arrived',
  'مؤكد': 'Confirmed',
  'متابعة': 'Continue',
  'مدفوع': 'Paid',
  'مدفوع جزئيًا': 'Partially paid',
  'مرفوض': 'Rejected',
  'مستند طبي متاح': 'Medical document available',
  'مسحوب': 'Revoked',
  'مشاركة السجل الكامل 30 يومًا': 'Share full record for 30 days',
  'مشاركة السجل مع طبيب': 'Share record with a doctor',
  'مشاركة المستند': 'Share document',
  'مغلق': 'Closed',
  'مكتمل': 'Completed',
  'ملغى': 'Cancelled',
  'ملف تحت رعايتي': 'Patient under my care',
  'ملفي الشخصي': 'My profile',
  'ملفي والأسرة': 'My profile and family',
  'ملفي والأسرة والسجل الصحي': 'My profile, family and health record',
  'مواعيدي': 'My appointments',
  'موافق عليه': 'Approved',
  'موافقة لمدة 30 يومًا': 'Approve for 30 days',
  'موعد ودفع تجريبيان — لا يوجد تحصيل مالي حقيقي':
      'Simulated appointment and payment — no real funds collected',
  'نسيت كلمة المرور': 'Forgot password',
  'نوع طلب الرعاية': 'Care request type',
  'هذه الشاشة ملخص داخل الحساب ولا ترسل بلاغ إسعاف.':
      'This is an account health summary. It does not contact emergency services.',
  'وثّق الهاتف لتفعيل الحجز': 'Verify your phone to enable booking',
  'ولاية قاصر — اعتماد إثبات من الإدارة':
      'Child guardianship — evidence reviewed by administration',
  'ينتظر التحصيل': 'Waiting for collection',
  '— تجريبي': '— Simulated',
  'المستفيد': 'Patient',
  'مرحبًا': 'Welcome',
  'رقم ملف THERA': 'THERA reference',
  'رمز التطوير': 'Development code',
  'الحجز': 'Booking',
  'سجل': 'Record',
  'أدوية وتذكيرات': 'Medication and reminders',
  'انتهاء الجلسة': 'Session expiry',
  'حتى': 'Until',
  'مقدم الطلب': 'Requested by',
  'الحالة': 'Status',
  'الموافقة حتى': 'Consent until',
  'التقييم': 'Rating',
  'الإصدار': 'Version',
  'حالة الموعد': 'Appointment status',
  'حالة الدفع': 'Payment status',
  'الوصول والدور': 'Check-in and queue',
  'عدد المنتظرين قبلك': 'People ahead of you',
  'القيمة': 'Total',
  'المطلوب عند الحجز': 'Required at booking',
  'المدفوع': 'Paid',
  'المتبقي': 'Remaining',
  'مهلة التأكيد': 'Confirmation deadline',
  'فصيلة الدم': 'Blood group',
  'الحساسيات': 'Allergies',
  'مقدم': 'Deposit',
  'دقيقة': 'minutes',
  'الملخص الصحي —': 'Health summary —',
};

String patientTranslate(String text) {
  final exact = patientEnglish[text];
  if (exact != null) return exact;
  return text
      .split('\n')
      .map((line) {
        if (patientEnglish.containsKey(line)) return patientEnglish[line]!;
        final colon = line.indexOf(':');
        if (colon > 0) {
          final label = patientEnglish[line.substring(0, colon)];
          if (label != null) {
            return '$label: ${patientEnglish[line.substring(colon + 1).trim()] ?? line.substring(colon + 1).trim()}';
          }
        }
        for (final prefix in [
          'مرحبًا',
          'الحجز',
          'سجل',
          'أدوية وتذكيرات',
          'الموافقة حتى',
          'الملخص الصحي —',
          'الإصدار',
          'حتى',
          'مقدم',
        ]) {
          if (line.startsWith('$prefix ')) {
            return '${patientEnglish[prefix]} ${line.substring(prefix.length + 1)}';
          }
        }
        return line;
      })
      .join('\n');
}

extension PatientStringTranslation on String {
  String tr(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'en'
      ? patientTranslate(this)
      : this;
}

class PatientText extends StatelessWidget {
  const PatientText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  @override
  Widget build(BuildContext context) => Text(
    data.tr(context),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}
