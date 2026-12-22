import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import '../providers/academy_provider.dart';
import '../models/app_settings.dart';
import '../models/definition_item.dart';
import '../services/sms_service.dart';
import '../services/update_service.dart';
import '../widgets/changelog_dialog.dart';
import '../widgets/pool_selection_dialog.dart';
import '../widgets/update_dialog.dart';
import '../utils/currency_input_formatter.dart';
import 'onboarding_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _academyNameCtrl;
  late TextEditingController _schoolIdCtrl;
  late TextEditingController _licenseKeyCtrl;
  late TextEditingController _subscriptionExpiryCtrl;

  late TextEditingController _serverUrlCtrl;
  late TextEditingController _apiKeyCtrl;

  late TextEditingController _smsApiKeyCtrl;
  late TextEditingController _smsSenderLineCtrl;

  late TextEditingController _smsEntryCtrl;
  late TextEditingController _smsLowBalanceCtrl;
  late TextEditingController _smsRechargeCtrl;

  late TextEditingController _graceSessionsCtrl;
  late TextEditingController _lowSessionsCtrl;
  late TextEditingController _cooldownCtrl;

  late String _smsProvider;
  late bool _autoSync;
  late bool _isDemoMode;
  late bool _showTestWristbands;

  bool _isTestingServer = false;
  bool _isTestingSms = false;
  bool _isCheckingUpdate = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AcademyProvider>().settings;

    _academyNameCtrl = TextEditingController(text: settings.academyName);
    _schoolIdCtrl = TextEditingController(text: settings.schoolId);
    _licenseKeyCtrl = TextEditingController(text: settings.licenseKey);
    _subscriptionExpiryCtrl = TextEditingController(text: settings.subscriptionExpiry);

    _serverUrlCtrl = TextEditingController(text: settings.serverUrl);
    _apiKeyCtrl = TextEditingController(text: settings.apiKey);

    _smsApiKeyCtrl = TextEditingController(text: settings.smsApiKey);
    _smsSenderLineCtrl = TextEditingController(text: settings.smsSenderLine);

    String entryTpl = settings.smsEntryTemplate;
    if (!entryTpl.contains('{pool}')) {
      if (entryTpl.contains('وارد استخر شد')) {
        entryTpl = entryTpl.replaceAll('وارد استخر شد', 'وارد {pool} شد');
      } else {
        entryTpl = '$entryTpl (استخر: {pool})';
      }
    }
    _smsEntryCtrl = TextEditingController(text: entryTpl);
    _smsLowBalanceCtrl = TextEditingController(text: settings.smsLowBalanceTemplate);
    _smsRechargeCtrl = TextEditingController(text: settings.smsRechargeTemplate);

    _smsEntryCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    _smsLowBalanceCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    _smsRechargeCtrl.addListener(() {
      if (mounted) setState(() {});
    });

    _graceSessionsCtrl = TextEditingController(text: settings.graceSessionsLimit.toString());
    _lowSessionsCtrl = TextEditingController(text: settings.lowSessionsThreshold.toString());
    _cooldownCtrl = TextEditingController(text: settings.cooldownMinutes.toString());

    _smsProvider = settings.smsProvider;
    _autoSync = settings.autoSync;
    _isDemoMode = settings.isDemoMode;
    _showTestWristbands = settings.showTestWristbands;
  }

  @override
  void dispose() {
    _academyNameCtrl.dispose();
    _schoolIdCtrl.dispose();
    _licenseKeyCtrl.dispose();
    _subscriptionExpiryCtrl.dispose();
    _serverUrlCtrl.dispose();
    _apiKeyCtrl.dispose();
    _smsApiKeyCtrl.dispose();
    _smsSenderLineCtrl.dispose();
    _smsEntryCtrl.dispose();
    _smsLowBalanceCtrl.dispose();
    _smsRechargeCtrl.dispose();
    _graceSessionsCtrl.dispose();
    _lowSessionsCtrl.dispose();
    _cooldownCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() {
    final provider = context.read<AcademyProvider>();

    final graceLimit = int.tryParse(_graceSessionsCtrl.text.trim()) ?? 1;
    final lowThreshold = int.tryParse(_lowSessionsCtrl.text.trim()) ?? 2;
    final cooldown = int.tryParse(_cooldownCtrl.text.trim()) ?? 60;

    final newSettings = AppSettings(
      academyName: _academyNameCtrl.text.trim(),
      schoolId: _schoolIdCtrl.text.trim(),
      licenseKey: _licenseKeyCtrl.text.trim(),
      subscriptionExpiry: _subscriptionExpiryCtrl.text.trim(),
      subscriptionStatus: provider.settings.subscriptionStatus,
      activePoolName: provider.activePoolName,
      registeredPools: provider.registeredPools,
      serverUrl: _serverUrlCtrl.text.trim(),
      apiKey: _apiKeyCtrl.text.trim(),
      smsProvider: _smsProvider,
      smsApiKey: _smsApiKeyCtrl.text.trim(),
      smsSenderLine: _smsSenderLineCtrl.text.trim(),
      smsEntryTemplate: _smsEntryCtrl.text.trim(),
      smsLowBalanceTemplate: _smsLowBalanceCtrl.text.trim(),
      smsRechargeTemplate: _smsRechargeCtrl.text.trim(),
      graceSessionsLimit: graceLimit,
      lowSessionsThreshold: lowThreshold,
      cooldownMinutes: cooldown,
      autoSync: _autoSync,
      isDemoMode: _isDemoMode,
      showTestWristbands: _showTestWristbands,
      isOnboardingCompleted: provider.settings.isOnboardingCompleted,
      appVersion: provider.settings.appVersion,
      lastSeenVersion: provider.settings.lastSeenVersion,
    );

    provider.updateSettings(newSettings);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تنظیمات با موفقیت ذخیره و اعمال شد'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _handleDemoModeToggle(bool newValue) {
    final provider = context.read<AcademyProvider>();

    if (!newValue) {
      showDialog(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                SizedBox(width: 8),
                Text('خروج از حالت تستی', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            content: const Text(
              'شما در حال خروج از حالت تستی و آموزشی هستید.\n\n'
              'آیا مایلید اطلاعات تستی ثبت‌شده حذف شوند تا پایگاه داده جهت شروع کار واقعی تمیز و خالی گردد، یا مایلید این داده‌ها حفظ شوند؟',
              style: TextStyle(height: 1.6),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('انصراف'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0284C7),
                  side: const BorderSide(color: Color(0xFF0284C7)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _isDemoMode = false);
                  provider.toggleDemoMode(clearData: false);
                  _saveSettings();
                },
                child: const Text('حفظ اطلاعات تستی'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[700],
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _isDemoMode = false);
                  provider.toggleDemoMode(clearData: true);
                  _saveSettings();
                },
                child: const Text('حذف و پاک‌سازی سیستم'),
              ),
            ],
          ),
        ),
      );
    } else {
      setState(() => _isDemoMode = true);
      provider.toggleDemoMode(clearData: false);
      _saveSettings();
    }
  }

  Future<void> _testServerConnection() async {
    setState(() => _isTestingServer = true);
    final provider = context.read<AcademyProvider>();
    final success = await provider.testServerConnection(
      url: _serverUrlCtrl.text.trim(),
      key: _apiKeyCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isTestingServer = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '✅ ارتباط با سرور ابری با موفقیت برقرار شد'
              : '⚠️ ارتباط با سرور برقرار نشد؛ لطفاً آدرس سرور یا اتصال اینترنت را بررسی فرمایید',
        ),
        backgroundColor: success ? Colors.green : Colors.orange[800],
      ),
    );
  }

  Future<void> _testSmsDispatch() async {
    setState(() => _isTestingSms = true);
    final dummySettings = AppSettings(
      academyName: _academyNameCtrl.text.trim(),
      smsProvider: _smsProvider,
      smsApiKey: _smsApiKeyCtrl.text.trim(),
      smsSenderLine: _smsSenderLineCtrl.text.trim(),
    );

    final res = await SmsService.sendSms(
      phone: '09120000000',
      message: 'پیامک تستی سامانه ${_academyNameCtrl.text.trim()}',
      settings: dummySettings,
    );

    if (!mounted) return;
    setState(() => _isTestingSms = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? Colors.green : Colors.orange[800],
      ),
    );
  }

  Future<void> _checkForUpdatesManually() async {
    setState(() => _isCheckingUpdate = true);
    final currentVersion = context.read<AcademyProvider>().settings.appVersion;
    final updateInfo = await UpdateService.checkForUpdate(currentVersion);
    if (!mounted) return;
    setState(() => _isCheckingUpdate = false);

    if (updateInfo != null) {
      UpdateDialog.show(context, updateInfo);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ شما در حال استفاده از آخرین نسخه برنامه ($currentVersion) هستید.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _insertVariable(TextEditingController ctrl, String tag) {
    final text = ctrl.text;
    final selection = ctrl.selection;
    if (selection.start >= 0 && selection.end >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, tag);
      ctrl.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + tag.length),
      );
    } else {
      ctrl.text = '$text $tag';
      ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
    }
    setState(() {});
  }

  void _resetSmsTemplatesToDefault() {
    setState(() {
      _smsEntryCtrl.text = 'فرزند شما {name} ساعت {time} وارد {pool} شد. مانده جلسات: {sessions}';
      _smsLowBalanceCtrl.text = 'اولیاء گرامی، تنها {sessions} جلسه از اعتبار دوره فرزند شما {name} در {pool} باقی مانده است. لطفاً نسبت به تمدید اقدام فرمایید.';
      _smsRechargeCtrl.text = 'دوره فرزند شما {name} در {pool} با موفقیت تمدید شد. پکیج: {package} • مانده جلسات: {sessions}';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('قالب‌های پیامک به حالت استاندارد با نام استخر بازنشانی شدند. دکمه ذخیره تنظیمات را لمس فرمایید.'),
        backgroundColor: Color(0xFF0D9488),
      ),
    );
  }

  String _generateLivePreview({
    required String template,
    required String poolName,
    required String academyName,
  }) {
    if (template.trim().isEmpty) return '(متن پیامک خالی است)';
    final effectivePool = poolName.isNotEmpty ? poolName : 'استخر مرکزی براتی';
    final effectiveAcademy = academyName.isNotEmpty ? academyName : 'آکادمی شنای براتی';
    return template
        .replaceAll('{name}', 'علی رضایی')
        .replaceAll('{time}', '۱۸:۳۰')
        .replaceAll('{pool}', effectivePool)
        .replaceAll('{sessions}', '۱۰')
        .replaceAll('{package}', 'آموزش مقدماتی شنا')
        .replaceAll('{academy}', effectiveAcademy)
        .replaceAll('{debt}', '۰');
  }

  Widget _buildVariableChips(TextEditingController ctrl, List<Map<String, String>> tags) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: tags.map((t) {
        final isPool = t['tag'] == '{pool}';
        return ActionChip(
          visualDensity: VisualDensity.compact,
          backgroundColor: isPool ? const Color(0xFFCCFBF1) : const Color(0xFFF1F5F9),
          side: BorderSide(
            color: isPool ? const Color(0xFF0D9488) : const Color(0xFFCBD5E1),
            width: isPool ? 1.4 : 0.8,
          ),
          avatar: Icon(
            isPool ? Icons.pool_rounded : Icons.add_circle_outline_rounded,
            size: 15,
            color: isPool ? const Color(0xFF0F766E) : const Color(0xFF475569),
          ),
          label: Text(
            t['label']!,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isPool ? FontWeight.bold : FontWeight.w500,
              color: isPool ? const Color(0xFF0F766E) : const Color(0xFF334155),
            ),
          ),
          onPressed: () => _insertVariable(ctrl, t['tag']!),
        );
      }).toList(),
    );
  }

  Widget _buildLivePreviewBox({
    required String title,
    required String content,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.remove_red_eye_outlined, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.sms_outlined, size: 16, color: Color(0xFF0D9488)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    content,
                    style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF1E293B)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddPoolDialog(BuildContext context) {
    final poolCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('افزودن نام استخر جدید', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          content: TextField(
            controller: poolCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'نام استخر *',
              hintText: 'مثال: استخر کوثر',
              prefixIcon: Icon(Icons.pool_rounded),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white),
              onPressed: () {
                final name = poolCtrl.text.trim();
                if (name.isNotEmpty) {
                  context.read<AcademyProvider>().addRegisteredPool(name);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('افزودن'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('خروج از حساب کاربری', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: const Text('آیا مایلید از حساب خود خارج شده و به صفحه ورود بازگردید؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700], foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(ctx);
                await context.read<AcademyProvider>().logout();
                if (mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
              child: const Text('خروج'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddOrEditPackageDialog(BuildContext context, [DefinitionItem? item]) {
    final isEditing = item != null;
    final titleCtrl = TextEditingController(text: isEditing ? item.title : '');
    final sessionsCtrl = TextEditingController(text: isEditing ? (item.sessions?.toString() ?? '12') : '12');
    final priceCtrl = TextEditingController(
      text: formatCurrencyInput(isEditing ? (item.price ?? 2800000) : 2800000),
    );
    final codeCtrl = TextEditingController(text: isEditing ? item.code : '');
    final descCtrl = TextEditingController(text: isEditing ? (item.description ?? '') : '');
    final provider = context.read<AcademyProvider>();

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              Icon(
                isEditing ? Icons.edit_note_rounded : Icons.add_circle_outline_rounded,
                color: const Color(0xFF0284C7),
              ),
              const SizedBox(width: 8),
              Text(
                isEditing ? 'ویرایش مشخصات دوره آموزشی' : 'تعریف پکیج / دوره جدید',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'عنوان دوره آموزشی *',
                    hintText: 'مثلاً: دوره مقدماتی شنا (۱۲ جلسه)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: sessionsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'تعداد جلسات *',
                          hintText: '۱۲',
                          suffixText: 'جلسه',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsSeparatorInputFormatter()],
                        decoration: InputDecoration(
                          labelText: 'شهریه دوره (تومان) *',
                          hintText: '۲,۸۰۰,۰۰۰',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  decoration: InputDecoration(
                    labelText: 'کد شناسایی دوره (اختیاری)',
                    hintText: 'مثلاً: PKG-BEG',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'توضیحات یا شرایط دوره (اختیاری)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;

                final sessions = int.tryParse(sessionsCtrl.text.trim()) ?? 12;
                final price = parseCurrency(priceCtrl.text);
                final code = codeCtrl.text.trim().isNotEmpty
                    ? codeCtrl.text.trim()
                    : 'PKG-${DateTime.now().millisecondsSinceEpoch % 1000}';
                final desc = descCtrl.text.trim();

                if (isEditing) {
                  final updated = DefinitionItem(
                    id: item.id,
                    type: 'course_type',
                    title: title,
                    code: code,
                    description: desc,
                    sessions: sessions,
                    price: price,
                  );
                  provider.updateDefinition(updated);
                } else {
                  final newDef = DefinitionItem(
                    id: 'pkg_${DateTime.now().millisecondsSinceEpoch}',
                    type: 'course_type',
                    title: title,
                    code: code,
                    description: desc,
                    sessions: sessions,
                    price: price,
                  );
                  provider.addDefinition(newDef);
                }
                Navigator.pop(ctx);
              },
              child: Text(isEditing ? 'ذخیره تغییرات' : 'افزودن دوره'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeletePackage(BuildContext context, DefinitionItem item) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('حذف دوره آموزشی', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: Text('آیا از حذف دوره «${item.title}» اطمینان دارید؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700], foregroundColor: Colors.white),
              onPressed: () {
                context.read<AcademyProvider>().deleteDefinition(item.id);
                Navigator.pop(ctx);
              },
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AcademyProvider>();
    final user = provider.currentUser;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تنظیمات سامانه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          backgroundColor: const Color(0xFF0F172A),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.check_rounded, color: Color(0xFF38BDF8)),
              tooltip: 'ذخیره تنظیمات',
              onPressed: _saveSettings,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // User Card
            if (user != null)
              Card(
                color: const Color(0xFF0F172A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: const Color(0xFF0284C7),
                        child: Text(
                          user.displayName.isNotEmpty ? user.displayName[0] : 'U',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.roleLabel,
                              style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red[300],
                          side: BorderSide(color: Colors.red[400]!),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('خروج', style: TextStyle(fontSize: 12)),
                        onPressed: _confirmLogout,
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // Academy & School Profile (Requirement 2 & 9)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.pool_rounded, color: Color(0xFF0284C7)),
                        SizedBox(width: 8),
                        Text(
                          'مشخصات و نام آکادمی شنا',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _academyNameCtrl,
                      decoration: InputDecoration(
                        labelText: 'نام رسمی آکادمی / مدرسه شنا *',
                        hintText: 'مثلاً: آکادمی شنای براتی',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'این نام در هدر سامانه، پیامک‌های ارسالی به اولیاء و رسیدهای پرداختی نمایش داده می‌شود.',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Multi-Pool Management Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: Color(0xFF0284C7)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: const Text(
                            'مدیریت شعب و استخرهای همکار',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('استخر جدید', style: TextStyle(fontSize: 12)),
                          onPressed: () => _showAddPoolDialog(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'در این بخش می‌توانید لیست استخرهایی که مربیان و شناگران در آنها فعالیت دارند را مدیریت کنید. استخر فعال در هنگام ثبت ورود و ثبت هزینه‌ها استفاده می‌شود.',
                      style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    ...provider.registeredPools.map((pool) {
                      final isActive = provider.activePoolName == pool;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isActive ? const Color(0xFFF0F9FF) : Colors.grey[50],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isActive ? const Color(0xFF0284C7) : Colors.grey[200]!,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isActive ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                              color: isActive ? const Color(0xFF0284C7) : Colors.grey,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                pool,
                                style: TextStyle(
                                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                  color: isActive ? const Color(0xFF0284C7) : Colors.black87,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0284C7),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('استخر فعال', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                              )
                            else ...[
                              TextButton(
                                onPressed: () => provider.setActivePoolName(pool),
                                child: const Text('فعال‌سازی', style: TextStyle(fontSize: 11)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                tooltip: 'حذف استخر',
                                onPressed: () => provider.removeRegisteredPool(pool),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Subscription & Multi-Tenant SaaS License (Requirement 9)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_rounded, color: Color(0xFF10B981)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: const Text(
                            'لایسنس و اشتراک مدرسه شنا (سایر استخرها)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('اشتراک فعال VIP', style: TextStyle(color: Color(0xFF15803D), fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _schoolIdCtrl,
                            decoration: InputDecoration(
                              labelText: 'شناسه اختصاصی استخر / مدرسه',
                              hintText: 'barati-pool',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _subscriptionExpiryCtrl,
                            decoration: InputDecoration(
                              labelText: 'تاریخ انقضای اشتراک',
                              hintText: '۱۴۰۵/۱۲/۲۹',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _licenseKeyCtrl,
                      decoration: InputDecoration(
                        labelText: 'کد لایسنس فعال‌سازی اشتراک',
                        hintText: 'LIC-XXXX-YYYY',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'سایر مدارس و باشگاه‌های شنا می‌توانند با وارد کردن کد لایسنس و شناسه مدرسه خود، از این نرم‌افزار با برند، لوگو و دیتابیس اختصاصی خود بهره‌برداری کنند.',
                      style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Course & Packages Management Card (User Requirement: Edit course specs in Settings)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.workspace_premium_rounded, color: Color(0xFF0284C7)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: const Text(
                            'مدیریت دوره‌ها و پکیج‌های آموزشی',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF0284C7)),
                          tooltip: 'تعریف دوره جدید',
                          onPressed: () => _showAddOrEditPackageDialog(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'مشخصات، شهریه و تعداد جلسات دوره‌های آموزشی جهت ثبت‌نام و شارژ شناگران:',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (ctx) {
                        final packages = provider.getDefinitionsByType('course_type');
                        final currency = NumberFormat('#,###', 'fa');

                        if (packages.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey[200]!),
                            ),
                            child: Center(
                              child: Text('هیچ دوره‌ای تعریف نشده است.', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                            ),
                          );
                        }

                        return Column(
                          children: packages.map((pkg) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Color(0xFFE0F2FE),
                                    child: Icon(Icons.pool_rounded, color: Color(0xFF0284C7), size: 18),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(pkg.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${pkg.sessions ?? 0} جلسه • شهریه: ${currency.format(pkg.price ?? 0)} تومان${pkg.code.isNotEmpty ? " • کد: ${pkg.code}" : ""}',
                                          style: TextStyle(color: Colors.grey[600], fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: Color(0xFF0284C7), size: 20),
                                    tooltip: 'ویرایش مشخصات دوره',
                                    onPressed: () => _showAddOrEditPackageDialog(context, pkg),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                    tooltip: 'حذف دوره',
                                    onPressed: () => _confirmDeletePackage(context, pkg),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0284C7),
                          side: const BorderSide(color: Color(0xFF0284C7)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('افزودن دوره / پکیج آموزشی جدید'),
                        onPressed: () => _showAddOrEditPackageDialog(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Rules & Gate Behavior (Requirements 3, 5, 6)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.rule_rounded, color: Color(0xFFF59E0B)),
                        SizedBox(width: 8),
                        Text(
                          'قوانین تردد، جلسات ارفاقی و اعلان‌ها',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Grace Sessions Limit (Requirement 5)
                    TextField(
                      controller: _graceSessionsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'تعداد جلسات مجاز پس از اتمام دوره (جلسات ارفاقی)',
                        hintText: '۱',
                        suffixText: 'جلسه',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'شناگرانی که موجودی جلساتشان صفر شده، تا این سقف اجازه ورود ارفاقی خواهند داشت تا پشت گیت معطل نمانند.',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    const SizedBox(height: 14),

                    // Cooldown Minutes (Requirement 3)
                    TextField(
                      controller: _cooldownCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'محدودیت زمانی کارت زدن مکرر (دقیقه)',
                        hintText: '۶۰',
                        suffixText: 'دقیقه',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'اگر شناگری در کمتر از این مدت مجدداً کارت بزند، سیستم از مربی تاییدیه می‌گیرد تا از کسر ناخواسته جلسه جلوگیری شود.',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    const SizedBox(height: 14),

                    // Low Sessions Threshold (Requirement 6)
                    TextField(
                      controller: _lowSessionsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'آستانه ارسال پیامک یادآوری تمدید (مانده جلسات)',
                        hintText: '۲',
                        suffixText: 'جلسه',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'وقتی اعتبار دوره به این تعداد جلسه یا کمتر برسد، پیامک یادآوری تمدید خودکار به اولیاء ارسال خواهد شد.',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // SMS Templates Configuration (Requirements 2 & 6 + Multi-Pool SMS support)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_note_rounded, color: Color(0xFF0D9488)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'شخصی‌سازی متن پیامک‌ها (قالب‌های ارسالی)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF0D9488),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.restore_rounded, size: 16),
                          label: const Text('بازنشانی به پیش‌فرض', style: TextStyle(fontSize: 11)),
                          onPressed: _resetSmsTemplatesToDefault,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'متن پیامک‌های ارسالی به والدین شناگران را می‌توانید در این بخش شخصی‌سازی کنید. نام استخر با متغیر {pool} به صورت هوشمند جایگزین خواهد شد.',
                      style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.5),
                    ),
                    const SizedBox(height: 12),

                    // Active Pool for SMS Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDFA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF99F6E4)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Color(0xFFCCFBF1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.pool_rounded, color: Color(0xFF0D9488), size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'استخر فعال جهت درج در متغیر {pool}:',
                                  style: TextStyle(fontSize: 11, color: Color(0xFF0F766E)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  provider.activePoolName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF134E4A)),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0D9488),
                              side: const BorderSide(color: Color(0xFF0D9488)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: const Icon(Icons.sync_alt_rounded, size: 16),
                            label: const Text('تغییر استخر', style: TextStyle(fontSize: 11)),
                            onPressed: () => PoolSelectionDialog.show(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 1. Entry SMS Template
                    Row(
                      children: const [
                        Icon(Icons.directions_run_rounded, size: 16, color: Color(0xFF0D9488)),
                        SizedBox(width: 6),
                        Text(
                          '۱. قالب پیامک ثبت تردد و ورود شناگر:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _smsEntryCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'فرزند شما {name} ساعت {time} وارد {pool} شد. مانده جلسات: {sessions}',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('درج سریع متغیر در متن:', style: TextStyle(color: Colors.grey, fontSize: 10)),
                    const SizedBox(height: 4),
                    _buildVariableChips(_smsEntryCtrl, [
                      {'tag': '{pool}', 'label': 'نام استخر {pool}'},
                      {'tag': '{name}', 'label': 'نام شناگر {name}'},
                      {'tag': '{time}', 'label': 'ساعت {time}'},
                      {'tag': '{sessions}', 'label': 'مانده جلسات {sessions}'},
                      {'tag': '{academy}', 'label': 'آکادمی {academy}'},
                      {'tag': '{debt}', 'label': 'بدهی {debt}'},
                    ]),
                    _buildLivePreviewBox(
                      title: 'پیش‌نمایش زنده پیامک ورودی ارسالی به والدین:',
                      content: _generateLivePreview(
                        template: _smsEntryCtrl.text,
                        poolName: provider.activePoolName,
                        academyName: _academyNameCtrl.text,
                      ),
                    ),

                    // 2. Low Balance SMS Template (Requirement 6)
                    Row(
                      children: const [
                        Icon(Icons.notifications_active_rounded, size: 16, color: Color(0xFFF59E0B)),
                        SizedBox(width: 6),
                        Text(
                          '۲. قالب پیامک هشدار کسر موجودی و یادآوری تمدید:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _smsLowBalanceCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'اولیاء گرامی، تنها {sessions} جلسه از اعتبار دوره فرزند شما {name} در {pool} باقی مانده است...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('درج سریع متغیر در متن:', style: TextStyle(color: Colors.grey, fontSize: 10)),
                    const SizedBox(height: 4),
                    _buildVariableChips(_smsLowBalanceCtrl, [
                      {'tag': '{pool}', 'label': 'نام استخر {pool}'},
                      {'tag': '{name}', 'label': 'نام شناگر {name}'},
                      {'tag': '{sessions}', 'label': 'مانده جلسات {sessions}'},
                      {'tag': '{academy}', 'label': 'آکادمی {academy}'},
                    ]),
                    _buildLivePreviewBox(
                      title: 'پیش‌نمایش زنده پیامک یادآوری تمدید:',
                      content: _generateLivePreview(
                        template: _smsLowBalanceCtrl.text,
                        poolName: provider.activePoolName,
                        academyName: _academyNameCtrl.text,
                      ),
                    ),

                    // 3. Recharge SMS Template (Requirement 1)
                    Row(
                      children: const [
                        Icon(Icons.add_shopping_cart_rounded, size: 16, color: Color(0xFF10B981)),
                        SizedBox(width: 6),
                        Text(
                          '۳. قالب پیامک شارژ و تمدید دوره آموزشی:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _smsRechargeCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'دوره فرزند شما {name} در {pool} با موفقیت تمدید شد. پکیج: {package} • مانده جلسات: {sessions}',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('درج سریع متغیر در متن:', style: TextStyle(color: Colors.grey, fontSize: 10)),
                    const SizedBox(height: 4),
                    _buildVariableChips(_smsRechargeCtrl, [
                      {'tag': '{pool}', 'label': 'نام استخر {pool}'},
                      {'tag': '{name}', 'label': 'نام شناگر {name}'},
                      {'tag': '{package}', 'label': 'نام دوره {package}'},
                      {'tag': '{sessions}', 'label': 'مانده جلسات {sessions}'},
                      {'tag': '{academy}', 'label': 'آکادمی {academy}'},
                    ]),
                    _buildLivePreviewBox(
                      title: 'پیش‌نمایش زنده پیامک شارژ دوره:',
                      content: _generateLivePreview(
                        template: _smsRechargeCtrl.text,
                        poolName: provider.activePoolName,
                        academyName: _academyNameCtrl.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // SMS Gateway Configuration (Requirement 7)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.sms_rounded, color: Color(0xFF0D9488)),
                        SizedBox(width: 8),
                        Text(
                          'تنظیمات درگاه پیامک و سیم‌کارت',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _smsProvider,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'روش ارسال پیامک',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'directSim',
                          child: Text(
                            '📱 سیم‌کارت گوشی (مستقیم بدون وب‌سرویس)',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'kavenegar',
                          child: Text(
                            '🌐 وب‌سرویس کاوه‌نگار (Kavenegar API)',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'farazsms',
                          child: Text(
                            '🌐 وب‌سرویس فراز اس‌ام‌اس / IPPanel',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _smsProvider = val);
                      },
                    ),
                    if (_smsProvider != 'directSim') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _smsApiKeyCtrl,
                        decoration: InputDecoration(
                          labelText: 'کلید دسترسی (API Key)',
                          hintText: _smsProvider == 'kavenegar' ? 'مثلاً: 636A4F...' : 'مثلاً: eyJhbGciOi...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _smsSenderLineCtrl,
                        decoration: InputDecoration(
                          labelText: _smsProvider == 'farazsms' ? 'کد پترن / خط خدماتی' : 'شماره خط فرستنده (مثلاً: 10008585)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0D9488),
                          side: const BorderSide(color: Color(0xFF0D9488)),
                        ),
                        icon: _isTestingSms
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send_rounded, size: 18),
                        label: const Text('ارسال پیامک تستی به مربی'),
                        onPressed: _isTestingSms ? null : _testSmsDispatch,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Demo Mode Card (Requirement 5)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.science_rounded, color: Colors.orange, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'حالت تستی و آزمایشی (آموزش کاربر)',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'ثبت اطلاعات فرضی جهت آشنایی با امکانات برنامه',
                                style: TextStyle(color: Colors.grey, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _isDemoMode,
                          activeColor: Colors.orange,
                          onChanged: _handleDemoModeToggle,
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.nfc_rounded, color: Color(0xFF0284C7), size: 22),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'نمایش مچ‌بندهای آزمایشی در صفحه تردد',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'با خاموش کردن این گزینه، دکمه‌های تست مچ‌بند (NFC-A101 و...) از صفحه اسکنر حذف می‌شوند',
                                style: TextStyle(color: Colors.grey, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _showTestWristbands,
                          activeColor: const Color(0xFF0284C7),
                          onChanged: (val) {
                            setState(() => _showTestWristbands = val);
                            context.read<AcademyProvider>().setShowTestWristbands(val);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  val
                                      ? 'مچ‌بندهای آزمایشی در صفحه تردد نمایش داده می‌شوند'
                                      : 'مچ‌بندهای آزمایشی از صفحه تردد حذف شدند',
                                ),
                                backgroundColor: const Color(0xFF0284C7),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      _isDemoMode
                          ? '⚡ حالت تستی فعال است. تغییرات شما تاثیری روی اطلاعات نهایی نخواهد داشت و در زمان خروج می‌توانید کل اطلاعات را پاک فرمایید.'
                          : 'سیستم در حالت عملیاتی و واقعی قرار دارد.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _isDemoMode ? Colors.orange[800] : Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Cloud Server Sync
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.cloud_sync_rounded, color: Color(0xFF0284C7)),
                        SizedBox(width: 8),
                        Text(
                          'همگام‌سازی و پایگاه داده ابری',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _serverUrlCtrl,
                      decoration: InputDecoration(
                        labelText: 'آدرس سرور ابری (API Endpoint)',
                        hintText: 'https://api.barati-swimming.ir',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apiKeyCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'کلید امنیتی سرور (API Secret Token)',
                        hintText: 'ak_live_...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('همگام‌سازی خودکار در پس‌زمینه', style: TextStyle(fontSize: 13)),
                      subtitle: const Text('در زمان وجود اتصال اینترنت، تغییرات به سرور ارسال شود', style: TextStyle(fontSize: 11)),
                      value: _autoSync,
                      onChanged: (val) => setState(() => _autoSync = val),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0284C7),
                              side: const BorderSide(color: Color(0xFF0284C7)),
                            ),
                            icon: _isTestingServer
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.network_check_rounded, size: 18),
                            label: const Text('تست اتصال به سرور'),
                            onPressed: _isTestingServer ? null : _testServerConnection,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('همگام‌سازی ابری'),
                            onPressed: () async {
                              _saveSettings();
                              await provider.syncWithRemoteServer();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // App Version, Check for Updates & What's New
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.system_update_rounded, color: Color(0xFF0284C7)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'نسخه نرم‌افزار: ${provider.settings.appVersion}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'بررسی آنلاین نسخه جدید و مشاهده فهرست تغییرات',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: _isCheckingUpdate
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(
                              _isCheckingUpdate ? 'در حال بررسی...' : 'بررسی به‌روزرسانی',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            onPressed: _isCheckingUpdate ? null : _checkForUpdatesManually,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0284C7),
                              side: const BorderSide(color: Color(0xFF0284C7)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.history_rounded, size: 18),
                            label: const Text('تغییرات نسخه', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            onPressed: () => ChangelogDialog.show(context, version: provider.settings.appVersion),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Onboarding Revisit
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.help_outline_rounded, color: Color(0xFF0284C7)),
              title: const Text('راهنمای کار با برنامه (آموزش اولیه)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: const Text('مشاهده مجدد اسلایدهای معرفی امکانات سامانه', style: TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OnboardingScreen(isRevisit: true)),
                );
              },
            ),

            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                icon: const Icon(Icons.save_rounded),
                label: const Text('ذخیره و اعمال کلیه تنظیمات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                onPressed: _saveSettings,
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
