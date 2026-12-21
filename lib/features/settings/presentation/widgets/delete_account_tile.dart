import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/settings/data/account_deletion_service.dart';

class DeleteAccountTile extends StatefulWidget {
  const DeleteAccountTile({super.key});
  @override
  State<DeleteAccountTile> createState() => _DeleteAccountTileState();
}

class _DeleteAccountTileState extends State<DeleteAccountTile> {
  bool _busy = false;
  bool get _arabic => WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar';

  Future<void> _open() async {
    final ar = _arabic;
    final service = AccountDeletionService();
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) return;
    _PasswordField.password = '';
    setState(() => _busy = true);
    try {
      final projects = await service.preview();
      if (!mounted) return;
      setState(() => _busy = false);
      final choices = <String, String>{};
      final targets = <String, String>{};
      for (final project in projects) {
        choices[project.id] = project.targets.isEmpty ? 'delete' : 'transfer';
        if (project.targets.isNotEmpty) targets[project.id] = project.targets.first['uid']!;
      }
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(builder: (context, setState) => AlertDialog(
          title: Text(ar ? 'حذف الحساب' : 'Delete account'),
          content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ar ? 'سيتم حذف بيانات حسابك. المشاريع المشتركة تحتاج نقل الملكية أو حذفها صراحةً.' : 'Your account data will be deleted. Shared projects must be transferred or explicitly deleted.'),
              const SizedBox(height: 12),
              for (final project in projects) ...[
                Text(project.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (project.targets.isNotEmpty) DropdownButton<String>(
                  value: choices[project.id] == 'delete' ? 'delete' : (targets[project.id] ?? project.targets.first['uid']),
                  isExpanded: true,
                  items: [
                    ...project.targets.map((target) => DropdownMenuItem(value: target['uid'], child: Text(ar ? 'نقل إلى ${target['name']}' : 'Transfer to ${target['name']}'))),
                    DropdownMenuItem(value: 'delete', child: Text(ar ? 'حذف المشروع والفريق' : 'Delete project and team')),
                  ],
                  onChanged: (value) => setState(() {
                    if (value == 'delete') { choices[project.id] = 'delete'; } else { choices[project.id] = 'transfer'; targets[project.id] = value!; }
                  }),
                ) else Text(ar ? 'سيتم حذف المشروع تلقائياً لأنه لا يوجد أعضاء آخرون.' : 'This project will be deleted automatically because it has no other active members.'),
                const SizedBox(height: 8),
              ],
              if (projects.any((p) => p.targets.isNotEmpty && choices[p.id] == 'delete'))
                Text(ar ? 'تحذير: الفريق سيفقد المشروع المحدد نهائياً.' : 'Warning: the team will permanently lose each selected project.', style: TextStyle(color: context.appColors.error)),
              const SizedBox(height: 12),
              Text(ar ? 'اكتب كلمة المرور لتأكيد تسجيل الدخول مجدداً:' : 'Enter your password to confirm a recent sign-in:'),
              const SizedBox(height: 8),
              _PasswordField(key: ValueKey(user.uid)),
            ],
          ))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(ar ? 'إلغاء' : 'Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(ar ? 'حذف الحساب' : 'Delete account')),
          ],
        )),
      );
      final password = _PasswordField.password;
      _PasswordField.password = '';
      if (approved != true || !mounted) return;
      if (user.providerData.any((provider) => provider.providerId == 'password')) {
        final email = user.email;
        if (email == null || password.isEmpty) throw StateError('RECENT_LOGIN_REQUIRED');
        await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: password));
      } else if (user.providerData.any((provider) => provider.providerId == 'google.com')) {
        final google = await GoogleSignIn.instance.authenticate();
        await user.reauthenticateWithCredential(GoogleAuthProvider.credential(idToken: google.authentication.idToken));
      } else {
        throw StateError('RECENT_LOGIN_REQUIRED');
      }
      final actions = projects.map((project) => <String, Object?>{
        'projectId': project.id,
        'action': choices[project.id] ?? (project.targets.isEmpty ? 'delete' : 'transfer'),
        if (choices[project.id] != 'delete' && targets[project.id] != null) 'targetUid': targets[project.id],
      }).toList();
      setState(() => _busy = true);
      await service.delete(actions);
      await auth.signOut();
      if (mounted) setState(() => _busy = false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      final code = error.toString();
      final message = code.contains('RECENT_LOGIN_REQUIRED')
          ? (ar ? 'تعذر تأكيد تسجيل الدخول. سجّل الدخول مجدداً وحاول مرة أخرى.' : 'Recent sign-in required. Sign in again and retry.')
          : code.contains('OWNED_PROJECTS_NEED_ACTION')
              ? (ar ? 'اختر نقل ملكية كل مشروع مشترك أو حذفه.' : 'Choose transfer or deletion for each shared project.')
              : code.contains('INVALID_TRANSFER_TARGET')
                  ? (ar ? 'عضو النقل لم يعد مؤهلاً. أعد فتح الخيارات.' : 'That member can no longer receive ownership. Reopen the choices.')
                  : code.contains('DELETION_IN_PROGRESS')
                      ? (ar ? 'عملية حذف الحساب قيد التنفيذ بالفعل.' : 'Account deletion is already in progress.')
                      : (ar ? 'تعذر حذف الحساب الآن. حاول مرة أخرى لاحقاً.' : 'Account deletion could not finish. Please retry later.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = _arabic;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: _busy ? null : _open,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, border: Border.all(color: Theme.of(context).colorScheme.outline), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Icon(Icons.delete_outline, color: context.appColors.error, size: 22), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ar ? 'حذف الحساب' : 'Delete account', style: TextStyle(fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w500, color: context.appColors.error)),
            Text(ar ? 'إدارة المشاريع ثم حذف حسابك نهائياً.' : 'Manage shared projects, then permanently delete your account.', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ])), if (_busy) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) else Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ]),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({super.key});
  static String password = '';
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}
class _PasswordFieldState extends State<_PasswordField> {
  @override
  Widget build(BuildContext context) => TextField(
    obscureText: true,
    onChanged: (value) => _PasswordField.password = value,
    decoration: InputDecoration(labelText: WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar' ? 'كلمة المرور' : 'Password'),
  );
}
