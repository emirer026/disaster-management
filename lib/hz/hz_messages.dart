import 'package:flutter/material.dart';

import 'hz_data.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_widgets.dart';

// Telefon numarasıyla mesajlaşma: sohbet listesi, yeni mesaj penceresi ve
// sohbet ekranı. Vatandaş uygulaması ve yetkili paneli ortak kullanır.

/// AFAD kanalı + telefonla başlatılan sohbetler.
class ConversationList extends StatelessWidget {
  const ConversationList({super.key, this.showAfad = true});

  final bool showAfad;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final afad = s.afad;
    final rows = <Widget>[
      if (showAfad)
        _ConversationRow(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: C.rose50, borderRadius: BorderRadius.circular(16)),
            child: const Icon(Lu.shield, size: 24, color: C.rose600),
          ),
          title: afad.name,
          time: afad.time,
          preview: afad.messages.isEmpty ? 'Henüz duyuru yok' : afad.messages.last.text,
          unread: afad.unread,
          onTap: () => s.openChat('c2'),
        ),
      for (final c in s.dmChats)
        _ConversationRow(
          leading: InitialsAvatar(HzState.initialsOf(c.otherName), size: 48, radius: 16, bg: C.stone100, fg: C.stone700),
          title: c.otherName,
          time: c.time,
          preview: c.lastText.isEmpty ? formatPhone(c.otherPhone) : c.lastText,
          unread: c.unread,
          onTap: () => s.openDmById(c.id),
        ),
    ];
    if (rows.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: whiteCard(26),
        child: Text('Henüz sohbet yok. "Yeni mesaj" ile telefon numarası yazarak başla.',
            textAlign: TextAlign.center, style: ts(Fs.sm, c: C.stone500)),
      );
    }
    return DividedCard(radius: 26, children: rows);
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.leading,
    required this.title,
    required this.time,
    required this.preview,
    required this.unread,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String time;
  final String preview;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: null,
      hoverColor: op(C.stone50, 70),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.sm, w: w7)),
                      ),
                      const SizedBox(width: 8),
                      Text(time, style: ts(Fs.x11, c: C.stone400)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            if (unread > 0) ...[
              const SizedBox(width: 14),
              Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.rose500, borderRadius: BorderRadius.circular(99)),
                child: Text('$unread', style: ts(Fs.x11, w: w7, c: C.white, h: 1)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Yeni mesaj" düğmesi.
class NewMessageButton extends StatelessWidget {
  const NewMessageButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => showNewMessageSheet(context),
      pressScale: 0.95,
      child: Pill(
        color: C.stone900,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Lu.plus, size: 14, color: C.white),
            const SizedBox(width: 6),
            Text('Yeni mesaj', style: ts(Fs.xs, w: w7, c: C.white)),
          ],
        ),
      ),
    );
  }
}

/// Telefon numarası sorup sohbeti açan pencere.
Future<void> showNewMessageSheet(BuildContext context, {String initialPhone = ''}) {
  final s = hzOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.transparent,
    barrierColor: op(C.stone950, 40),
    builder: (_) => HzScope(notifier: s, child: _NewMessageSheet(initialPhone: initialPhone)),
  );
}

class _NewMessageSheet extends StatefulWidget {
  const _NewMessageSheet({required this.initialPhone});

  final String initialPhone;

  @override
  State<_NewMessageSheet> createState() => _NewMessageSheetState();
}

class _NewMessageSheetState extends State<_NewMessageSheet> {
  late final TextEditingController _phone = TextEditingController(text: widget.initialPhone);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await hzOf(context).startDmByPhone(_phone.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            decoration: BoxDecoration(
              color: C.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: Sh.x2l,
            ),
            child: Material(
              color: C.white,
              child: VStack(gap: 16, children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Telefonla mesaj'.toUpperCase(),
                              style: ts(Fs.xs, w: w7, c: C.emerald600, ls: wider(Fs.xs))),
                          const SizedBox(height: 2),
                          Text('Yeni mesaj', style: ts(Fs.lg, w: w7)),
                        ],
                      ),
                    ),
                    Pressable(
                      onTap: () => Navigator.of(context).pop(),
                      pressScale: null,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                        child: const Icon(Lu.x, size: 16, color: C.stone600),
                      ),
                    ),
                  ],
                ),
                Text('Akım\'a kayıtlı birinin telefon numarasını yaz; sohbet hemen açılır.',
                    style: ts(Fs.xs, c: C.stone500, h: 1.625)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      const Icon(Lu.phone, size: 16, color: C.stone400),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _phone,
                          autofocus: true,
                          keyboardType: TextInputType.phone,
                          onSubmitted: (_) => _start(),
                          style: ts(Fs.base, w: w6, c: C.stone800),
                          cursorColor: C.stone800,
                          decoration: InputDecoration.collapsed(
                            hintText: '05xx xxx xx xx',
                            hintStyle: ts(Fs.base, c: C.stone400),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: C.rose50, borderRadius: BorderRadius.circular(12)),
                    child: Text(_error!, style: ts(Fs.xs, w: w5, c: C.rose700)),
                  ),
                Pressable(
                  onTap: _busy ? null : _start,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _busy ? C.stone300 : C.stone900,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_busy ? Lu.clock : Lu.send, size: 16, color: C.white),
                        const SizedBox(width: 8),
                        Text(_busy ? 'Aranıyor...' : 'Sohbeti başlat', style: ts(Fs.sm, w: w6, c: C.white)),
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Telefonla açılan birebir sohbet.
class DmChatView extends StatelessWidget {
  const DmChatView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final chat = s.openDm;
    final name = chat?.otherName ?? '';
    final phone = chat?.otherPhone ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: op(C.white, 90),
            border: const Border(bottom: BorderSide(color: C.stone100)),
          ),
          child: Row(
            children: [
              Pressable(
                onTap: s.closeDm,
                pressScale: null,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                  child: const Icon(Lu.arrowLeft, size: 16, color: C.stone700),
                ),
              ),
              const SizedBox(width: 12),
              InitialsAvatar(HzState.initialsOf(name), size: 36, radius: 12, bg: C.stone100, fg: C.stone700),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.sm, w: w7)),
                    Text(formatPhone(phone),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.x11, w: w5, c: C.emerald600)),
                  ],
                ),
              ),
              if (phone.isNotEmpty)
                Pressable(
                  onTap: () => s.dial(phone),
                  pressScale: 0.95,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: C.emerald50, shape: BoxShape.circle),
                    child: const Icon(Lu.phone, size: 16, color: C.emerald700),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            reverse: true,
            padding: const EdgeInsets.all(16),
            children: [
              for (final m in s.dmMessages.reversed) ...[
                ChatBubble(m),
                const SizedBox(height: 12),
              ],
              if (s.dmMessages.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Text('Henüz mesaj yok. İlk mesajı sen gönder.',
                      textAlign: TextAlign.center, style: ts(Fs.xs, c: C.stone400)),
                ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              for (final q in quickReplies) ...[
                if (q != quickReplies.first) const SizedBox(width: 8),
                Pressable(
                  onTap: () => s.sendDm(q),
                  pressScale: null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: C.white,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: op(C.stone200, 70)),
                      boxShadow: Sh.sm,
                    ),
                    child: Text(q, style: ts(Fs.xs, w: w5, c: C.stone700)),
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: C.white,
            border: Border(top: BorderSide(color: C.stone100)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(99)),
                  child: HzField(
                    controller: s.chatDraft,
                    hint: 'Mesaj yaz...',
                    onSubmitted: (_) => s.sendDm(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Pressable(
                onTap: s.sendDm,
                pressScale: 0.95,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: C.stone900, shape: BoxShape.circle),
                  child: const Icon(Lu.send, size: 16, color: C.white),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Mesaj balonu.
class ChatBubble extends StatelessWidget {
  const ChatBubble(this.m, {super.key});

  final ChatMessage m;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!m.mine && m.sender.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: Text(m.sender, style: ts(Fs.x11, w: w6, c: C.stone400)),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * 0.82),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: m.mine ? C.stone900 : C.white,
                boxShadow: m.mine ? null : Sh.chip,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(m.mine ? 16 : 6),
                  bottomRight: Radius.circular(m.mine ? 6 : 16),
                ),
              ),
              child: Text(m.text, style: ts(Fs.sm, c: m.mine ? C.white : C.stone800, h: 1.625)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(m.time, style: ts(Fs.x10, c: C.stone400)),
          ),
        ],
      ),
    );
  }
}
