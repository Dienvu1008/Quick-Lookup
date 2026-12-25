import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/desktop.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';

/// Windows settings: hotkey, how the selection is read, tray and start at
/// sign-in.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Hotkey? _draft;
  String? _hotkeyMessage;
  StartupState? _startup;

  @override
  void initState() {
    super.initState();
    ref.read(desktopProvider).startup().then((s) {
      if (mounted) setState(() => _startup = s);
    });
  }

  Future<void> _save(AppSettings next) =>
      ref.read(settingsProvider.notifier).save(next);

  Future<void> _applyHotkey(AppSettings s, Hotkey h, AppLocalizations l) async {
    if (!h.isValid) {
      setState(() => _hotkeyMessage = l.hotkeyInvalid);
      return;
    }
    final status = await ref
        .read(desktopProvider)
        .configure(s.copyWith(hotkey: h), (
          open: l.trayOpen,
          clipboard: l.trayClipboard,
          settings: l.settingsTitle,
          quit: l.trayQuit,
          tooltip: l.appTitle,
        ));
    if (!mounted) return;
    if (status == HotkeyStatus.ok) {
      unawaited(_save(s.copyWith(hotkey: h)));
    } else {
      // Put the saved hotkey back.
      await ref.read(desktopProvider).configure(s, (
        open: l.trayOpen,
        clipboard: l.trayClipboard,
        settings: l.settingsTitle,
        quit: l.trayQuit,
        tooltip: l.appTitle,
      ));
    }
    setState(
      () => _hotkeyMessage = switch (status) {
        HotkeyStatus.ok => l.hotkeyOk(h.label),
        HotkeyStatus.inUse => l.hotkeyInUse(h.label),
        _ => l.hotkeyInvalid,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider).value;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.settingsTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final h = _draft ?? s.hotkey;
    void setMod(int flag, bool on) => setState(
      () =>
          _draft = Hotkey(on ? h.modifiers | flag : h.modifiers & ~flag, h.key),
    );
    final startup = _startup;
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.hotkeyTitle, style: theme.textTheme.titleMedium),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (flag, name) in const [
                (Hotkey.control, 'Ctrl'),
                (Hotkey.alt, 'Alt'),
                (Hotkey.shift, 'Shift'),
                (Hotkey.win, 'Win'),
              ])
                FilterChip(
                  key: Key('mod-$name'),
                  label: Text(name),
                  selected: h.modifiers & flag != 0,
                  onSelected: (on) => setMod(flag, on),
                ),
              const SizedBox(width: 8),
              DropdownButton<int>(
                key: const Key('hotkey-key'),
                value: h.key,
                items: [
                  for (final k in Hotkey.keys)
                    DropdownMenuItem(value: k, child: Text(Hotkey.keyName(k))),
                ],
                onChanged: (k) =>
                    setState(() => _draft = Hotkey(h.modifiers, k ?? h.key)),
              ),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('apply-hotkey'),
                onPressed: () => _applyHotkey(s, h, l),
                child: Text(l.apply),
              ),
            ],
          ),
          Text(
            _hotkeyMessage ?? h.label,
            key: const Key('hotkey-message'),
            style: theme.textTheme.bodySmall,
          ),
          const Divider(height: 32),
          Text(l.captureTitle, style: theme.textTheme.titleMedium),
          RadioGroup<CaptureMethod>(
            groupValue: s.capture,
            onChanged: (m) {
              if (m == null) return;
              final next = s.copyWith(capture: m);
              _save(next);
            },
            child: Column(
              children: [
                for (final (m, title, hint) in [
                  (CaptureMethod.auto, l.captureAuto, l.captureAutoHint),
                  (CaptureMethod.uia, l.captureUia, l.captureUiaHint),
                  (CaptureMethod.copy, l.captureCopy, l.captureCopyHint),
                  (
                    CaptureMethod.clipboard,
                    l.captureClipboard,
                    l.captureClipboardHint,
                  ),
                ])
                  RadioListTile<CaptureMethod>(
                    key: Key('capture-${m.name}'),
                    value: m,
                    title: Text(title),
                    subtitle: Text(hint),
                  ),
              ],
            ),
          ),
          const Divider(height: 32),
          SwitchListTile(
            key: const Key('keep-in-tray'),
            title: Text(l.keepInTray),
            subtitle: Text(l.keepInTrayHint),
            value: s.keepInTray,
            onChanged: (on) => _save(s.copyWith(keepInTray: on)),
          ),
          if (startup != null)
            SwitchListTile(
              key: const Key('start-at-sign-in'),
              title: Text(l.startAtSignIn),
              subtitle: Text(
                startup.packaged ? l.startupPackaged : l.startAtSignInHint,
              ),
              value: startup.enabled,
              onChanged: startup.packaged
                  ? null
                  : (on) async {
                      final ok = await ref.read(desktopProvider).setStartup(on);
                      final now = await ref.read(desktopProvider).startup();
                      if (mounted) setState(() => _startup = now);
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l.actionFailed)));
                      }
                    },
            ),
        ],
      ),
    );
  }
}
