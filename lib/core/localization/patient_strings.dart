import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PatientLanguage {
  static final locale = ValueNotifier(const Locale('ar'));
  static Future<void> restore() async {
    final saved = await const FlutterSecureStorage().read(key: 'thera_locale');
    locale.value = Locale(saved == 'en' ? 'en' : 'ar');
  }

  static Future<void> toggle() async {
    await select(locale.value.languageCode == 'ar' ? 'en' : 'ar');
  }

  static Future<void> select(String languageCode) async {
    final next = Locale(languageCode == 'en' ? 'en' : 'ar');
    await const FlutterSecureStorage().write(
      key: 'thera_locale',
      value: next.languageCode,
    );
    locale.value = next;
  }
}

const patientEnglish = {
  'المبلغ': 'Amount',
  'متابعة الاسترداد': 'Track refund',
  'تم إرسال طلب الاسترداد للمراجعة': 'Refund request submitted for review',
  'استرداد تجريبي؛ لا يمثل تحويل أموال حقيقيًا.':
      'Test refund; no real money is transferred.',
  'تراجع إدارة ثيرا الطلب وفق سياسة الإلغاء. اعتماد الطلب لا يعني تحويل المبلغ؛ يظهر إثبات التحويل بعد توثيقه.':
      'THERA reviews the request under the cancellation policy. Approval does not mean money has been transferred; evidence appears after the transfer is recorded.',
  'لا توجد حوالة معتمدة برصيد متاح للاسترداد لهذا الموعد.':
      'No approved transfer has an available refundable balance for this appointment.',
  'سبب طلب الاسترداد': 'Refund request reason',
  'رقم الحوالة': 'Transfer number',
  'الرصيد المتاح للمراجعة': 'Balance available for review',
  'طلب استرداد': 'Request refund',
  'إعادة إرسال نفس الطلب': 'Retry the same request',
  'طلب الاسترداد': 'Refund request',
  'قيد المراجعة': 'Under review',
  'معتمد بانتظار التحويل': 'Approved, awaiting transfer',
  'تم الاسترداد': 'Refund completed',
  'سبب الطلب': 'Request reason',
  'سبب القرار': 'Decision reason',
  'مرجع الاسترداد': 'Refund reference',
  'وقت توثيق التحويل': 'Transfer recorded at',
  'تنزيل إثبات الاسترداد': 'Download refund evidence',
  'المسترد': 'Refunded',
  'تابع قرار الإدارة ومبلغ الاسترداد وإثبات التحويل من صفحة متابعة الاسترداد.':
      'Track the decision, refunded amount and transfer evidence on the refund page.',
  'الدفع التجريبي لا يمثل تحصيلًا حقيقيًا. الاسترداد التجريبي يخضع لمراجعة الإدارة.':
      'This test payment is not a real collection. Test refunds require administration review.',

  'الرصيد المحفوظ': 'Retained balance',
  'الموعد ملغى والدفعة محفوظة للمراجعة المالية. تواصل مع إدارة ثيرا لمتابعتها؛ لم يُنفذ استرداد مالي.':
      'The appointment is cancelled and the payment is retained for financial review. Contact THERA administration to follow up; no refund has been issued.',
  'إرفاق حوالة الدفع': 'Attach bank transfer proof',
  'متابعة مراجعة الحوالة': 'Track transfer review',
  'الحوالة قيد المراجعة': 'Transfer under review',
  'مهلة إرفاق الحوالة': 'Proof submission deadline',
  'صورة الطبيب': 'Doctor photo',
  'صورة الطبيب غير متاحة': 'Doctor photo unavailable',
  'إضافة للمفضلة': 'Add to favorites',
  'إزالة من المفضلة': 'Remove from favorites',
  'مراجعة': 'reviews',
  'البنك': 'Bank',
  'صاحب الحساب': 'Account holder',
  'رقم الحساب': 'Account number',
  'التحويل إلى حساب ثيرا': 'Transfer to the THERA account',
  'بيانات حساب افتراضية للاختبار فقط — لا تحوّل أموالًا حقيقية.':
      'Sample account details for testing only. Do not transfer real money.',
  'بيانات التحويل غير متاحة حاليًا. تواصل مع دعم ثيرا قبل تحويل أي مبلغ.':
      'Transfer details are currently unavailable. Contact THERA support before sending money.',
  'حوّل المبلغ المطلوب إلى حساب ثيرا، ثم أرفق الحوالة. تؤكد إدارة ثيرا الدفعة بعد مراجعتها.':
      'Transfer the required amount to THERA, then attach your proof. THERA administration will review and confirm the payment.',
  'إرفاق الحوالة': 'Attach transfer proof',
  'تغيير المرفق': 'Change attachment',
  'JPG / PNG / PDF · حتى 5 MB': 'JPG / PNG / PDF · up to 5 MB',
  'رقم مرجع الحوالة · اختياري': 'Transfer reference · optional',
  'إرسال الحوالة للمراجعة': 'Submit transfer for review',
  'إعادة التحقق من إرسال الحوالة': 'Retry transfer submission',
  'أرفق صورة الحوالة أو ملف PDF أولًا': 'Attach a transfer image or PDF first',
  'اختر صورة أو PDF بحجم لا يتجاوز 5 MB': 'Choose an image or PDF up to 5 MB',
  'تم إرسال الحوالة للمراجعة': 'Transfer submitted for review',
  'الحوالة بانتظار مراجعة إدارة ثيرا': 'Awaiting THERA transfer review',
  'تم استلام المرفق. رفع الحوالة لا يؤكد الدفع أو الموعد قبل اعتماد إدارة ثيرا.':
      'Attachment received. Payment and booking remain unconfirmed until THERA administration approves the transfer.',
  'لم تُعتمد الحوالة': 'Transfer not approved',
  'إرفاق حوالة أخرى': 'Attach a corrected transfer',
  'تم اعتماد الحوالة': 'Transfer approved',
  'مراجعة الحوالة': 'Transfer review',
  'الاحتفاظ بالموعد': 'Keep appointment',
  'ألغى الموعد': 'Cancelled by',
  'أماكن العمل': 'Practice locations',
  'أنت': 'You',
  'إتمام الدفع': 'Complete payment',
  'إرسال التقييم': 'Submit review',
  'إعادة المحاولة': 'Try again',
  'إيصال الدفعة': 'Payment receipt',
  'إيصال عرض لدفعة تجريبية، وليس إيصال تحصيل مالي حقيقي.':
      'Preview receipt for a test payment. No money was collected.',
  'اختار المركز': 'Choose a facility',
  'اختر وقتًا متاحًا أولًا': 'Choose an available time first',
  'اختيار الخدمة': 'Choose a service',
  'اختيار المركز': 'Select facility',
  'اختيار المركز والحجز': 'Choose facility and book',
  'اختيار تاريخ آخر': 'Choose another date',
  'اختيار وقت ثاني': 'Choose another time',
  'الأوقات المتاحة': 'Available times',
  'التحقق من الحالة': 'Check status',
  'التحقق من الدفع': 'Check payment',
  'التحقق من محاولة الحجز السابقة': 'Check previous booking attempt',
  'الخدمات في هذا المركز': 'Services at this facility',
  'الخدمة والمستفيد': 'Service and patient',
  'الدفع': 'Payment',
  'الدفع بانتظار التحقق': 'Payment verification pending',
  'السعر': 'Price',
  'العودة للموعد': 'Back to appointment',
  'العودة لمواعيدي': 'Back to my appointments',
  'المبلغ المدفوع': 'Amount paid',
  'المبلغ المطلوب الآن': 'Amount due now',
  'المتابعة للدفع': 'Continue to payment',
  'المدة': 'Duration',
  'المركز': 'Facility',
  'الموعد الجديد': 'New appointment',
  'الموعد السابق': 'Previous appointment',
  'الموعد غير متاح': 'Time no longer available',
  'الوصول والانتظار': 'Check-in and queue',
  'امسح الرمز المطبوع داخل المنشأة لتسجيل وصولك.':
      'Scan the code displayed at the facility to check in.',
  'بعد الزيارة': 'After the visit',
  'بوابة الدفع الحقيقي غير مفعلة.': 'Online payment is not enabled.',
  'تأكيد الموعد': 'Confirm appointment',
  'تأكيد الموعد الجديد': 'Confirm new appointment',
  'تحديث الحالة': 'Refresh status',
  'تحقق من محاولة الحجز السابقة أولًا':
      'Check the previous booking attempt first',
  'تسجيل الوصول': 'Check in',
  'تسجيل الوصول متاح خلال يوم الموعد فقط.':
      'Check-in is available on the appointment day.',
  'تصفية': 'Filters',
  'تعذّر الدفع': 'Payment failed',
  'تعذّر فتح الكاميرا. تحقق من الإذن أو اطلب من الاستقبال تسجيل وصولك.':
      'Could not open the camera. Check camera permission or ask reception to check you in.',
  'تغيير المركز': 'Change facility',
  'تفاصيل الإلغاء': 'Cancellation details',
  'تفاصيل تغيير الموعد': 'Schedule change details',
  'تم تأكيد موعدك': 'Your appointment is confirmed',
  'تُطبق سياسة الإلغاء المعتمدة لهذا الحجز؛ الإلغاء لا يَعِد باسترداد آلي.':
      'The cancellation policy for this booking applies. Refunds are not automatic.',
  'حجز موعد جديد': 'Book a new appointment',
  'دفع فاشل': 'Failed payment',
  'دفع ناجح': 'Successful payment',
  'رقم الموعد': 'Appointment number',
  'رمز غير صالح. امسح رمز THERA الخاص بالمنشأة.':
      'Invalid code. Scan the facility THERA code.',
  'سبب الإلغاء': 'Cancellation reason',
  'سبب التعديل': 'Reason for change',
  'سعر الخدمة ومدتها والأوقات بتختلف حسب المكان.':
      'Service price, duration and availability vary by facility.',
  'سيُعكس الدفع التجريبي بعد الإلغاء. لا يوجد تحصيل حقيقي.':
      'The test payment will be reversed on cancellation. No money was collected.',
  'شارك تجربتك · اختياري': 'Share your experience · optional',
  'عدّل الموعد': 'Changed by',
  'عرض إيصال الدفعة': 'View payment receipt',
  'عرض الملف والخدمات': 'View profile and services',
  'عرض الموعد': 'View appointment',
  'عرض النتائج': 'Show results',
  'عرض ملخص الزيارة': 'View visit summary',
  'عن الطبيب': 'About the doctor',
  'عند تعذر الكاميرا، اطلب من الاستقبال تسجيل وصولك.':
      'If the camera is unavailable, ask reception to check you in.',
  'قبل الزيارة': 'Before the visit',
  'قيمة الخدمة': 'Service total',
  'كيف كانت زيارتك؟': 'How was your visit?',
  'لا توجد محاولة دفع معلّقة. يمكنك المتابعة للدفع.':
      'No payment is pending. You can proceed to payment.',
  'ما فيه أوقات متاحة في هذا اليوم. اختار يوم ثاني.':
      'No times are available on this day. Choose another day.',
  'متابعة الدور': 'Follow queue',
  'محاكاة الدفع': 'Simulate payment',
  'محاكاة تطويرية فقط — لا يوجد تحصيل مالي حقيقي.':
      'Development simulation only. No money is collected.',
  'محاولة الدفع السابقة بانتظار التحقق.':
      'Your previous payment is awaiting verification.',
  'مراجعة الحجز': 'Review booking',
  'مسح رمز المنشأة': 'Scan facility code',
  'ملف الطبيب': 'Doctor profile',
  'موعد دفع المتبقي': 'Remaining payment due',
  'نتيجة المحاكاة': 'Simulation result',
  'نتيجة قيد التحقق': 'Pending verification',
  'نجاح الحجز': 'Booking successful',
  'هذا الوقت لم يعد متاحًا': 'This time is no longer available',
  'يعرض الدور عدد المنتظرين فقط، دون أسماء أو بيانات مرضى آخرين.':
      'The queue shows the number waiting, without other patients’ personal information.',
  'يُراجع تقييمك قبل ظهوره للآخرين.':
      'Your review is moderated before publication.',
  'حجز من التطبيق': 'Booked in the app',
  'تغيّر الموعد': 'Rescheduled',
  'ما فيه مواعيد بهالقائمة.': 'There are no appointments in this list.',
  'لم يعد المستفيد السابق متاحًا. اختر المستفيد وحاول مجددًا.':
      'The previous patient is no longer accessible. Choose a patient and try again.',
  'الشروط والخصوصية': 'Terms & privacy',
  'المساعدة': 'Help',
  'تبديل المستفيد': 'Switch patient',
  'تعذّر إتمام العملية': 'Unable to complete the operation',
  'الحد الأقصى 100 حرف': 'Maximum 100 characters',
  'غير محددة': 'Unspecified',
  'أعزب/عزباء': 'Single',
  'متزوج/ة': 'Married',
  'أخرى': 'Other',
  'تم تغيير لغة التطبيق': 'App language changed',
  'تعذّر حفظ لغة التطبيق': 'Could not save the app language',
  'سيحتاج هذا الجهاز إلى تسجيل الدخول مجددًا.':
      'This device will need to sign in again.',
  'هذا الجهاز': 'This device',
  'آخر استخدام': 'Last used',
  'الجلسة الحالية': 'Current session',
  'لا توجد جلسات': 'No sessions',
  'ستظهر جلسات أجهزتك هنا.': 'Your device sessions will appear here.',
  'إنهاء الجلسة يتطلب تسجيل الدخول على ذلك الجهاز مجددًا.':
      'Ending a session requires signing in again on that device.',
  'النص المعتمد ورقم نسخته وتاريخ سريانه غير متاحين حاليًا.':
      'The approved text, version and effective date are currently unavailable.',
  'شروط الاستخدام': 'Terms of use',
  'التعامل مع البيانات': 'Data handling',
  'ستظهر تفاصيل الاستخدام والاحتفاظ وحقوقك عند نشر السياسة المعتمدة.':
      'Use, retention and rights details will appear when the approved policy is published.',
  'إدارة موافقاتي': 'Manage my consents',
  'كيف نساعدك؟': 'How can we help?',
  'متابعة موعد أو تغيير حجز': 'View or change a booking',
  'التحقق من نتيجة الدفع': 'Check a payment result',
  'الوصول لملف فرد من الأسرة': 'Access a family profile',
  'الحساب والأمان': 'Account & security',
  'تظهر بيانات التواصل مع الدعم بعد اعتماد القناة.':
      'Support contact details will appear once the channel is approved.',
  'لا توجد طلبات تفويض': 'No delegation requests',
  'أضف فردًا أو أرسل طلب رعاية لتتابع حالته هنا.':
      'Add a person or submit a care request to follow its status here.',
  'إضافة فرد أو طلب تفويض': 'Add a person or request access',
  'عرض التفويض': 'View delegation',
  'طلب رعاية أو تفويض': 'Request care or delegation',
  'إرسال طلب الرعاية': 'Submit care request',
  'نوع الطلب': 'Request type',
  'ولاية قاصر': 'Guardian of a minor',
  'تفويض بالغ': 'Adult delegation',
  'اختر إثبات الولاية قبل الإرسال':
      'Choose guardianship proof before submitting',
  'هذا الحقل مطلوب': 'This field is required',
  'القيمة أطول من الحد المسموح': 'This value exceeds the allowed length',
  'صلة العلاقة': 'Relationship',
  'يُفعّل الوصول بعد اعتماد الإثبات أو موافقة صاحب الملف.':
      'Access starts after proof approval or the patient’s consent.',
  'تفاصيل التفويض': 'Delegation details',
  'الفرد': 'Person',
  'النوع': 'Type',
  'الصلاحية': 'Validity',
  'حسب قرار الاعتماد': 'As approved',
  'ملاحظات المراجعة': 'Review notes',
  'سحب التفويض يمنع الوصول اللاحق ويحفظ أثر الإجراءات السابقة.':
      'Revocation stops future access while preserving previous activity.',
  'سحب التفويض': 'Revoke delegation',
  'هل تريد تأكيد هذا الإجراء؟': 'Confirm this action?',
  'العودة للعائلة': 'Back to family',
  'لا توجد ملفات متاحة': 'No profiles available',
  'الملفات المعتمدة تظهر هنا بعد الموافقة.':
      'Approved profiles will appear here after consent.',
  'سيُمنع الطبيب من الوصول اللاحق إلى سجلك السابق.':
      'The doctor will no longer be able to access your prior record.',
  'اختيار الطبيب يمنحه قراءة سجلك السابق كاملًا لمدة 30 يومًا. تستطيع سحب الموافقة فورًا.':
      'This doctor can read your full prior record for 30 days. You may revoke access at any time.',
  'منح الموافقة': 'Grant consent',
  'سحب الموافقة': 'Revoke consent',
  'النطاق': 'Scope',
  'السجل السابق كاملًا': 'Full prior record',
  'مشاركة مفعّلة': 'Access active',
  'منتهية الصلاحية': 'Expired',
  'منتهي الصلاحية': 'Expired',
  'لا توجد مشاركات للسجل': 'No record access granted',
  'يمكنك منح طبيب صلاحية قراءة سجلك السابق ثم سحبها.':
      'You can grant a doctor access to your prior record and revoke it.',
  'قراءة سجلك السابق تتطلب موافقتك. يمكنك سحبها.':
      'Reading your prior record requires your consent, which you can revoke.',
  'العودة للسجل': 'Back to record',
  'اختيار الطبيب': 'Choose a doctor',
  'البحث عن طبيب': 'Search for a doctor',
  'لا يوجد أطباء مطابقون': 'No matching doctors',
  'جرّب البحث باسم آخر.': 'Try searching for another name.',
  'لا توجد مواعيد سابقة': 'No past appointments',
  'لا توجد مواعيد قادمة': 'No upcoming appointments',
  'مواعيد المستفيد المحدد تظهر هنا.':
      'Appointments for the selected patient appear here.',
  'القادمة': 'Upcoming',
  'السابقة': 'Past',
  'الخدمة': 'Service',
  'المنشأة': 'Facility',
  'الموعد': 'Appointment',
  'لم تكتمل عملية الدفع. يمكنك المحاولة مجددًا.':
      'Payment did not complete. You may try again.',
  'نتيجة الدفع قيد التحقق. تحقق من المحاولة السابقة قبل تكرار الدفع.':
      'The payment result is being verified. Check the previous attempt before paying again.',
  'أدخل سبب الإلغاء': 'Enter a cancellation reason',
  'تجريبي': 'Test',
  'عرض ملف الطبيب': 'View doctor profile',
  'ما في عناصر بالمفضلة': 'No favorites yet',
  'اضغط على القلب في ملف الطبيب لحفظه هون.':
      'Tap the heart on a doctor’s profile to save it here.',
  'تصفّح الأطباء': 'Browse doctors',
  'مركز الإشعارات': 'Notifications',
  'تم تفعيل الإشعارات': 'Notifications enabled',
  'تم إيقاف الإشعارات': 'Notifications disabled',
  'تحديثات مواعيدك ومستنداتك ستظهر هنا.':
      'Updates to your appointments and documents will appear here.',
  'عند فتح الإشعار، يتحقق التطبيق من المستفيد والصلاحية.':
      'Opening a notification checks patient identity and access.',
  'المستندات المتاحة لهذا المستفيد ستظهر هنا.':
      'Available documents for this patient will appear here.',
  'الطبيب': 'Doctor',
  'التاريخ': 'Date',
  'إظهار كلمة المرور': 'Show password',
  'إخفاء كلمة المرور': 'Hide password',
  'معتمد': 'Approved',
  'بانتظار المراجعة': 'Awaiting review',
  'البلدة': 'Town',
  'لغة التطبيق': 'App language',
  'الأجهزة والجلسات': 'Devices & sessions',
  'تم حذف التذكير': 'Reminder deleted',
  'تم إنشاء الحساب': 'Account created',
  'تم إرسال طلب التفويض': 'Family access request submitted',
  'تم تحديث طلب التفويض': 'Family access request updated',
  'تم سحب موافقة مشاركة السجل': 'Record access revoked',
  'تم تحديث مشاركة السجل': 'Record access updated',
  'تم إنشاء الحجز': 'Booking created',
  'تمت محاكاة الدفع بنجاح': 'Test payment simulation succeeded',
  'تم إرسال التقييم للمراجعة': 'Review submitted for moderation',
  'تم تسجيل الوصول': 'Arrival recorded',
  'تم إلغاء الموعد': 'Appointment cancelled',
  'تم تحديث الموعد': 'Appointment updated',
  'تمت الإضافة إلى المفضلة': 'Added to favorites',
  'تمت الإزالة من المفضلة': 'Removed from favorites',
  'تم إنهاء الجلسة': 'Session ended',
  'تم حفظ التذكير': 'Reminder saved',
  'تم توثيق رقم الهاتف': 'Phone number verified',
  'تم تفعيل الفتح بالبصمة': 'Biometric unlock enabled',
  'تم إيقاف الفتح بالبصمة': 'Biometric unlock disabled',
  'تم التحقق بالبصمة': 'Biometric authentication confirmed',
  'تم التحقق ببصمة الوجه': 'Face authentication confirmed',
  'تم بنجاح': 'Success',
  'هذه بيانات تدخلها أنت، وليست تشخيصًا طبيًا معتمدًا.':
      'These details are entered by you and are not a clinician-confirmed diagnosis.',
  'غير معروفة': 'Unknown',
  'حفظ المعلومات': 'Save information',
  'هذا الحقل يجب ألا يتجاوز 2000 حرف':
      'This field must not exceed 2000 characters',
  'هاتف بديل · اختياري': 'Alternative phone · optional',
  'اختيار تاريخ الميلاد': 'Choose birth date',
  'أدخل تاريخًا صالحًا بصيغة YYYY-MM-DD':
      'Enter a valid date in YYYY-MM-DD format',
  'تاريخ الميلاد لا يمكن أن يكون في المستقبل':
      'Birth date cannot be in the future',
  'الاسم يجب ألا يتجاوز 150 حرفًا': 'Name must not exceed 150 characters',
  'العنوان يجب ألا يتجاوز 500 حرف': 'Address must not exceed 500 characters',
  'أدخل رقم الهاتف مع رمز الدولة، مثل +970599123456':
      'Enter the phone number with country code, such as +970599123456',
  'تم حفظ البيانات': 'Details saved',
  'المعلومات الشخصية': 'Personal details',
  'المعلومات الصحية': 'Health information',
  'العائلة والتفويضات': 'Family & delegations',
  'مشاركة السجل': 'Record access',
  'المعلومات الاجتماعية': 'Social information',
  'الإعدادات والأمان': 'Settings & security',
  'هل تريد تسجيل الخروج من حسابك؟': 'Do you want to sign out of your account?',
  'حجزته من التطبيق': 'Booked in the app',
  'حجزه الطبيب': 'Booked by the doctor',
  'حجزه المركز': 'Booked by the center',
  'أهلًا،': 'Hello,',
  'الموعد القادم': 'Next appointment',
  'كل المواعيد': 'All appointments',
  'ما عندك موعد قادم': 'No upcoming appointment',
  'احجز موعدًا': 'Book a visit',
  'بدك تحجز موعد؟': 'Need an appointment?',
  'الخدمات الصحية': 'Health services',
  'التخصصات': 'Specialties',
  'المراكز والعيادات': 'Centers & clinics',
  'المختبرات': 'Laboratories',
  'الأشعة': 'Imaging',
  'الصيدليات': 'Pharmacies',
  'سجلي الصحي': 'Health record',
  'طلباتي': 'My requests',
  'الفحوصات والصيدلية': 'Examinations and pharmacy',
  'متابعة الأدوية والتذكيرات': 'Medicine tracking and reminders',
  'نصيحة اليوم': 'Today’s health article',
  'اختيار المستفيد': 'Choose patient',
  'لمن الرعاية اليوم؟': 'Who is this care for?',
  'كل ملف له مواعيده وسجله الخاص.':
      'Each profile has separate appointments and records.',
  'لا توجد خدمات متاحة حاليًا': 'No services are currently available',
  'تظهر الخدمات هنا عند توفرها.': 'Services will appear here when available.',
  'لا يوجد محتوى صحي منشور حاليًا': 'No health content is currently available',
  'هذه الخدمة غير متاحة حاليًا': 'This service is currently unavailable',
  'سيظهر المحتوى هنا بعد نشره.': 'Content will appear here once published.',
  'يمكنك مراجعة الطلبات والنتائج والوصفات المتاحة في سجلك الصحي.':
      'You can review available orders, results, and prescriptions in your health record.',
  'فتح السجل الصحي': 'Open health record',
  'الرئيسية': 'Home',
  'البحث': 'Search',
  'حسابي': 'Account',
  'الدخول بالبصمة': 'Sign in with biometrics',
  'سجّل الدخول بكلمة المرور ثم فعّل البصمة من أمان الحساب على جهازك.':
      'Sign in with your password, then enable biometrics in Account security on your device.',
  'فتح الحساب': 'Unlock account',
  'استخدام كلمة المرور': 'Use password',
  'كلمة مرور جديدة': 'Choose a new password',
  'تأكيد كلمة المرور': 'Confirm password',
  'تم تغيير كلمة المرور': 'Password changed',
  'بعد التغيير، سجّل الدخول مجددًا على أجهزتك.':
      'Sign in again on your devices after resetting.',
  'سنرسل تعليمات الاستعادة إذا كان البريد مسجّلًا.':
      'If this email is registered, recovery instructions will be sent.',
  'ستُغلق جلسات أجهزتك الأخرى بعد التغيير.':
      'Your other device sessions will be closed.',
  'أدخل رمز الاستعادة وكلمة المرور الجديدة.':
      'Enter your recovery code and new password.',
  'العودة للإعدادات': 'Back to settings',
  'العودة للدخول': 'Back to sign in',
  'رمز الاستعادة': 'Recovery code',
  'أدخل كلمة المرور الحالية': 'Enter your current password',
  'كلمتا المرور غير متطابقتين': 'Passwords do not match',
  'إرسال تعليمات الاستعادة': 'Send recovery instructions',
  'حفظ كلمة المرور': 'Save password',
  'إعادة طلب رمز الاستعادة': 'Request another recovery code',
  'الفتح بالبصمة': 'Biometric unlock',
  'دخول أسهل، لك أنت': 'A simpler way back in',
  'استخدم بصمة جهازك لفتح حسابك.':
      'Use your device biometrics to unlock your account.',
  'لم يتم تأكيد البصمة. يمكنك المحاولة مجددًا أو استخدام كلمة المرور.':
      'Biometrics were not confirmed. Try again or use your password.',
  'تعذّر استخدام البصمة. تأكد من إعدادها على الجهاز وحاول مجددًا.':
      'Biometric authentication failed. Check your device settings and try again.',
  'الفتح بالبصمة مفعّل على هذا الجهاز':
      'Biometric unlock is enabled on this device',
  'البصمة غير متاحة على نسخة المتصفح. استخدم التطبيق على جهاز يدعم البصمة.':
      'Biometrics are not available in the browser. Use the app on a supported device.',
  'لا توجد بصمة جاهزة على هذا الجهاز. أضف بصمة من إعدادات الجهاز ثم حاول مجددًا.':
      'No biometrics are ready on this device. Set them up in device settings and try again.',
  'تحقق مجددًا': 'Check again',
  'إيقاف الفتح بالبصمة': 'Disable biometric unlock',
  'تفعيل البصمة': 'Enable biometrics',
  'إضافة أفراد الأسرة تحتاج تفويضًا مستقلًا.':
      'Family access needs a separate delegation.',
  'وثّق رقم هاتفك': 'Verify your phone',
  'أدخل رمز التحقق الذي يصلك على رقمك.':
      'Enter the verification code sent to your phone.',
  'توثيق الهاتف يتيح لك متابعة الحجز.':
      'Verify your phone to continue booking.',
  'تأكيد الرقم': 'Verify phone',
  'إرسال رمز التحقق': 'Send verification code',
  'أدخل رمز تحقق مكوّنًا من 6 أرقام': 'Enter the 6-digit verification code',
  'كمّل بيانات ملفك': 'Complete your profile',
  'تستطيع تعديل هذه البيانات لاحقًا من حسابك.':
      'You can update these details later from your account.',
  'إكمال لاحقًا': 'Finish later',
  'حفظ والمتابعة': 'Save and continue',
  'لنبدأ ببياناتك': 'Let’s get to know you',
  'تستطيع إكمال بياناتك الصحية لاحقًا.':
      'You can complete your health details later.',
  'الاسم الكامل': 'Full name',
  'رقم الهاتف مع رمز الدولة': 'Phone with country code',
  'كلمة المرور · 10 أحرف على الأقل': 'Password · at least 10 characters',
  'أوافق على شروط الاستخدام والخصوصية':
      'I agree to the terms of use and privacy policy',
  'قراءة الشروط والخصوصية': 'Read terms and privacy policy',
  'يظهر هنا النص القانوني المعتمد ورقم نسخته وتاريخ سريانه.':
      'The approved legal copy, version, and effective date will appear here.',
  'لديك حساب بالفعل؟': 'Already have an account?',
  'رعاية أقرب. صحة أفضل.': 'Connected care. Better health.',
  'تخطّي': 'Skip',
  'ابدأ الآن': 'Get started',
  'احجز موعدك بسهولة': 'Book care with ease',
  'ابحث حسب التخصص، واستعرض الأوقات المتاحة، وتابع تفاصيل موعدك من مكان واحد.':
      'Find a specialty, see available times, and track your appointment in one place.',
  'سجلك الصحي معك': 'Keep your records close',
  'ارجع لزياراتك ووصفاتك، وافتح نتائج الفحوصات بعد نشرها من الجهة.':
      'Revisit appointments and prescriptions, and open results once published.',
  'تابع رعاية عيلتك': 'Care for your family',
  'بدّل بين ملفك والملفات المصرّح لك فيها، وتأكد لمين الموعد أو الفحص قبل المتابعة.':
      'Switch between authorized profiles and confirm who each appointment or test is for.',
  'أهلًا بعودتك': 'Welcome back',
  'ادخل إلى مساحتك الصحية.': 'Sign in to your health space.',
  'ليس لديك حساب؟': 'New to THERA?',
  'سجل الآن': 'Create an account',
  'نسيت كلمة المرور؟': 'Forgot password?',
  'أدخل البريد الإلكتروني': 'Enter your email address',
  'البريد الإلكتروني غير صالح': 'Enter a valid email address',
  'كلمة المرور يجب أن تكون 10 أحرف على الأقل':
      'Password must be at least 10 characters',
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
  'الخدمة الطبية': 'Examination service',
  'الجهة المنفّذة': 'Provider',
  'يؤكّد من الجهة': 'Confirmed by the provider',
  'بعد مراجعة الطلب': 'After request review',
  'متطلبات الخدمة': 'Service requirements',
  'هذا الفحص يتطلب طلبًا طبيًا.': 'This examination requires a medical order.',
  'متابعة الطلب': 'Continue request',
  'إنشاء طلب فحص': 'Create examination request',
  'استكمال الطلب': 'Complete request',
  'إعادة إرسال للمراجعة': 'Resubmit for review',
  'إرسال الطلب للمراجعة': 'Send request for review',
  'يحتاج استكمالًا': 'Needs more information',
  'مصدر الطلب': 'Request source',
  'طلب مباشر': 'Direct request',
  'طلب من داخل THERA': 'THERA examination order',
  'طلب طبي من خارج THERA': 'External medical order',
  'مستند الطلب المرتبط': 'Linked order document',
  'اختر طلبًا طبيًا معتمدًا': 'Select an approved medical order',
  'إرفاق طلب أو مستند': 'Attach an order or document',
  'سيُرسل الطلب والمرفق المحدد إلى الجهة المختارة للمراجعة.':
      'The request and the selected document will be shared with the provider for review.',
  'ملاحظات للجهة · اختياري': 'Notes to the provider · optional',
  'لم تنشر الجهة فحوصات متاحة للطلب بعد.':
      'The provider has not published examinations yet.',
  'يتطلب طلبًا طبيًا': 'Medical order required',
  'طلبات المختبر والأشعة': 'Laboratory and imaging requests',
  'لا توجد طلبات فحص': 'No examination requests',
  'تظهر طلبات المختبر والأشعة التي أرسلتها هنا.':
      'Your submitted laboratory and imaging requests appear here.',
  'متابعة طلب الفحص': 'Track examination request',
  'استكمال البيانات المطلوبة': 'Provide requested information',
  'تحديث حالة الطلب': 'Refresh request status',
  'حالة غير معروفة': 'Unknown status',
  'أرفق الطلب الطبي قبل الإرسال.': 'Attach the medical order before sending.',
  'أضف ملاحظة أو أرفق مستندًا.': 'Add a note or attach a document.',
  'الجهة': 'Provider',
  'الفحص': 'Examination',
  'قيد التنفيذ': 'In progress',
  'مقبول': 'Accepted',
  'خدمات المركز': 'Center services',
  'مراكز الأشعة': 'Imaging centers',
  'ملف المختبر': 'Laboratory profile',
  'ملف مركز الأشعة': 'Imaging center profile',
  'لا توجد جهات متاحة': 'No providers available',
  'تظهر هنا الأقسام النشطة في المراكز المعتمدة.':
      'Active departments from verified centers appear here.',
  'طلبات الفحص والنتائج': 'Examination orders and results',
  'طلبات الطبيب والتقارير المعتمدة': 'Doctor orders and reviewed reports',
  'عرض طلبات الطبيب والنتائج': 'View doctor orders and results',
  'الفحوصات المتاحة': 'Available examinations',
  'هاتف الاستقبال': 'Reception phone',
  'تواصل مع الجهة لتأكيد الفحوصات المتاحة ومتطلبات التحضير.':
      'Contact the provider to confirm available examinations and preparation requirements.',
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
