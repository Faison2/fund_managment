import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import '../../constants/constants.dart';
import '../../constants/secure_storage.dart';
import '../../constants/password_policy.dart';
import '../../constants/app_logger.dart';
import '../../provider/locale_provider.dart';
import '../../provider/theme_provider.dart';

// ── TSL Brand colours ──────────────────────────────────────────────────────────
class TSLColors {
  // Core brand palette
  static const Color blue  = Color(0xFF329AD6);
  static const Color teal  = Color(0xFF00A79D);
  static const Color grey  = Color(0xFF939598);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF231F20);

  // Semantic surface tokens — all derived from brand palette
  static Color get darkBg        => black;
  static Color get darkCard      => black;
  static Color get darkCard2     => black.withOpacity(0.85);
  static Color get darkBorder    => black.withOpacity(0.35);
  static Color get darkTextPrim  => white;
  static Color get darkTextSec   => teal;
  static Color get darkTextHint  => teal.withOpacity(0.6);
  static Color get darkDivider   => black.withOpacity(0.3);

  static const Color lightBg       = Color(0xFFB8E6D3);
  static Color get lightCard       => white;
  static const Color lightBorder   = Color(0xFFE2ECE2);
  static Color get lightTextPrim   => black;
  static Color get lightTextSec    => grey;
  static Color get lightTextHint   => grey.withOpacity(0.6);
  static const Color lightDivider  = Color(0xFFEEEEEE);
}

// ── Localised strings for ProfileScreen ──────────────────────────────────────
class _PS {
  final String profile, accountInfo, actions,
      fullName, email, mobile, address,
      editProfile, refreshData,
      accountType, member, status,
      individual, active, accountStatus,
      editComingSoon, notProvided,
      changePassword, currentPassword, newPassword,
      confirmNewPassword, passwordsDoNotMatch,
      passwordChanged, cancel, submit,
      changingPassword, emailNotFound,
      currentPasswordHint, newPasswordHint,
      editKyc, bankName, accountNumber, accountHolderName, branch,
      kycIncompleteTitle, kycIncompleteBody, completeNow,
      save, saving, kycSaved, kycFieldsRequired;
  const _PS({
    required this.profile,             required this.accountInfo,
    required this.actions,             required this.fullName,
    required this.email,               required this.mobile,
    required this.address,             required this.editProfile,
    required this.refreshData,         required this.accountType,
    required this.member,              required this.status,
    required this.individual,          required this.active,
    required this.accountStatus,       required this.editComingSoon,
    required this.notProvided,         required this.changePassword,
    required this.currentPassword,     required this.newPassword,
    required this.confirmNewPassword,  required this.passwordsDoNotMatch,
    required this.passwordChanged,     required this.cancel,
    required this.submit,              required this.changingPassword,
    required this.emailNotFound,       required this.currentPasswordHint,
    required this.newPasswordHint,
    required this.editKyc,             required this.bankName,
    required this.accountNumber,       required this.accountHolderName,
    required this.branch,              required this.kycIncompleteTitle,
    required this.kycIncompleteBody,   required this.completeNow,
    required this.save,                required this.saving,
    required this.kycSaved,            required this.kycFieldsRequired,
  });
}

const _psEn = _PS(
  profile:             'Profile',
  accountInfo:         'Account Information',
  actions:             'Actions',
  fullName:            'Full Name',
  email:               'Email Address',
  mobile:              'Mobile Number',
  address:             'Address',
  editProfile:         'Edit Profile',
  refreshData:         'Refresh Data',
  accountType:         'Account Type',
  member:              'Member',
  status:              'Status',
  individual:          'Individual',
  active:              'Active',
  accountStatus:       'Account Status',
  editComingSoon:      'Edit profile coming soon!',
  notProvided:         'Not provided',
  changePassword:      'Change Password',
  currentPassword:     'Current Password',
  newPassword:         'New Password',
  confirmNewPassword:  'Confirm New Password',
  passwordsDoNotMatch: 'New passwords do not match.',
  passwordChanged:     'Password changed successfully!',
  cancel:              'Cancel',
  submit:              'Update Password',
  changingPassword:    'Updating…',
  emailNotFound:       'Email not found. Please login again.',
  currentPasswordHint: 'Enter your current password',
  newPasswordHint:     'Enter your new password',
  editKyc:             'Edit KYC Details',
  bankName:            'Bank Name',
  accountNumber:       'Bank Account Number',
  accountHolderName:   'Bank Account Name',
  branch:              'Branch',
  kycIncompleteTitle:  'Your KYC profile is incomplete',
  kycIncompleteBody:   'Complete your KYC details so your account stays in good standing.',
  completeNow:         'Complete Now',
  save:                'Save Changes',
  saving:              'Saving…',
  kycSaved:            'KYC details saved.',
  kycFieldsRequired:   'Please fill in all KYC fields.',
);

const _psSw = _PS(
  profile:             'Wasifu',
  accountInfo:         'Taarifa za Akaunti',
  actions:             'Vitendo',
  fullName:            'Jina Kamili',
  email:               'Barua Pepe',
  mobile:              'Nambari ya Simu',
  address:             'Anwani',
  editProfile:         'Hariri Wasifu',
  refreshData:         'Onyesha Upya',
  accountType:         'Aina ya Akaunti',
  member:              'Mwanachama',
  status:              'Hali',
  individual:          'Binafsi',
  active:              'Hai',
  accountStatus:       'Hali ya Akaunti',
  editComingSoon:      'Kuhariri wasifu kunakuja hivi karibuni!',
  notProvided:         'Haijatolewa',
  changePassword:      'Badilisha Nenosiri',
  currentPassword:     'Nenosiri la Sasa',
  newPassword:         'Nenosiri Jipya',
  confirmNewPassword:  'Thibitisha Nenosiri Jipya',
  passwordsDoNotMatch: 'Manenosiri mapya hayafanani.',
  passwordChanged:     'Nenosiri limebadilishwa!',
  cancel:              'Ghairi',
  submit:              'Sasisha Nenosiri',
  changingPassword:    'Inasasisha…',
  emailNotFound:       'Barua pepe haipatikani. Tafadhali ingia tena.',
  currentPasswordHint: 'Weka nenosiri lako la sasa',
  newPasswordHint:     'Weka nenosiri jipya',
  editKyc:             'Hariri Taarifa za KYC',
  bankName:            'Jina la Benki',
  accountNumber:       'Namba ya Akaunti ya Benki',
  accountHolderName:   'Jina la Akaunti ya Benki',
  branch:              'Tawi',
  kycIncompleteTitle:  'Taarifa zako za KYC hazijakamilika',
  kycIncompleteBody:   'Kamilisha taarifa zako za KYC ili akaunti yako iendelee kuwa sawa.',
  completeNow:         'Kamilisha Sasa',
  save:                'Hifadhi Mabadiliko',
  saving:              'Inahifadhi…',
  kycSaved:            'Taarifa za KYC zimehifadhiwa.',
  kycFieldsRequired:   'Tafadhali jaza sehemu zote za KYC.',
);

// ── ProfileScreen ─────────────────────────────────────────────────────────────
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  String _errorMessage = '';
  Map<String, dynamic>? _userData;
  String? _accountStatus;
  String? _nida;

  // Bank/account KYC fields — not returned by UserBasicDetails, so they are
  // kept locally (SecureStorage) until a backend update endpoint exists.
  Map<String, String> _kycExtra = {
    'Bank': '', 'AccountNo': '', 'AccountName': '', 'Branch': '',
  };

  late AnimationController _fadeController;
  late AnimationController _shimmerController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  // ── Theme helpers (call from build() only) ────────────────────────────────
  bool  get _dark   => context.watch<ThemeProvider>().isDark;
  _PS   get _s      => context.watch<LocaleProvider>().isSwahili ? _psSw : _psEn;
  Color get _bg     => _dark ? TSLColors.darkBg      : TSLColors.lightBg;
  Color get _card   => _dark ? TSLColors.darkCard     : TSLColors.lightCard;
  Color get _border => _dark ? TSLColors.darkBorder   : TSLColors.lightBorder;
  Color get _txtP   => _dark ? TSLColors.darkTextPrim : TSLColors.lightTextPrim;
  Color get _txtS   => _dark ? TSLColors.darkTextSec  : TSLColors.lightTextSec;
  Color get _txtH   => _dark ? TSLColors.darkTextHint : TSLColors.lightTextHint;
  Color get _div    => _dark ? TSLColors.darkDivider  : TSLColors.lightDivider;
  // accent = TSL teal; teal = TSL blue (used for links/stats)
  Color get _accent => TSLColors.teal;
  Color get _teal   => TSLColors.blue;

  // ── Safe helpers for event handlers / dialogs ─────────────────────────────
  bool  get _darkNow   => Provider.of<ThemeProvider>(context, listen: false).isDark;
  _PS   get _sNow      => Provider.of<LocaleProvider>(context, listen: false).isSwahili
      ? _psSw : _psEn;
  Color get _cardNow   => _darkNow ? TSLColors.darkCard   : TSLColors.lightCard;
  Color get _borderNow => _darkNow ? TSLColors.darkBorder : TSLColors.lightBorder;
  Color get _txtPNow   => _darkNow ? TSLColors.darkTextPrim : TSLColors.lightTextPrim;
  Color get _txtSNow   => _darkNow ? TSLColors.darkTextSec  : TSLColors.lightTextSec;
  Color get _txtHNow   => _darkNow ? TSLColors.darkTextHint : TSLColors.lightTextHint;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _shimmerController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat();
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat(reverse: true);
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _pulseAnimation =
        Tween<double>(begin: 0.92, end: 1.08).animate(
            CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    _fetchUserProfile();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _shimmerController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ── Fetch profile ─────────────────────────────────────────────────────────
  Future<void> _fetchUserProfile() async {
    try {
      setState(() { _isLoading = true; _errorMessage = ''; });
      _fadeController.reset();

      final cdsNumber  = await SecureStorage.read('cdsNumber');
      final acctStatus = await SecureStorage.read('accountStatus');
      final nida       = await SecureStorage.read('userNIDA');
      setState(() {
        _accountStatus = acctStatus ?? 'Unknown';
        _nida = nida;
      });

      if (cdsNumber == null || cdsNumber.isEmpty) {
        setState(() {
          _errorMessage = 'Account Number not found. Please login again.';
          _isLoading    = false;
        });
        return;
      }

      final url = Uri.parse('$cSharpApi/UserBasicDetails');
      final response = await http.post(url,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'CDSNumber': cdsNumber}));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          final userData = Map<String, dynamic>.from(data['data']);
          final email = (userData['Email'] as String? ?? '').trim();
          if (email.isNotEmpty) {
            await SecureStorage.write('userEmail', email);
            await SecureStorage.write('user_email', email);
          }

          // Overlay locally-edited KYC values (saved via Edit KYC) over the
          // API response, and pull in the bank fields the API doesn't return.
          final nameOverride  = await SecureStorage.read('user_fullname');
          final mobileOverride= await SecureStorage.read('user_mobile');
          final addrOverride  = await SecureStorage.read('user_address');
          if (nameOverride != null && nameOverride.trim().isNotEmpty) {
            userData['Names'] = nameOverride;
          }
          if (mobileOverride != null && mobileOverride.trim().isNotEmpty) {
            userData['Mobile'] = mobileOverride;
          }
          if (addrOverride != null && addrOverride.trim().isNotEmpty) {
            userData['Add_1'] = addrOverride;
          }

          final kycExtra = {
            'Bank':        await SecureStorage.read('user_bank')        ?? '',
            'AccountNo':   await SecureStorage.read('user_accountNo')   ?? '',
            'AccountName': await SecureStorage.read('user_accountName') ?? '',
            'Branch':      await SecureStorage.read('user_branch')      ?? '',
          };

          setState(() {
            _userData  = userData;
            _kycExtra  = kycExtra;
            _isLoading = false;
          });
          _fadeController.forward();
        } else {
          setState(() {
            _errorMessage = data['statusDesc'] ?? 'Failed to load user data';
            _isLoading    = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Network error: ${response.statusCode}';
          _isLoading    = false;
        });
      }
    } catch (e) {
      setState(() { _errorMessage = 'Error: $e'; _isLoading = false; });
    }
  }

  // ── KYC completeness ──────────────────────────────────────────────────────
  List<String> _missingKycLabels(_PS s) {
    final missing = <String>[];
    void check(String? v, String label) {
      if (v == null || v.trim().isEmpty) missing.add(label);
    }
    check(_userData?['Names'] as String?,  s.fullName);
    check(_userData?['Email'] as String?,  s.email);
    check(_userData?['Mobile'] as String?, s.mobile);
    check(_userData?['Add_1'] as String?,  s.address);
    check(_kycExtra['Bank'],        s.bankName);
    check(_kycExtra['AccountNo'],   s.accountNumber);
    check(_kycExtra['AccountName'], s.accountHolderName);
    check(_kycExtra['Branch'],      s.branch);
    return missing;
  }

  Widget _buildKycBanner(_PS s) {
    final missing = _missingKycLabels(s);
    if (missing.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.orange.withOpacity(0.35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.warning_amber_rounded,
              color: Colors.orange, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.kycIncompleteTitle, style: TextStyle(fontSize: 14,
                fontWeight: FontWeight.w700, color: _txtP)),
            const SizedBox(height: 4),
            Text(s.kycIncompleteBody, style: TextStyle(fontSize: 12,
                color: _txtS, height: 1.4)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _showEditKycDialog(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(s.completeNow, style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: Colors.white)),
              ),
            ),
          ])),
        ]),
      ),
    );
  }

  // ── Change password dialog ────────────────────────────────────────────────
  void _showChangePasswordDialog() {
    final s      = _sNow;
    final card   = _cardNow;
    final border = _borderNow;
    final txtP   = _txtPNow;
    final txtS   = _txtSNow;
    final txtH   = _txtHNow;
    final isDark = _darkNow;

    final currentPwCtrl = TextEditingController();
    final newPwCtrl     = TextEditingController();
    final confirmPwCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew     = true;
    bool obscureConfirm = true;
    bool isSubmitting   = false;
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {

          Future<void> handleSubmit() async {
            final current = currentPwCtrl.text.trim();
            final newPw   = newPwCtrl.text.trim();
            final confirm = confirmPwCtrl.text.trim();

            if (current.isEmpty || newPw.isEmpty || confirm.isEmpty) {
              setDialogState(() => dialogError = 'All fields are required.');
              return;
            }
            if (newPw != confirm) {
              setDialogState(() => dialogError = s.passwordsDoNotMatch);
              return;
            }
            final pwError = PasswordPolicy.validate(newPw);
            if (pwError != null) {
              setDialogState(() => dialogError = pwError);
              return;
            }
            setDialogState(() { isSubmitting = true; dialogError = null; });

            try {
              final userEmail = (await SecureStorage.read('userEmail') ?? '').trim();
              if (userEmail.isEmpty) {
                setDialogState(() {
                  dialogError  = s.emailNotFound;
                  isSubmitting = false;
                });
                return;
              }

              final url = Uri.parse('$cSharpApi/ChangePassword');
              final response = await http.post(url,
                  headers: {'Content-Type': 'application/json'},
                  body: json.encode({
                    'APIUsername':     apiUsername,
                    'APIPassword':     apiPassword,
                    'Email':           userEmail,
                    'CurrentPassword': current,
                    'NewPassword':     newPw,
                  }));

              final data       = json.decode(response.body);
              final statusDesc = data['statusDesc'] ?? 'Unknown response';
              final isSuccess  = data['status'] == 'success';

              setDialogState(() => isSubmitting = false);

              if (isSuccess) {
                Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Row(children: [
                      Icon(Icons.check_circle_outline_rounded,
                          color: TSLColors.white, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(statusDesc,
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                    ]),
                    backgroundColor: TSLColors.teal,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    duration: const Duration(seconds: 4),
                  ));
                }
              } else {
                setDialogState(() => dialogError = statusDesc);
              }
            } catch (e) {
              AppLogger.error('ChangePassword failed', e);
              setDialogState(() {
                dialogError  = 'Network error. Please try again.';
                isSubmitting = false;
              });
            }
          }

          return _buildPasswordDialog(
            ctx: ctx, s: s,
            card: card, border: border,
            txtP: txtP, txtS: txtS, txtH: txtH,
            isDark: isDark,
            currentPwCtrl: currentPwCtrl,
            newPwCtrl: newPwCtrl,
            confirmPwCtrl: confirmPwCtrl,
            obscureCurrent: obscureCurrent,
            obscureNew: obscureNew,
            obscureConfirm: obscureConfirm,
            isSubmitting: isSubmitting,
            dialogError: dialogError,
            onToggleCurrent: () => setDialogState(() => obscureCurrent = !obscureCurrent),
            onToggleNew:     () => setDialogState(() => obscureNew     = !obscureNew),
            onToggleConfirm: () => setDialogState(() => obscureConfirm = !obscureConfirm),
            onSubmit: handleSubmit,
          );
        },
      ),
    );
  }

  // ── Edit KYC dialog ────────────────────────────────────────────────────────
  void _showEditKycDialog() {
    final s      = _sNow;
    final card   = _cardNow;
    final border = _borderNow;
    final txtP   = _txtPNow;
    final txtS   = _txtSNow;
    final txtH   = _txtHNow;
    final isDark = _darkNow;

    final nameCtrl    = TextEditingController(text: _userData?['Names']  as String? ?? '');
    final emailCtrl   = TextEditingController(text: _userData?['Email']  as String? ?? '');
    final mobileCtrl  = TextEditingController(text: _userData?['Mobile'] as String? ?? '');
    final addrCtrl    = TextEditingController(text: _userData?['Add_1']  as String? ?? '');
    final bankCtrl    = TextEditingController(text: _kycExtra['Bank']        ?? '');
    final accNoCtrl   = TextEditingController(text: _kycExtra['AccountNo']   ?? '');
    final accNameCtrl = TextEditingController(text: _kycExtra['AccountName'] ?? '');
    final branchCtrl  = TextEditingController(text: _kycExtra['Branch']      ?? '');
    bool isSubmitting = false;
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {

          Future<void> handleSave() async {
            final fields = [nameCtrl, emailCtrl, mobileCtrl, addrCtrl,
                bankCtrl, accNoCtrl, accNameCtrl, branchCtrl];
            if (fields.any((c) => c.text.trim().isEmpty)) {
              setDialogState(() => dialogError = s.kycFieldsRequired);
              return;
            }
            setDialogState(() { isSubmitting = true; dialogError = null; });

            try {
              await SecureStorage.write('user_fullname', nameCtrl.text.trim());
              await SecureStorage.write('userEmail',      emailCtrl.text.trim());
              await SecureStorage.write('user_email',     emailCtrl.text.trim());
              await SecureStorage.write('user_mobile',    mobileCtrl.text.trim());
              await SecureStorage.write('user_address',   addrCtrl.text.trim());
              await SecureStorage.write('user_bank',        bankCtrl.text.trim());
              await SecureStorage.write('user_accountNo',   accNoCtrl.text.trim());
              await SecureStorage.write('user_accountName', accNameCtrl.text.trim());
              await SecureStorage.write('user_branch',      branchCtrl.text.trim());

              // TODO(backend): the FMS API has no Update/Edit-KYC endpoint yet
              // (see API_DOCUMENTATION.md). Once one exists, POST these same
              // fields to it here instead of only persisting them locally.

              setDialogState(() => isSubmitting = false);
              Navigator.of(ctx).pop();

              setState(() {
                _userData = {
                  ...(_userData ?? {}),
                  'Names':  nameCtrl.text.trim(),
                  'Email':  emailCtrl.text.trim(),
                  'Mobile': mobileCtrl.text.trim(),
                  'Add_1':  addrCtrl.text.trim(),
                };
                _kycExtra = {
                  'Bank':        bankCtrl.text.trim(),
                  'AccountNo':   accNoCtrl.text.trim(),
                  'AccountName': accNameCtrl.text.trim(),
                  'Branch':      branchCtrl.text.trim(),
                };
              });

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(s.kycSaved,
                      style: TextStyle(color: TSLColors.white)),
                  backgroundColor: _teal,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
              }
            } catch (e) {
              AppLogger.error('Edit KYC save failed', e);
              setDialogState(() {
                dialogError  = 'Could not save KYC details. Please try again.';
                isSubmitting = false;
              });
            }
          }

          return _buildKycDialog(
            ctx: ctx, s: s,
            card: card, border: border,
            txtP: txtP, txtS: txtS, txtH: txtH,
            isDark: isDark,
            nameCtrl: nameCtrl, emailCtrl: emailCtrl,
            mobileCtrl: mobileCtrl, addrCtrl: addrCtrl,
            bankCtrl: bankCtrl, accNoCtrl: accNoCtrl,
            accNameCtrl: accNameCtrl, branchCtrl: branchCtrl,
            isSubmitting: isSubmitting, dialogError: dialogError,
            onSave: handleSave,
          );
        },
      ),
    );
  }

  static Widget _buildKycDialog({
    required BuildContext ctx,
    required _PS s,
    required Color card, required Color border,
    required Color txtP, required Color txtS, required Color txtH,
    required bool isDark,
    required TextEditingController nameCtrl,
    required TextEditingController emailCtrl,
    required TextEditingController mobileCtrl,
    required TextEditingController addrCtrl,
    required TextEditingController bankCtrl,
    required TextEditingController accNoCtrl,
    required TextEditingController accNameCtrl,
    required TextEditingController branchCtrl,
    required bool isSubmitting, required String? dialogError,
    required Future<void> Function() onSave,
  }) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: TSLColors.teal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.badge_outlined,
                    color: TSLColors.teal, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.editKyc,
                    style: TextStyle(fontSize: 17,
                        fontWeight: FontWeight.bold, color: txtP)),
                Text('Update your KYC information',
                    style: TextStyle(fontSize: 11, color: txtH)),
              ])),
              GestureDetector(
                onTap: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: border, borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.close_rounded, size: 16, color: txtS),
                ),
              ),
            ]),

            const SizedBox(height: 24),

            if (dialogError != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.25)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: Colors.redAccent, size: 17),
                      const SizedBox(width: 8),
                      Expanded(child: Text(dialogError!,
                          style: const TextStyle(fontSize: 13,
                              color: Colors.redAccent, height: 1.45))),
                    ]),
              ),
              const SizedBox(height: 16),
            ],

            for (final field in [
              (s.fullName,          nameCtrl),
              (s.email,             emailCtrl),
              (s.mobile,            mobileCtrl),
              (s.address,           addrCtrl),
              (s.bankName,          bankCtrl),
              (s.accountNumber,     accNoCtrl),
              (s.accountHolderName, accNameCtrl),
              (s.branch,            branchCtrl),
            ]) ...[
              _pwLabelStatic(field.$1, txtH),
              const SizedBox(height: 6),
              _textFieldStatic(
                controller: field.$2, enabled: !isSubmitting,
                isDark: isDark, border: border, txtP: txtP, txtH: txtH,
              ),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 12),

            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border, width: 1.5),
                    ),
                    child: Center(child: Text(s.cancel,
                        style: TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w600, color: txtS))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: isSubmitting ? null : onSave,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                          colors: [TSLColors.teal, TSLColors.blue]),
                      boxShadow: [BoxShadow(
                          color: TSLColors.teal.withOpacity(0.35),
                          blurRadius: 14, offset: const Offset(0, 6))],
                    ),
                    child: Center(
                      child: isSubmitting
                          ? Row(mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(
                                    color: TSLColors.white, strokeWidth: 2)),
                            const SizedBox(width: 10),
                            Text(s.saving,
                                style: TextStyle(fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: TSLColors.white)),
                          ])
                          : Text(s.save,
                          style: TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: TSLColors.white,
                              letterSpacing: 0.4)),
                    ),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  static Widget _textFieldStatic({
    required TextEditingController controller,
    required bool enabled,
    required bool isDark,
    required Color border,
    required Color txtP,
    required Color txtH,
  }) => Container(
    decoration: BoxDecoration(
      color: isDark
          ? TSLColors.darkCard2.withOpacity(0.8)
          : TSLColors.lightBg.withOpacity(0.6),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: border),
    ),
    child: TextField(
      controller: controller,
      enabled: enabled,
      style: TextStyle(fontSize: 14, color: txtP),
      decoration: InputDecoration(
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
      ),
    ),
  );

  // ── Password dialog widget ────────────────────────────────────────────────
  static Widget _buildPasswordDialog({
    required BuildContext ctx,
    required _PS s,
    required Color card, required Color border,
    required Color txtP, required Color txtS, required Color txtH,
    required bool isDark,
    required TextEditingController currentPwCtrl,
    required TextEditingController newPwCtrl,
    required TextEditingController confirmPwCtrl,
    required bool obscureCurrent, required bool obscureNew, required bool obscureConfirm,
    required bool isSubmitting, required String? dialogError,
    required VoidCallback onToggleCurrent,
    required VoidCallback onToggleNew,
    required VoidCallback onToggleConfirm,
    required Future<void> Function() onSubmit,
  }) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: TSLColors.blue.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.lock_outline_rounded,
                    color: TSLColors.blue, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.changePassword,
                    style: TextStyle(fontSize: 17,
                        fontWeight: FontWeight.bold, color: txtP)),
                Text('Update your account password',
                    style: TextStyle(fontSize: 11, color: txtH)),
              ])),
              GestureDetector(
                onTap: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: border, borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.close_rounded, size: 16, color: txtS),
                ),
              ),
            ]),

            const SizedBox(height: 24),

            // Error banner
            if (dialogError != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.25)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: Colors.redAccent, size: 17),
                      const SizedBox(width: 8),
                      Expanded(child: Text(dialogError!,
                          style: const TextStyle(fontSize: 13,
                              color: Colors.redAccent, height: 1.45))),
                    ]),
              ),
              const SizedBox(height: 16),
            ],

            _pwLabelStatic(s.currentPassword, txtH),
            const SizedBox(height: 6),
            _pwFieldStatic(
              controller: currentPwCtrl, hint: s.currentPasswordHint,
              obscure: obscureCurrent, onToggle: onToggleCurrent,
              enabled: !isSubmitting, isDark: isDark,
              border: border, txtP: txtP, txtH: txtH,
            ),

            const SizedBox(height: 16),

            _pwLabelStatic(s.newPassword, txtH),
            const SizedBox(height: 6),
            _pwFieldStatic(
              controller: newPwCtrl, hint: s.newPasswordHint,
              obscure: obscureNew, onToggle: onToggleNew,
              enabled: !isSubmitting, isDark: isDark,
              border: border, txtP: txtP, txtH: txtH,
            ),

            const SizedBox(height: 16),

            _pwLabelStatic(s.confirmNewPassword, txtH),
            const SizedBox(height: 6),
            _pwFieldStatic(
              controller: confirmPwCtrl, hint: s.newPasswordHint,
              obscure: obscureConfirm, onToggle: onToggleConfirm,
              enabled: !isSubmitting, isDark: isDark,
              border: border, txtP: txtP, txtH: txtH,
            ),

            const SizedBox(height: 28),

            Row(children: [
              // Cancel
              Expanded(
                child: GestureDetector(
                  onTap: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border, width: 1.5),
                    ),
                    child: Center(child: Text(s.cancel,
                        style: TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w600, color: txtS))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Submit — TSL blue → teal gradient
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: isSubmitting ? null : onSubmit,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                          colors: [TSLColors.blue, TSLColors.teal]),
                      boxShadow: [BoxShadow(
                          color: TSLColors.blue.withOpacity(0.35),
                          blurRadius: 14, offset: const Offset(0, 6))],
                    ),
                    child: Center(
                      child: isSubmitting
                          ? Row(mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(
                                    color: TSLColors.white, strokeWidth: 2)),
                            const SizedBox(width: 10),
                            Text(s.changingPassword,
                                style: TextStyle(fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: TSLColors.white)),
                          ])
                          : Text(s.submit,
                          style: TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: TSLColors.white,
                              letterSpacing: 0.4)),
                    ),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  // ── Static password helpers ───────────────────────────────────────────────
  static Widget _pwLabelStatic(String text, Color color) => Text(text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: color, letterSpacing: 0.4));

  static Widget _pwFieldStatic({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    required bool enabled,
    required bool isDark,
    required Color border,
    required Color txtP,
    required Color txtH,
  }) => Container(
    decoration: BoxDecoration(
      color: isDark
          ? TSLColors.darkCard2.withOpacity(0.8)
          : TSLColors.lightBg.withOpacity(0.6),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: border),
    ),
    child: TextField(
      controller: controller,
      obscureText: obscure,
      enabled: enabled,
      style: TextStyle(fontSize: 14, color: txtP),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 13, color: txtH),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 18, color: txtH,
          ),
          onPressed: onToggle,
        ),
      ),
    ),
  );

  // Non-static wrappers kept for backward compat
  Widget _pwLabel(String text, Color color) => _pwLabelStatic(text, color);
  Widget _pwField({
    required TextEditingController controller, required String hint,
    required bool obscure, required VoidCallback onToggle,
    required bool enabled, required bool isDark,
    required Color border, required Color txtP, required Color txtH,
  }) => _pwFieldStatic(
    controller: controller, hint: hint, obscure: obscure,
    onToggle: onToggle, enabled: enabled, isDark: isDark,
    border: border, txtP: txtP, txtH: txtH,
  );

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>();
    context.watch<LocaleProvider>();

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(children: [
        _buildDecorativeBackground(),
        SafeArea(
          child: _isLoading
              ? _buildLoadingState()
              : _errorMessage.isNotEmpty
              ? _buildErrorState()
              : _buildContent(),
        ),
      ]),
    );
  }

  Widget _buildDecorativeBackground() => AnimatedBuilder(
    animation: _pulseAnimation,
    builder: (_, __) => CustomPaint(
      painter: _BlobPainter(_pulseAnimation.value, _dark),
      child: const SizedBox.expand(),
    ),
  );

  Widget _buildLoadingState() => AnimatedBuilder(
    animation: _shimmerController,
    builder: (_, __) => SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 24),
        Center(child: _shimmerBox(110, 110, radius: 55)),
        const SizedBox(height: 20),
        Center(child: _shimmerBox(200, 26)),
        const SizedBox(height: 10),
        Center(child: _shimmerBox(110, 16)),
        const SizedBox(height: 36),
        ...List.generate(4, (_) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _shimmerBox(double.infinity, 74, radius: 18),
        )),
      ]),
    ),
  );

  Widget _shimmerBox(double w, double h, {double radius = 12}) {
    final t    = _shimmerController.value;
    final shimA = _dark
        ? TSLColors.black.withOpacity(0.6)
        : const Color(0xFFA8D8C2);
    final shimB = _dark
        ? TSLColors.black.withOpacity(0.35)
        : const Color(0xFFD4EFE4);
    return Container(
      width: w, height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment(-1.0 + t * 2, 0),
          end: Alignment(t * 2, 0),
          colors: [shimA, shimB, shimA],
        ),
      ),
    );
  }

  Widget _buildErrorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _card.withOpacity(0.65),
            border: Border.all(color: Colors.red.withOpacity(0.3), width: 2),
            boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1),
                blurRadius: 20, spreadRadius: 4)],
          ),
          child: const Icon(Icons.error_outline_rounded,
              size: 56, color: Colors.redAccent),
        ),
        const SizedBox(height: 24),
        Text('Something went wrong',
            style: TextStyle(fontSize: 22,
                fontWeight: FontWeight.bold, color: _accent)),
        const SizedBox(height: 12),
        Text(_errorMessage, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14,
                color: Colors.red, height: 1.6)),
        const SizedBox(height: 32),
        _primaryButton('Try Again', _fetchUserProfile),
      ]),
    ),
  );

  Widget _buildContent() {
    final s = _s;
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(children: [
          _buildHeroHeader(s),
          _buildKycBanner(s),
          const SizedBox(height: 12),
          _buildQuickStats(s),
          const SizedBox(height: 28),
          _sectionLabel(s.accountInfo),
          const SizedBox(height: 12),
          _buildInfoCard(s),
          const SizedBox(height: 28),
          _sectionLabel(s.actions),
          const SizedBox(height: 12),
          _buildActions(s),
          const SizedBox(height: 40),
        ]),
      ),
    );
  }

  Widget _buildHeroHeader(_PS s) {
    final name     = _userData?['Names'] ?? 'Account Holder';
    final initials = name.trim().isNotEmpty
        ? name.trim().split(' ').take(2).map((w) => w[0]).join().toUpperCase()
        : '??';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        // Header gradient: TSL blue tint
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: _dark
              ? [TSLColors.blue.withOpacity(0.29), TSLColors.teal.withOpacity(0.23)]
              : [TSLColors.blue.withOpacity(0.40), TSLColors.teal.withOpacity(0.40)],
        ),
        border: Border.all(color: _teal.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: _teal.withOpacity(0.35),
            blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: Column(children: [
        Stack(alignment: Alignment.bottomRight, children: [
          Container(
            width: 96, height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: TSLColors.white.withOpacity(0.15),
              border: Border.all(
                  color: TSLColors.white.withOpacity(0.4), width: 3),
              boxShadow: [BoxShadow(
                  color: TSLColors.white.withOpacity(0.12),
                  blurRadius: 20, spreadRadius: 4)],
            ),
            child: Center(child: Text(initials,
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold,
                    color: TSLColors.white, letterSpacing: 2))),
          ),
          // Online dot — TSL teal
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: TSLColors.teal,
              border: Border.all(color: _teal, width: 2.5),
            ),
            child: Icon(Icons.check, size: 12, color: TSLColors.white),
          ),
        ]),
        const SizedBox(height: 16),
        Text(name, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold,
                color: TSLColors.white, letterSpacing: 0.4)),
        const SizedBox(height: 4),
        Text('${s.individual} • ${s.member}',
            style: TextStyle(fontSize: 13,
                color: TSLColors.white.withOpacity(0.72), letterSpacing: 0.3)),
        const SizedBox(height: 16),
        // Status badge — TSL teal
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: TSLColors.teal,
            boxShadow: [BoxShadow(
                color: TSLColors.teal.withOpacity(0.45),
                blurRadius: 14, offset: const Offset(0, 5))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: TSLColors.white)),
            const SizedBox(width: 7),
            Text('${s.accountStatus}: ${_accountStatus ?? s.active}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                    color: TSLColors.white, letterSpacing: 0.4)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildQuickStats(_PS s) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(children: [
      _statChip(s.individual, s.accountType, Icons.account_balance_outlined),
      const SizedBox(width: 10),
      _statChip('TSL', s.member, Icons.shield_outlined),
      const SizedBox(width: 10),
      _statChip(s.active, s.status, Icons.verified_outlined),
    ]),
  );

  Widget _statChip(String value, String label, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: _card.withOpacity(_dark ? 0.55 : 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _teal.withOpacity(0.15)),
        boxShadow: [BoxShadow(color: _teal.withOpacity(0.08),
            blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(children: [
        Icon(icon, size: 20, color: _teal),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.bold, color: _txtP)),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9, color: _txtH, letterSpacing: 0.4)),
      ]),
    ),
  );

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(children: [
      Container(width: 3, height: 14,
          decoration: BoxDecoration(color: _accent,
              borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text.toUpperCase(), style: TextStyle(fontSize: 10,
          fontWeight: FontWeight.w700, color: _txtH, letterSpacing: 2.0)),
    ]),
  );

  Widget _buildInfoCard(_PS s) {
    final fields = [
      _InfoField(Icons.person_outline_rounded,   s.fullName,    _userData?['Names']  ?? s.notProvided, _teal),
      _InfoField(Icons.mail_outline_rounded,      s.email,       _userData?['Email']  ?? s.notProvided, _accent),
      _InfoField(Icons.phone_outlined,            s.mobile,      _userData?['Mobile'] ?? s.notProvided, _teal),
      _InfoField(Icons.badge_outlined,            'NIDA Number', _nida                ?? s.notProvided, _accent),
      _InfoField(Icons.location_on_outlined,      s.address,     _userData?['Add_1']  ?? s.notProvided, _accent),
      _InfoField(Icons.account_balance_outlined,  s.bankName,
          _kycExtra['Bank']?.isNotEmpty == true ? _kycExtra['Bank']! : s.notProvided, _teal),
      _InfoField(Icons.pin_outlined,               s.accountNumber,
          _kycExtra['AccountNo']?.isNotEmpty == true ? _kycExtra['AccountNo']! : s.notProvided, _accent),
      _InfoField(Icons.badge_outlined,            s.accountHolderName,
          _kycExtra['AccountName']?.isNotEmpty == true ? _kycExtra['AccountName']! : s.notProvided, _teal),
      _InfoField(Icons.alt_route_outlined,        s.branch,
          _kycExtra['Branch']?.isNotEmpty == true ? _kycExtra['Branch']! : s.notProvided, _accent),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _border),
          boxShadow: [BoxShadow(
              color: _teal.withOpacity(_dark ? 0.06 : 0.12),
              blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Column(
          children: List.generate(fields.length, (i) => Column(children: [
            _infoRow(fields[i], i),
            if (i < fields.length - 1)
              Divider(height: 1, indent: 72, color: _div),
          ])),
        ),
      ),
    );
  }

  Widget _infoRow(_InfoField f, int index) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 350 + index * 90),
    curve: Curves.easeOut,
    builder: (_, val, child) => Opacity(opacity: val,
        child: Transform.translate(offset: Offset(18 * (1 - val), 0),
            child: child)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: f.color.withOpacity(_dark ? 0.12 : 0.10),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(f.icon, color: f.color, size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.label, style: TextStyle(fontSize: 11, color: _txtH,
              letterSpacing: 0.4, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(f.value, style: TextStyle(fontSize: 15, color: _txtP,
              fontWeight: FontWeight.w600)),
        ])),
        Icon(Icons.chevron_right_rounded,
            size: 18, color: _txtS.withOpacity(0.4)),
      ]),
    ),
  );

  Widget _buildActions(_PS s) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(children: [
      _primaryButton(s.editKyc, _showEditKycDialog),
      const SizedBox(height: 12),
      _changePasswordButton(s),
      const SizedBox(height: 12),
      _secondaryButton(s.refreshData, _fetchUserProfile),
    ]),
  );

  Widget _changePasswordButton(_PS s) => GestureDetector(
    onTap: _showChangePasswordDialog,
    child: Container(
      width: double.infinity, height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        // Change password button: TSL blue → teal gradient, both modes
        gradient: LinearGradient(
          colors: [TSLColors.blue, TSLColors.teal],
        ),
        boxShadow: [BoxShadow(
            color: TSLColors.blue.withOpacity(0.32),
            blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.lock_reset_rounded, size: 18, color: TSLColors.white),
        const SizedBox(width: 8),
        Text(s.changePassword, style: TextStyle(fontSize: 15,
            fontWeight: FontWeight.w700, color: TSLColors.white,
            letterSpacing: 0.5)),
      ]),
    ),
  );

  Widget _primaryButton(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity, height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        // Primary action button: TSL teal → blue gradient
        gradient: LinearGradient(
            colors: [TSLColors.teal, TSLColors.blue]),
        boxShadow: [BoxShadow(
            color: _accent.withOpacity(0.38),
            blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Center(child: Text(label, style: TextStyle(fontSize: 15,
          fontWeight: FontWeight.w700, color: TSLColors.white,
          letterSpacing: 0.6))),
    ),
  );

  Widget _secondaryButton(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity, height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: _card,
        border: Border.all(color: _teal.withOpacity(0.4), width: 1.5),
        boxShadow: [BoxShadow(color: _teal.withOpacity(0.08),
            blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.refresh_rounded, size: 18, color: _teal),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 15,
            fontWeight: FontWeight.w600, color: _teal, letterSpacing: 0.4)),
      ]),
    ),
  );
}

// ── Helpers ───────────────────────────────────────────────────────────────────
class _InfoField {
  final IconData icon;
  final String   label;
  final String   value;
  final Color    color;
  const _InfoField(this.icon, this.label, this.value, this.color);
}

class _BlobPainter extends CustomPainter {
  final double pulse;
  final bool   dark;
  _BlobPainter(this.pulse, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    void blob(Offset c, double r, Color col) {
      final opacity = dark ? 0.12 : 0.20;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [col.withOpacity(opacity), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r * pulse, paint);
    }
    // Blobs now use TSL brand colours
    blob(Offset(size.width * 0.85, size.height * 0.08),
        size.width * 0.5, TSLColors.blue);
    blob(Offset(size.width * 0.1,  size.height * 0.5),
        size.width * 0.45, TSLColors.teal);
    blob(Offset(size.width * 0.6,  size.height * 0.9),
        size.width * 0.38, TSLColors.teal);
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.pulse != pulse || old.dark != dark;
}