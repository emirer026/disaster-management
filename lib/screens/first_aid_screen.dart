import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

class _FirstAidTopic {
  const _FirstAidTopic(this.title, this.keywords, this.steps);
  final String title;
  final List<String> keywords;
  final List<String> steps;
}

/// Şimdilik hazır cevaplar. Gerçek uygulamada burada yapay zekâ cevap verecek.
const List<_FirstAidTopic> _topics = [
  _FirstAidTopic('Kanama', ['kanama', 'kan', 'kesik'], [
    'Önce 112\'yi ara ya da birine aratın.',
    'Eldiven ya da poşet varsa eline geçir.',
    'Temiz bir bezle yaranın üstüne doğrudan ve sıkıca bastır, bırakma.',
    'Kan bezden geçerse bezi kaldırma, üstüne yenisini koyup bastırmaya devam et.',
    'Kırık şüphesi yoksa yaralı bölgeyi kalp hizasından yukarı kaldır.',
    'Turnikeyi yalnızca eğitimliysen ve kol ya da bacaktan durmayan çok ağır kanamada kullan.',
  ]),
  _FirstAidTopic('Kırık şüphesi', ['kırık', 'kirik', 'kemik', 'burkul'], [
    'Yaralı bölgeyi hareket ettirme, düzeltmeye çalışma.',
    'Bölgeyi bulduğu pozisyonda, iki yanından destekleyerek sabitle.',
    'Açık yara varsa üstünü temiz bir bezle ört.',
    'Şişliğe bezle sarılmış soğuk uygulayabilirsin, buzu doğrudan cilde koyma.',
    'Boyun ya da sırt yaralanması şüphesinde yaralıyı hiç kıpırdatma, 112\'yi ara.',
  ]),
  _FirstAidTopic('Yanık', ['yanık', 'yanik', 'yandı', 'yandi'], [
    'Yanan bölgeyi en az 20 dakika serin akan suyun altında tut.',
    'Buz, diş macunu, yoğurt ya da krem sürme.',
    'Yanığa yapışan giysiyi çekip çıkarma.',
    'Yüzük, saat gibi sıkan eşyaları şişmeden çıkar.',
    'Üstünü temiz ve nemli bir örtüyle ört. Büyük yanıkta 112\'yi ara.',
  ]),
  _FirstAidTopic('Bilinç kaybı', ['bilinç', 'bilinc', 'bayıl', 'bayil', 'baygın'], [
    'Omuzlarından hafifçe sarsıp yüksek sesle seslen.',
    'Cevap yoksa 112\'yi ara.',
    'Nefes alıyorsa yan yatır (koma pozisyonu) ve nefesini izle.',
    'Nefes almıyorsa ve eğitimliysen kalp masajına başla.',
  ]),
  _FirstAidTopic('Dumandan etkilenme', ['duman', 'gaz', 'nefes'], [
    'Kişiyi hemen temiz havaya çıkar.',
    'Sıkan giysilerini gevşet.',
    'Nefes darlığı, öksürük ya da baş dönmesi geçmiyorsa 112\'yi ara.',
  ]),
];

class _Message {
  const _Message(this.fromUser, this.text, [this.steps = const []]);
  final bool fromUser;
  final String text;
  final List<String> steps;
}

/// Yapay zekâ ile ilk yardım desteği.
class FirstAidScreen extends StatefulWidget {
  const FirstAidScreen({super.key});

  @override
  State<FirstAidScreen> createState() => _FirstAidScreenState();
}

class _FirstAidScreenState extends State<FirstAidScreen> {
  final TextEditingController _input = TextEditingController();
  final List<_Message> _messages = [
    const _Message(false, 'Merhaba. Ne oldu? Aşağıdan bir konu seç ya da kısaca yaz.'),
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  _FirstAidTopic? _findTopic(String text) {
    final lower = text.toLowerCase();
    for (final topic in _topics) {
      for (final word in topic.keywords) {
        if (lower.contains(word)) return topic;
      }
    }
    return null;
  }

  void _ask(String text) {
    final question = text.trim();
    if (question.isEmpty) return;
    final topic = _findTopic(question);
    setState(() {
      _messages.add(_Message(true, question));
      if (topic == null) {
        _messages.add(const _Message(false,
            'Bunu anlayamadım. Kanama, kırık, yanık, bilinç kaybı ya da duman gibi kısa yaz. '
            'Hayati tehlike varsa hemen 112\'yi ara.'));
      } else {
        _messages.add(_Message(false, '${topic.title} için yapman gerekenler:', topic.steps));
      }
    });
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İlk yardım asistanı')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.warningSoft,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: const Text(
              'Hayati tehlike varsa önce 112\'yi ara. Bu demoda cevaplar hazır metindir; '
              'gerçek uygulamada yapay zekâ cevaplayacak.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final m in _messages)
                  Align(
                    alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxWidth: 340),
                      decoration: BoxDecoration(
                        color: m.fromUser ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.text,
                            style: TextStyle(
                              color: m.fromUser ? Colors.white : AppColors.text,
                              fontWeight: m.steps.isEmpty ? FontWeight.w500 : FontWeight.w800,
                            ),
                          ),
                          for (var i = 0; i < m.steps.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('${i + 1}. ${m.steps[i]}',
                                  style: const TextStyle(height: 1.35)),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final t in _topics)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(label: Text(t.title), onPressed: () => _ask(t.title)),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: const InputDecoration(hintText: 'Ne oldu? Kısaca yaz'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _ask(_input.text),
                    icon: const Icon(Icons.send),
                    tooltip: 'Gönder',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
