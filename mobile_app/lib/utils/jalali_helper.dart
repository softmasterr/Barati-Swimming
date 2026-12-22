import 'package:flutter/material.dart';

class JalaliDate {
  final int year;
  final int month;
  final int day;

  const JalaliDate(this.year, this.month, this.day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}/${month.toString().padLeft(2, '0')}/${day.toString().padLeft(2, '0')}';

  String toPersianString() => JalaliHelper.toPersianDigits(toString());
}

class JalaliHelper {
  static const List<String> monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static String toEnglishDigits(String input) {
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String res = input;
    for (int i = 0; i < 10; i++) {
      res = res.replaceAll(persian[i], i.toString());
      res = res.replaceAll(arabic[i], i.toString());
    }
    return res;
  }

  static String toPersianDigits(String input) {
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    String res = input;
    for (int i = 0; i < 10; i++) {
      res = res.replaceAll(i.toString(), persian[i]);
    }
    return res;
  }

  static bool isLeapJalaliYear(int jy) {
    final breaks = [
      -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210, 1635, 2060, 2097,
      2192, 2262, 2324, 2394, 2456, 3178
    ];
    int jp = breaks[0];
    int jump = 0;
    for (int i = 1; i < breaks.length; i++) {
      int jm = breaks[i];
      jump = jm - jp;
      if (jy < jm) break;
      jp = jm;
    }
    int n = jy - jp;
    if (jump - n < 6) n = n - jump + ((jump + 4) ~/ 33) * 33;
    int leap = ((n + 1) % 33) - 1;
    if (leap == -1) leap = 4;
    return leap % 4 == 0;
  }

  static int monthLength(int jy, int jm) {
    if (jm <= 6) return 31;
    if (jm <= 11) return 30;
    return isLeapJalaliYear(jy) ? 30 : 29;
  }

  static JalaliDate fromDateTime(DateTime dt) {
    int gy = dt.year;
    int gm = dt.month;
    int gd = dt.day;

    const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    int gy2 = (gm > 2) ? (gy + 1) : gy;
    int days = 355666 +
        (365 * gy) +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) +
        gd +
        gdm[gm - 1];
    int jy = -1595 + (33 * (days ~/ 12053));
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    int jm;
    int jd;
    if (days < 186) {
      jm = 1 + (days ~/ 31);
      jd = 1 + (days % 31);
    } else {
      jm = 7 + ((days - 186) ~/ 30);
      jd = 1 + ((days - 186) % 30);
    }
    return JalaliDate(jy, jm, jd);
  }

  static DateTime toDateTime(int jy, int jm, int jd) {
    jy += 1595;
    int days = -355668 +
        (365 * jy) +
        ((jy ~/ 33) * 8) +
        (((jy % 33) + 3) ~/ 4) +
        jd +
        ((jm < 7) ? (jm - 1) * 31 : ((jm - 7) * 30) + 186);
    int gy = 400 * (days ~/ 146097);
    days %= 146097;
    if (days > 36524) {
      gy += 100 * (--days ~/ 36524);
      days %= 36524;
      if (days >= 365) days++;
    }
    gy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      gy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    int gd = days + 1;
    final isLeap = ((gy % 4 == 0 && gy % 100 != 0) || (gy % 400 == 0));
    final salA = [0, 31, isLeap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    int gm = 0;
    while (gm < 13 && gd > salA[gm]) {
      gd -= salA[gm];
      gm++;
    }
    return DateTime(gy, gm, gd);
  }

  static JalaliDate? parse(String? str) {
    if (str == null || str.trim().isEmpty) return null;
    final clean = toEnglishDigits(str.trim()).replaceAll('-', '/');
    final parts = clean.split('/');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    final d = int.tryParse(parts[2].trim());
    if (y == null || m == null || d == null) return null;
    if (y < 1300 || y > 1500 || m < 1 || m > 12) return null;
    final maxD = monthLength(y, m);
    if (d < 1 || d > maxD) return null;
    return JalaliDate(y, m, d);
  }

  static DateTime? parseToDateTime(String? str) {
    final j = parse(str);
    if (j == null) return null;
    return toDateTime(j.year, j.month, j.day);
  }

  static String todayString() => fromDateTime(DateTime.now()).toPersianString();

  static String addDaysString(int days) {
    final target = DateTime.now().add(Duration(days: days));
    return fromDateTime(target).toPersianString();
  }

  static String addMonthsString(int months) {
    final today = fromDateTime(DateTime.now());
    int totalMonths = (today.year * 12) + (today.month - 1) + months;
    int newYear = totalMonths ~/ 12;
    int newMonth = (totalMonths % 12) + 1;
    int maxDay = monthLength(newYear, newMonth);
    int newDay = today.day > maxDay ? maxDay : today.day;
    return JalaliDate(newYear, newMonth, newDay).toPersianString();
  }

  /// Returns true if the current date is strictly AFTER the expireDate (i.e. 23:59:59 of expireDate has passed).
  static bool isExpired(String? expireDateStr) {
    final dt = parseToDateTime(expireDateStr);
    if (dt == null) return false;
    final endOfExpireDay = DateTime(dt.year, dt.month, dt.day, 23, 59, 59);
    return DateTime.now().isAfter(endOfExpireDay);
  }

  /// Returns days remaining until expiration (0 = today is last day, negative = expired).
  static int? daysRemaining(String? expireDateStr) {
    final dt = parseToDateTime(expireDateStr);
    if (dt == null) return null;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final expireStart = DateTime(dt.year, dt.month, dt.day);
    return expireStart.difference(todayStart).inDays;
  }

  static Future<String?> showJalaliDatePicker(
    BuildContext context, {
    String? initialDate,
    String title = 'انتخاب تاریخ پایان اعتبار (شمسی)',
  }) async {
    final initial = parse(initialDate) ?? fromDateTime(DateTime.now().add(const Duration(days: 30)));
    int selectedYear = initial.year;
    int selectedMonth = initial.month;
    int selectedDay = initial.day;

    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final maxDays = monthLength(selectedYear, selectedMonth);
          if (selectedDay > maxDays) selectedDay = maxDays;

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Row(
                children: [
                  const Icon(Icons.calendar_month_rounded, color: Color(0xFF0284C7)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Center(
                      child: Text(
                        '${toPersianDigits(selectedDay.toString())} ${monthNames[selectedMonth - 1]} ${toPersianDigits(selectedYear.toString())}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      // Day
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: selectedDay,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'روز',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(maxDays, (i) => i + 1)
                              .map((d) => DropdownMenuItem(
                                    value: d,
                                    child: Text(toPersianDigits(d.toString())),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => selectedDay = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Month
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          value: selectedMonth,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'ماه',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(12, (i) => i + 1)
                              .map((m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(monthNames[m - 1], style: const TextStyle(fontSize: 12)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => selectedMonth = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Year
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: selectedYear,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'سال',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(6, (i) => initial.year - 1 + i)
                              .map((y) => DropdownMenuItem(
                                    value: y,
                                    child: Text(toPersianDigits(y.toString()), style: const TextStyle(fontSize: 12)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => selectedYear = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('انصراف', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(
                      ctx,
                      JalaliDate(selectedYear, selectedMonth, selectedDay).toPersianString(),
                    );
                  },
                  child: const Text('تایید تاریخ'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
