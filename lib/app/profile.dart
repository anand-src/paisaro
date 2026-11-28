import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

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
  });
  final Ledger db;
  final Future<void> Function()? onContinue;
  final Future<Uint8List?> Function()? pickPhoto;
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
    if (widget.onContinue == null) {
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
      if (encoded != null && encoded.isNotEmpty) photo = base64Decode(encoded);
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
        bytes = await readBackupDocument(files.first.uri);
      }
      if (bytes == null) return;
      // Decode only small local images, then store a bounded PNG thumbnail so
      // a multi-megapixel photo cannot make every backup expensive.
      if (bytes.length > 8 * 1024 * 1024) throw const FormatException();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      ui.ImageDescriptor? descriptor;
      ui.Codec? codec;
      ui.Image? image;
      try {
        descriptor = await ui.ImageDescriptor.encoded(buffer);
        final scale = descriptor.width > descriptor.height
            ? descriptor.width
            : descriptor.height;
        if (scale > 20000) throw const FormatException();
        codec = await descriptor.instantiateCodec(
          targetWidth: scale > 512
              ? (descriptor.width * 512 ~/ scale).clamp(1, 512)
              : descriptor.width,
          targetHeight: scale > 512
              ? (descriptor.height * 512 ~/ scale).clamp(1, 512)
              : descriptor.height,
        );
        image = (await codec.getNextFrame()).image;
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) throw const FormatException();
        if (mounted) setState(() => photo = png.buffer.asUint8List());
      } finally {
        image?.dispose();
        codec?.dispose();
        descriptor?.dispose();
        buffer.dispose();
      }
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
        await widget.db.setting('profile_name', name.text.trim());
        await widget.db.setting('profile_email', email.text.trim());
        await widget.db.setting(
          'profile_photo',
          photo == null ? '' : base64Encode(photo!),
        );
        if (widget.onContinue != null) {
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: widget.onContinue == null,
      title: Text(
        widget.onContinue == null ? s.localProfile : s.welcomeToPaisaro,
      ),
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: form,
            child: ListView(
              padding: Brand.inset,
              children: [
                const SizedBox(height: 16),
                Center(
                  child: ClipOval(
                    child: SizedBox(
                      width: 96,
                      height: 96,
                      child: photo == null
                          ? ColoredBox(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: const Icon(Icons.person_outline, size: 48),
                            )
                          : Image.memory(
                              photo!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.person_outline, size: 48),
                            ),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: busy ? null : _photo,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(s.profilePhoto),
                ),
                if (photo != null)
                  TextButton(
                    onPressed: busy ? null : () => setState(() => photo = null),
                    child: Text(s.delete),
                  ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  enabled: !busy,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: widget.onContinue == null
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onFieldSubmitted: (_) {
                    if (widget.onContinue != null &&
                        name.text.trim().isNotEmpty) {
                      _save();
                    }
                  },
                  decoration: InputDecoration(labelText: s.displayName),
                  validator: (value) =>
                      (value?.trim().isEmpty ?? true) ? s.failed : null,
                ),
                if (widget.onContinue == null) const SizedBox(height: 16),
                if (widget.onContinue == null)
                  TextFormField(
                    controller: email,
                    enabled: !busy,
                    maxLength: 254,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: s.emailOptional),
                    validator: (value) =>
                        value!.trim().isEmpty ||
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(value.trim())
                        ? null
                        : s.profileEmailError,
                  ),
                const SizedBox(height: 24),
                Text(
                  s.profileLocalHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy || name.text.trim().isEmpty ? null : _save,
                  child: Text(
                    widget.onContinue == null ? s.save : s.continueLabel,
                  ),
                ),
                if (busy) const LinearProgressIndicator(),
                const SizedBox(height: 32),
              ],
            ),
          ),
  );
}
