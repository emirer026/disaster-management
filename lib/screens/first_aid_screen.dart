import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'responders_screen.dart';

/// İlk yardım asistanı: ne olduğunu yaz ya da seç, adım adım ne yapacağını göster.
/// Tüm içerik uygulamanın içinde; internet olmadan çalışır.
/// Bilgiler ilk yardım eğitiminin yerine geçmez.

class FirstAidTopic {
  const FirstAidTopic({
    required this.title,
    required this.summary,
    required this.icon,
    required this.keywords,
    required this.steps,
    required this.donts,
    required this.callIf,
    this.critical = false,
    this.metronome = false,
  });

  final String title;
  final String summary;
  final IconData icon;

  /// Arama için anahtar kelimeler (Türkçe karakterler olmadan da eşleşir).
  final List<String> keywords;
  final List<String> steps;
  final List<String> donts;
  final List<String> callIf;

  /// Hayati durum mu? (listede önce ve kırmızı gösterilir)
  final bool critical;

  /// Kalp masajı için bası ritmi gösterilsin mi?
  final bool metronome;
}

const List<FirstAidTopic> firstAidTopics = [
  FirstAidTopic(
    title: 'Kalp masajı (KPR)',
    summary: 'Bilinci yok ve normal nefes almıyor',
    icon: Icons.favorite,
    critical: true,
    metronome: true,
    keywords: ['kpr', 'kalp', 'masaj', 'nefes almiyor', 'nefes yok', 'kalp durmasi', 'canlandirma'],
    steps: [
      '112\'yi ara ya da birine arat; telefonu hoparlöre al.',
      'Kişiyi sert ve düz bir zemine sırt üstü yatır.',
      'Bir elinin topuğunu göğsün ortasına koy, diğer elini üstüne kenetle.',
      'Kollarını dirseklerden bükmeden, 5–6 cm derinlikte, dakikada 100–120 kez bastır.',
      'Her basıdan sonra göğsün tamamen geri gelmesine izin ver.',
      'Eğitimliysen 30 basıdan sonra 2 kurtarıcı nefes ver; değilsen durmadan bastırmaya devam et.',
      'Ekipler gelene ya da kişi normal nefes alana kadar bırakma. Defibrilatör (OED) gelirse sesli talimatlarına uy.',
    ],
    donts: [
      'Bası aralarında uzun süre durma.',
      'Kişi normal nefes almaya başladıysa bastırmaya devam etme; yan yatır ve izle.',
    ],
    callIf: ['Her zaman. Kalp masajına başlamadan önce ya da başlarken 112\'yi ara.'],
  ),
  FirstAidTopic(
    title: 'Kanama',
    summary: 'Kesik, derin yara, durmayan kan',
    icon: Icons.water_drop,
    critical: true,
    keywords: ['kanama', 'kan', 'kesik', 'yara', 'kaniyor', 'kesildi', 'cam'],
    steps: [
      'Eldiven ya da temiz bir poşet varsa eline geçir.',
      'Temiz bir bezle yaranın üstüne doğrudan ve sıkıca bastır.',
      'Kan bezden geçerse bezi kaldırma, üstüne yenisini koyup bastırmaya devam et.',
      'Kanama azalınca bezi bir sargıyla sıkıca sabitle.',
      'Kol ya da bacakta durmayan ağır kanamada eğitimliysen yaranın üst tarafına turnike uygula ve saatini not et.',
      'Kişiyi yatır, üstünü ört ve yanından ayrılma.',
    ],
    donts: [
      'Yaraya saplanmış cismi çıkarma; etrafını destekleyerek sabitle.',
      'Bastırdığın bezi kontrol etmek için kaldırma.',
    ],
    callIf: [
      'Kan fışkırıyorsa ya da bastırmana rağmen durmuyorsa.',
      'Kişi soluk, terli ya da bilinci bulanıksa.',
    ],
  ),
  FirstAidTopic(
    title: 'Boğulma (bir şey kaçtı)',
    summary: 'Nefes alamıyor, konuşamıyor, öksüremiyor',
    icon: Icons.no_food,
    critical: true,
    keywords: ['bogul', 'bogaz', 'kacti', 'yutkun', 'tikandi', 'tikanma', 'heimlich', 'nefes alamiyor'],
    steps: [
      'Öksürebiliyorsa öksürmeye devam etmesini söyle.',
      'Öksüremiyor ya da konuşamıyorsa onu öne doğru eğ.',
      'Avuç içinle iki kürek kemiği arasına 5 kez sertçe vur.',
      'Çıkmadıysa arkasına geç; yumruğunu göbeğin biraz üstüne koy, diğer elinle kavrayıp içeri ve yukarı doğru 5 kez çek.',
      'Cisim çıkana kadar 5 sırt vuruşu ve 5 karın baskısını sırayla tekrarla.',
      'Bilincini kaybederse 112\'yi ara ve kalp masajına başla.',
    ],
    donts: [
      'Göremediğin cismi çıkarmak için ağzına körlemesine parmak sokma.',
      'Öksürebilen kişiye sırt vuruşu ya da karın baskısı yapma.',
    ],
    callIf: ['Cisim çıkmıyorsa ya da kişi bilincini kaybederse.', 'Karın baskısı uygulandıysa, sonrasında da kontrol ettir.'],
  ),
  FirstAidTopic(
    title: 'Bilinç kaybı',
    summary: 'Seslenince cevap vermiyor',
    icon: Icons.airline_seat_flat,
    critical: true,
    keywords: ['bilinc', 'bayil', 'baygin', 'cevap vermiyor', 'uyanmiyor', 'kendinde degil'],
    steps: [
      'Omuzlarından hafifçe sarsıp yüksek sesle seslen.',
      'Cevap yoksa 112\'yi ara ya da arat.',
      'Başını hafifçe geriye eğip çenesini kaldırarak hava yolunu aç.',
      '10 saniye boyunca göğsünün inip kalkmasına bak, nefesini dinle.',
      'Normal nefes alıyorsa yan yatır (derlenme pozisyonu) ve nefesini sürekli izle.',
      'Normal nefes almıyorsa kalp masajına başla.',
    ],
    donts: [
      'Bilinci kapalı kişiye su ya da yiyecek verme.',
      'Kolonya, soğan koklatarak ayıltmaya çalışma.',
    ],
    callIf: ['Her bilinç kaybında.'],
  ),
  FirstAidTopic(
    title: 'Sıkışma ve ezilme',
    summary: 'Enkaz ya da ağır bir şeyin altında kaldı',
    icon: Icons.domain_disabled,
    critical: true,
    keywords: ['sikisma', 'sikisti', 'ezilme', 'ezildi', 'enkaz', 'altinda kaldi', 'goçuk', 'gocuk'],
    steps: [
      'Önce kendi güvenliğine bak; hasarlı yapıya girme.',
      'Kişiyle konuş, sakin kalmasını ve fazla hareket etmemesini söyle.',
      'Uzun süredir sıkışmışsa ağırlığı kaldırmadan önce ekiplere haber ver; ani kaldırmak tehlikeli olabilir.',
      'Ulaşabildiğin bir kanama varsa bezle bastır.',
      'Üşümemesi için üstünü ört, ekipler gelene kadar yanında kal.',
    ],
    donts: [
      'Tek başına enkazı kazmaya ya da kişiyi çekip çıkarmaya çalışma.',
      'Sıkışan bölgeyi zorla oynatma.',
    ],
    callIf: ['Her zaman. Uygulamadan "Biri enkaz altında" bildir.'],
  ),
  FirstAidTopic(
    title: 'Kırık şüphesi',
    summary: 'Şekil bozukluğu, şiddetli ağrı, şişlik',
    icon: Icons.accessibility_new,
    keywords: ['kirik', 'kemik', 'cikik', 'burkul', 'dustu', 'dusme', 'kol', 'bacak'],
    steps: [
      'Yaralı bölgeyi hareket ettirme, olduğu gibi bırak.',
      'Bölgeyi iki yanından karton, katlanmış battaniye ya da giysiyle destekleyerek sabitle.',
      'Açık yara varsa üstünü temiz bir bezle ört.',
      'Şişlik için buzu bir beze sarıp 20 dakikayı geçmeyecek şekilde uygula.',
      'Boyun ya da sırt yaralanması şüphesinde kişiyi hiç kıpırdatma.',
    ],
    donts: [
      'Kemiği yerine oturtmaya ya da düzeltmeye çalışma.',
      'Buzu doğrudan cilde koyma.',
    ],
    callIf: ['Kemik dışarı çıkmışsa, boyun ya da sırt etkilendiyse, kol veya bacak soğuk ve morsa.'],
  ),
  FirstAidTopic(
    title: 'Yanık',
    summary: 'Ateş, sıcak su, elektrik, kimyasal',
    icon: Icons.local_fire_department,
    keywords: ['yanik', 'yandi', 'sicak su', 'ates', 'haslandi', 'kaynar'],
    steps: [
      'Yanan bölgeyi en az 20 dakika serin akan suyun altında tut.',
      'Şişmeden önce yüzük, saat gibi sıkan eşyaları çıkar.',
      'Yanığın üstünü streç film ya da temiz, nemli bir bezle gevşekçe ört.',
      'Kişiyi sıcak tut; yanığı soğuturken üşütme.',
    ],
    donts: [
      'Buz, diş macunu, yoğurt ya da yağ sürme.',
      'Su toplamış kabarcıkları patlatma.',
      'Yanığa yapışmış giysiyi çekip çıkarma.',
    ],
    callIf: [
      'Yanık geniş bir alandaysa ya da yüz, el, eklem veya cinsel bölgedeyse.',
      'Elektrik ya da kimyasal yanığıysa, yaralı çocuk ya da yaşlıysa.',
    ],
  ),
  FirstAidTopic(
    title: 'Dumandan etkilenme',
    summary: 'Öksürük, nefes darlığı, baş dönmesi',
    icon: Icons.air,
    keywords: ['duman', 'gaz', 'zehirlen', 'nefes darligi', 'oksuruk', 'karbonmonoksit', 'soba'],
    steps: [
      'Kendini tehlikeye atmadan kişiyi hemen temiz havaya çıkar.',
      'Sıkan giysilerini gevşet.',
      'Yarı oturur pozisyonda dinlendir, nefesini izle.',
      'Bilinci kapanırsa yan yatır; nefes almıyorsa kalp masajına başla.',
    ],
    donts: [
      'Gaz kokan ortamda ışık açma, çakmak yakma.',
      'Dumanla dolu bir yere hazırlıksız girme.',
    ],
    callIf: ['Nefes darlığı, ses kısıklığı ya da ağızda is varsa.', 'Baş ağrısı ve bulantı geçmiyorsa.'],
  ),
  FirstAidTopic(
    title: 'Şok',
    summary: 'Soluk, soğuk terli cilt, hızlı nabız',
    icon: Icons.thermostat,
    keywords: ['sok', 'soluk', 'terli', 'titriyor', 'nabiz', 'fenalasti'],
    steps: [
      'Kişiyi sırt üstü yatır.',
      'Kırık ya da yaralanma yoksa bacaklarını hafifçe yukarı kaldır.',
      'Üstünü ört, sıcak tut.',
      'Kanama gibi görünen bir neden varsa ona müdahale et.',
      'Yanından ayrılma, konuşarak sakinleştir.',
    ],
    donts: ['Yiyecek ya da içecek verme.', 'Kişiyi yalnız bırakma.'],
    callIf: ['Şok belirtisi gördüğün her durumda.'],
  ),
];

/// Türkçe karakterleri sadeleştirir; "kırık" ile "kirik" aynı eşleşsin.
String _fold(String text) {
  const map = {'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u', 'â': 'a', 'î': 'i', 'û': 'u'};
  final lower = text.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
  final buffer = StringBuffer();
  for (final ch in lower.split('')) {
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString();
}

/// Yazılan cümleye en uygun konuları bulur.
List<FirstAidTopic> searchTopics(String query) {
  final q = _fold(query.trim());
  if (q.isEmpty) return const [];
  final scored = <FirstAidTopic, int>{};
  for (final topic in firstAidTopics) {
    var score = 0;
    if (_fold(topic.title).contains(q)) score += 3;
    for (final k in topic.keywords) {
      if (q.contains(k) || k.contains(q)) score += 2;
    }
    for (final word in q.split(RegExp(r'\s+'))) {
      if (word.length >= 3 && topic.keywords.any((k) => k.startsWith(word) || word.startsWith(k))) {
        score += 1;
      }
    }
    if (score > 0) scored[topic] = score;
  }
  final list = scored.keys.toList()..sort((a, b) => scored[b]!.compareTo(scored[a]!));
  return list;
}

// ---------------------------------------------------------------------------
// Ana ekran
// ---------------------------------------------------------------------------

class FirstAidScreen extends StatefulWidget {
  const FirstAidScreen({super.key});

  @override
  State<FirstAidScreen> createState() => _FirstAidScreenState();
}

class _FirstAidScreenState extends State<FirstAidScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _open(FirstAidTopic topic) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => FirstAidTopicScreen(topic: topic)));
  }

  void _submit(String text) {
    final results = searchTopics(text);
    if (results.isNotEmpty) _open(results.first);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text;
    final results = searchTopics(query);
    return Scaffold(
      appBar: AppBar(title: const Text('İlk yardım asistanı')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _CallPanel(),
          const SizedBox(height: 16),
          TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: _submit,
            decoration: InputDecoration(
              hintText: 'Ne oldu? Örneğin "kolu kanıyor"',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Temizle',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_query.clear),
                    ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          if (query.trim().isNotEmpty) ...[
            const SectionTitle('Bulunanlar'),
            if (results.isEmpty)
              const Panel(
                color: AppColors.warningSoft,
                child: Text(
                  'Bununla ilgili bir konu bulamadım. Durum ciddiyse hemen 112\'yi ara; '
                  'aşağıdaki konulardan birini de seçebilirsin.',
                  style: TextStyle(height: 1.4),
                ),
              ),
            for (final t in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TopicRow(topic: t, onTap: () => _open(t)),
              ),
          ],
          const SectionTitle('Hayati durumlar'),
          _TopicGrid(
            topics: firstAidTopics.where((t) => t.critical).toList(),
            onTap: _open,
          ),
          const SectionTitle('Diğer durumlar'),
          _TopicGrid(
            topics: firstAidTopics.where((t) => !t.critical).toList(),
            onTap: _open,
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(Icons.wifi_off, size: 18, color: AppColors.muted),
              SizedBox(width: 8),
              Expanded(
                child: Text('İnternet olmadan da çalışır.',
                    style: TextStyle(color: AppColors.muted)),
              ),
            ],
          ),
          const NoteText('Bilgiler ilk yardım eğitiminin yerine geçmez.'),
        ],
      ),
    );
  }
}

class _CallPanel extends StatelessWidget {
  const _CallPanel();

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: AppColors.emergencySoft,
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.emergency),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Hayati tehlike varsa önce 112\'yi ara.',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => showMessage(context, 'Demo: arama yapılmaz. Uygulamada 112 aranır.'),
            child: const Text('112\'yi ara'),
          ),
        ],
      ),
    );
  }
}

class _TopicGrid extends StatelessWidget {
  const _TopicGrid({required this.topics, required this.onTap});

  final List<FirstAidTopic> topics;
  final ValueChanged<FirstAidTopic> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final t in topics)
              SizedBox(width: width, child: _TopicTile(topic: t, onTap: () => onTap(t))),
          ],
        );
      },
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.topic, required this.onTap});

  final FirstAidTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = topic.critical ? AppColors.emergency : AppColors.info;
    final soft = topic.critical ? AppColors.emergencySoft : AppColors.infoSoft;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 128),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: Icon(topic.icon, color: color),
                ),
                const SizedBox(height: 12),
                Text(topic.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 4),
                Text(topic.summary,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic, required this.onTap});

  final FirstAidTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = topic.critical ? AppColors.emergency : AppColors.info;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: color, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(topic.icon, color: color, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topic.title,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(topic.summary, style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Konu ekranı
// ---------------------------------------------------------------------------

class FirstAidTopicScreen extends StatefulWidget {
  const FirstAidTopicScreen({super.key, required this.topic});

  final FirstAidTopic topic;

  @override
  State<FirstAidTopicScreen> createState() => _FirstAidTopicScreenState();
}

class _FirstAidTopicScreenState extends State<FirstAidTopicScreen> {
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final color = topic.critical ? AppColors.emergency : AppColors.info;
    return Scaffold(
      appBar: AppBar(title: Text(topic.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Row(
              children: [
                Icon(topic.icon, color: Colors.white, size: 40),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(topic.title,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                      Text(topic.summary, style: const TextStyle(color: Colors.white, fontSize: 16)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (topic.metronome) ...[
            const SizedBox(height: 16),
            const _CprMetronome(),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Adım adım', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                Text('${_done.length} / ${topic.steps.length}',
                    style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          for (var i = 0; i < topic.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _StepCard(
                number: i + 1,
                text: topic.steps[i],
                done: _done.contains(i),
                onTap: () => setState(() {
                  if (!_done.remove(i)) _done.add(i);
                }),
              ),
            ),
          const SizedBox(height: 12),
          _ListPanel(
            title: 'Yapma',
            icon: Icons.cancel,
            color: AppColors.emergency,
            background: AppColors.emergencySoft,
            items: topic.donts,
          ),
          const SizedBox(height: 12),
          _ListPanel(
            title: 'Hemen 112\'yi ara',
            icon: Icons.phone_in_talk,
            color: AppColors.warning,
            background: AppColors.warningSoft,
            items: topic.callIf,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showMessage(context, 'Demo: arama yapılmaz. Uygulamada 112 aranır.'),
                  icon: const Icon(Icons.phone),
                  label: const Text('112'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.emergency),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const ResponderCallScreen())),
                  icon: const Icon(Icons.directions_run),
                  label: const Text('Müdahaleci çağır'),
                ),
              ),
            ],
          ),
          const NoteText('Bilgiler ilk yardım eğitiminin yerine geçmez.'),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.text, required this.done, required this.onTap});

  final int number;
  final String text;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      child: Material(
        color: done ? AppColors.safeSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: done ? AppColors.safe : AppColors.hairline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: done ? AppColors.safe : AppColors.primary,
                  child: done
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : Text('$number',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(text, style: const TextStyle(fontSize: 16, height: 1.4)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListPanel extends StatelessWidget {
  const _ListPanel({
    required this.title,
    required this.icon,
    required this.color,
    required this.background,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Color background;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in items) BulletLine(item),
        ],
      ),
    );
  }
}

/// Kalp masajı ritmi: dakikada yaklaşık 110 bası.
class _CprMetronome extends StatefulWidget {
  const _CprMetronome();

  @override
  State<_CprMetronome> createState() => _CprMetronomeState();
}

class _CprMetronomeState extends State<_CprMetronome> {
  Timer? _timer;
  int _count = 0;
  int _cycles = 0;
  bool _beat = false;

  bool get _running => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _timer = null);
      return;
    }
    setState(() {
      _count = 0;
      _cycles = 0;
      _timer = Timer.periodic(const Duration(milliseconds: 545), (_) {
        if (!mounted) return;
        setState(() {
          _beat = !_beat;
          _count++;
          if (_count > 30) {
            _count = 1;
            _cycles++;
          }
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        children: [
          const Text('Bası ritmi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const Text('Her yanıp sönmede bir kez bastır (dakikada ~110).',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          AnimatedScale(
            scale: _running && _beat ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 120),
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _running ? AppColors.emergency : AppColors.track,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _running ? '$_count' : 'Bas',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: _running ? Colors.white : AppColors.text,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _running
                ? (_count >= 28
                    ? 'Eğitimliysen 30\'dan sonra 2 nefes ver'
                    : '30 basıdan $_count · tur ${_cycles + 1}')
                : 'Başlatınca sayaç ve ritim çalışır',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _running ? AppColors.text : AppColors.emergency,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _toggle,
            icon: Icon(_running ? Icons.stop : Icons.play_arrow),
            label: Text(_running ? 'Durdur' : 'Ritmi başlat'),
          ),
        ],
      ),
    );
  }
}
