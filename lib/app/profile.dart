import 'dart:convert';
import 'dart:typed_data';

import 'image_thumbnail.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/backup_io.dart';
import '../core/database.dart';
import '../l10n/app_localizations.dart';

/// Profile is a local preference, included in financial backups. No account,
/// remote avatar URL, email verification or storage permission is required.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.db,
    this.onContinue,
    this.pickPhoto,
    this.onLanguage,
    this.createStarterAccounts = true,
  });
  final Ledger db;
  final Future<void> Function()? onContinue;
  final Future<Uint8List?> Function()? pickPhoto;

  /// Optional language switch offered during first-run onboarding.
  final ValueChanged<String>? onLanguage;

  /// The onboarding flow creates the first account on its own screen. Other
  /// callers keep the existing starter-account behaviour.
  final bool createStarterAccounts;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final name = TextEditingController(), email = TextEditingController();
  final form = GlobalKey<FormState>();
  Uint8List? photo;
  bool loading = true, busy = false;
  String? error;
  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    if (widget.onContinue == null || !widget.createStarterAccounts) {
      _load();
    } else {
      loading = false;
    }
  }

  Future<void> _load() async {
    try {
      final rows = await widget.db.rows(
        "SELECT key,value FROM settings WHERE key IN ('profile_name','profile_email','profile_photo')",
      );
      final values = {for (final row in rows) row['key']: row['value']};
      if (!mounted) return;
      name.text = values['profile_name'] ?? '';
      email.text = values['profile_email'] ?? '';
      final encoded = values['profile_photo'] as String?;
      if (encoded != null && encoded.isNotEmpty) {
        try {
          photo = base64Decode(encoded);
        } on FormatException {
          // A damaged thumbnail must not block editing the rest of the profile.
          photo = null;
        }
      }
      setState(() {
        loading = false;
        error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error = s.failed;
        });
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Uint8List? bytes;
      if (widget.pickPhoto != null) {
        bytes = await widget.pickPhoto!();
      } else {
        final files = await FilePicker.pickFiles(
          dialogTitle: s.profilePhoto,
          type: FileType.image,
        );
        if (files.isEmpty) return;
        bytes = await readBackupDocument(
          files.first.uri,
          maxBytes: maxPhotoBytes,
        );
      }
      if (bytes == null) return;
      final png = await pngThumbnail(bytes, 512);
      if (mounted) setState(() => photo = png);
    } catch (_) {
      if (mounted) setState(() => error = s.profilePhotoError);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.db.transaction(() async {
        if (widget.onContinue != null && !widget.createStarterAccounts) {
          await widget.db.setting('welcome_completed', 'false');
        }
        await widget.db.setting('profile_name', name.text.trim());
        await widget.db.setting('profile_email', email.text.trim());
        await widget.db.setting(
          'profile_photo',
          photo == null ? '' : base64Encode(photo!),
        );
        if (widget.onContinue != null && widget.createStarterAccounts) {
          // Only a genuinely empty new ledger receives starter accounts.
          // Existing users and restored accounts are never rewritten.
          final existing = await widget.db.rows(
            'SELECT id FROM accounts LIMIT 1',
          );
          if (existing.isEmpty) {
            await widget.db.account('Bank', 0, kind: 'Bank', preferred: true);
            await widget.db.account('Cash', 0, kind: 'Cash');
          }
          await widget.db.setting('welcome_completed', 'true');
        }
      });
      if (!mounted) return;
      if (widget.onContinue != null) {
        await widget.onContinue!();
      } else {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) setState(() => error = s.failed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _avatar(BuildContext context) {
    final scope = GlassScope.of(context);
    final accent = scope.skin.accent;
    final initials = name.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    final fallback = initials.isEmpty
        ? Icon(Icons.person_outline_rounded, size: 44, color: scope.link)
        : Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                initials,
                style: glassText(
                  32,
                  weight: FontWeight.w600,
                  color: scope.link,
                ),
              ),
            ),
          );
    return Center(
      child: GlassTap(
        label: s.profilePhoto,
        onTap: busy ? null : _photo,
        child: Stack(
          children: [
            Container(
              width: 108,
              height: 108,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accent.withValues(alpha: .45)),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: .1),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: ClipOval(
                child: ColoredBox(
                  color: Color.alphaBlend(
                    accent.withValues(alpha: .14),
                    scope.light ? Colors.white : scope.skin.paper,
                  ),
                  child: photo == null
                      ? fallback
                      : Image.memory(
                          photo!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallback,
                        ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scope.light ? scope.link : accent,
                  border: Border.all(
                    width: 2,
                    color: scope.light ? scope.lightCanvas : scope.skin.canvas,
                  ),
                ),
                child: const Icon(
                  Icons.camera_alt_outlined,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    int? maxLength,
    TextCapitalization? capitalization,
    TextInputAction? action,
    VoidCallback? onSubmitted,
    VoidCallback? onChanged,
    bool email = false,
  }) {
    return GlassPanel(
      light: true,
      radius: 17,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: glassText(
              12,
              family: 'Inter',
              color: GlassScope.of(context).secondaryInk,
            ),
          ),
          TextFormField(
            controller: controller,
            enabled: !busy,
            maxLength: maxLength,
            keyboardType: keyboardType,
            textCapitalization: capitalization ?? TextCapitalization.none,
            textInputAction: action,
            onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
            onChanged: onChanged == null ? null : (_) => onChanged(),
            validator: validator,
            cursorColor: GlassScope.of(context).link,
            style: glassText(16, color: GlassScope.of(context).ink),
            decoration: GlassInputDecoration(
              isDense: true,
              counterText: '',
              contentPadding: const EdgeInsets.only(top: 4),
              suffixIcon: email
                  ? Icon(
                      Icons.mail_outline,
                      size: 19,
                      color: GlassScope.of(context).secondaryInk,
                    )
                  : Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: GlassScope.of(context).secondaryInk,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final accent = scope.light ? scope.link : scope.skin.accent;
    final body = loading
        ? Center(child: CircularProgressIndicator(color: scope.link))
        : Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                _avatar(context),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(foregroundColor: scope.link),
                    onPressed: busy ? null : _photo,
                    child: Text(
                      s.profilePhoto,
                      textAlign: TextAlign.center,
                      style: glassText(
                        14,
                        weight: FontWeight.w600,
                        color: scope.link,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _field(
                  context,
                  controller: name,
                  label: s.displayName,
                  maxLength: 80,
                  capitalization: TextCapitalization.words,
                  action: widget.onContinue == null
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onChanged: () => setState(() {}),
                  onSubmitted: () {
                    if (widget.onContinue != null &&
                        name.text.trim().isNotEmpty) {
                      _save();
                    }
                  },
                  validator: (value) =>
                      (value?.trim().isEmpty ?? true) ? s.failed : null,
                ),
                if (widget.onContinue == null) const SizedBox(height: 12),
                if (widget.onContinue == null)
                  _field(
                    context,
                    controller: email,
                    label: s.emailOptional,
                    keyboardType: TextInputType.emailAddress,
                    maxLength: 254,
                    email: true,
                    validator: (value) =>
                        value!.trim().isEmpty ||
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(value.trim())
                        ? null
                        : s.profileEmailError,
                  ),
                const SizedBox(height: 16),
                Text(
                  s.profileLocalHelp,
                  style: glassText(
                    13,
                    family: 'Inter',
                    color: scope.secondaryInk,
                  ),
                ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        error!,
                        style: glassText(13, color: scope.negative),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy || name.text.trim().isEmpty ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 56),
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: scope.ink.withValues(alpha: .10),
                    disabledForegroundColor: scope.secondaryInk,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    s.save,
                    style: glassText(16, weight: FontWeight.w600),
                  ),
                ),
                if (busy) LinearProgressIndicator(color: scope.link),
                const SizedBox(height: 32),
              ],
            ),
          );
    return GlassCanvas(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          automaticallyImplyLeading: widget.onContinue == null,
          backgroundColor: Colors.transparent,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.onContinue == null ? s.editProfile : s.welcomeToPaisaro,
            ),
          ),
          actions: [
            if (widget.onLanguage != null)
              PopupMenuButton<String>(
                tooltip: s.language,
                initialValue: Localizations.localeOf(context).languageCode,
                onSelected: widget.onLanguage,
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'en', child: Text(s.english)),
                  PopupMenuItem(value: 'hi', child: Text(s.hindi)),
                ],
                icon: const Icon(Icons.translate_rounded),
              ),
          ],
        ),
        body: body,
      ),
    );
  }
}
