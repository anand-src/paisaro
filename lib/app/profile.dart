import 'dart:convert';
import 'dart:typed_data';

import 'image_thumbnail.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/backup_io.dart';
import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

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

  Widget _avatar(BuildContext context, {required bool glass}) {
    final skin = GlassScope.of(context).skin;
    final size = glass ? 78.0 : 96.0;
    final circle = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: photo == null
            ? ColoredBox(
                color: glass
                    ? skin.accent.withValues(alpha: 0.35)
                    : Theme.of(context).colorScheme.primaryContainer,
                child: Center(
                  child: glass && name.text.trim().isNotEmpty
                      ? Text(
                          name.text
                              .trim()
                              .split(RegExp(r'\s+'))
                              .where((part) => part.isNotEmpty)
                              .take(2)
                              .map((part) => part.substring(0, 1))
                              .join()
                              .toUpperCase(),
                          style: glassText(
                            31,
                            weight: FontWeight.w600,
                            spacing: -0.18,
                          ),
                        )
                      : Icon(
                          Icons.person_outline,
                          size: glass ? 36 : 48,
                          color: glass ? Colors.white : null,
                        ),
                ),
              )
            : Image.memory(
                photo!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.person_outline, size: 48),
              ),
      ),
    );
    if (!glass) return Center(child: circle);
    return SizedBox(
      height: 140,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 138,
              height: 138,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
            ),
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
              ),
            ),
            GestureDetector(onTap: busy ? null : _photo, child: circle),
            Positioned(
              right: 24,
              bottom: 32,
              child: GestureDetector(
                onTap: busy ? null : _photo,
                child: Container(
                  width: 29,
                  height: 29,
                  decoration: BoxDecoration(
                    color: skin.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.106),
                    ),
                  ),
                  child: const Center(
                    child: GlassGlyph('g035ba9179', size: 16),
                  ),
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
    if (widget.onContinue != null) {
      return TextFormField(
        controller: controller,
        enabled: !busy,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textCapitalization: capitalization ?? TextCapitalization.none,
        textInputAction: action,
        onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
        onChanged: onChanged == null ? null : (_) => onChanged(),
        decoration: InputDecoration(labelText: label),
        validator: validator,
      );
    }
    return GlassPanel(
      light: true,
      radius: 17,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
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
            style: glassText(15),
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
    final glass = widget.onContinue == null;
    final skin = GlassScope.of(context).skin;
    final body = loading
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: form,
            child: ListView(
              padding: glass
                  ? const EdgeInsets.fromLTRB(20, 14, 20, 24)
                  : Brand.inset,
              children: [
                if (!glass) const SizedBox(height: 16),
                _avatar(context, glass: glass),
                if (glass)
                  Center(
                    child: TextButton(
                      onPressed: busy ? null : _photo,
                      child: Text(
                        s.profilePhoto,
                        style: glassText(
                          13.5,
                          weight: FontWeight.w500,
                          color: GlassScope.of(context).link,
                        ),
                      ),
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: busy ? null : _photo,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(s.profilePhoto),
                  ),
                const SizedBox(height: 14),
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
                if (glass) const SizedBox(height: 14),
                if (glass)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      s.profileLocalHelp,
                      style: glassText(
                        12.5,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                        spacing: 0.01,
                      ),
                    ),
                  )
                else
                  Text(
                    s.profileLocalHelp,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        error!,
                        style: glass
                            ? glassText(
                                12.5,
                                family: 'Inter',
                                color: GlassScope.of(context).negative,
                              )
                            : TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                if (glass)
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: FilledButton(
                      onPressed: busy || name.text.trim().isEmpty
                          ? null
                          : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: skin.accent,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const GlassGlyph('g38e28494f', size: 20),
                          const SizedBox(width: 9),
                          Text(
                            s.save,
                            style: glassText(
                              16,
                              family: 'DM',
                              weight: FontWeight.w600,
                              spacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  FilledButton(
                    onPressed: busy || name.text.trim().isEmpty ? null : _save,
                    child: Text(s.save),
                  ),
                if (busy) const LinearProgressIndicator(),
                const SizedBox(height: 32),
              ],
            ),
          );
    return Scaffold(
      backgroundColor: glass ? Colors.transparent : null,
      appBar: AppBar(
        automaticallyImplyLeading: widget.onContinue == null,
        backgroundColor: glass ? Colors.transparent : null,
        title: Text(
          widget.onContinue == null ? s.editProfile : s.welcomeToPaisaro,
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
      body: glass ? GlassCanvas(child: body) : body,
    );
  }
}
