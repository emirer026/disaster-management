import 'package:flutter/widgets.dart';

import 'hz_style.dart';

// Uygulamanın tüm içerik verisi (Gemini Canvas kodundan birebir).

/// Pexels fotoğrafları.
class Photos {
  static const _q = '?auto=compress&cs=tinysrgb';
  static const familyHome = 'https://images.pexels.com/photos/3875141/pexels-photo-3875141.jpeg$_q&w=900';
  static const familyCozy = 'https://images.pexels.com/photos/8120338/pexels-photo-8120338.jpeg$_q&w=900';
  static const emergencyBag = 'https://images.pexels.com/photos/6694800/pexels-photo-6694800.jpeg$_q&w=900';
  static const survivalGear = 'https://images.pexels.com/photos/34693951/pexels-photo-34693951.jpeg$_q&w=900';
  static const firstAid = 'https://images.pexels.com/photos/31837694/pexels-photo-31837694.jpeg$_q&w=900';
  static const firstAidClean = 'https://images.pexels.com/photos/40973227/pexels-photo-40973227.jpeg$_q&w=900';
  static const parkAerial = 'https://images.pexels.com/photos/3441729/pexels-photo-3441729.jpeg$_q&w=900';
  static const cityPark = 'https://images.pexels.com/photos/3892753/pexels-photo-3892753.jpeg$_q&w=900';
  static const volunteerBanner = 'https://images.pexels.com/photos/6348129/pexels-photo-6348129.jpeg$_q&w=900';
  static const aidBoxes = 'https://images.pexels.com/photos/6646862/pexels-photo-6646862.jpeg$_q&w=900';
  static const reliefTeam = 'https://images.pexels.com/photos/6646869/pexels-photo-6646869.jpeg$_q&w=900';
  static const donationPack = 'https://images.pexels.com/photos/7156167/pexels-photo-7156167.jpeg$_q&w=900';
  static const cprRescue = 'https://images.pexels.com/photos/38600239/pexels-photo-38600239.jpeg$_q&w=900';
  static const fireRescue = 'https://images.pexels.com/photos/38600236/pexels-photo-38600236.jpeg$_q&w=900';
  static const rainFlood = 'https://images.pexels.com/photos/5726591/pexels-photo-5726591.jpeg$_q&w=900';
  static const campShelter = 'https://images.pexels.com/photos/6271650/pexels-photo-6271650.jpeg$_q&w=900';
  static const avatarNurse = 'https://images.pexels.com/photos/6129501/pexels-photo-6129501.jpeg$_q&w=300';
  static const avatarParamedic = 'https://images.pexels.com/photos/8942125/pexels-photo-8942125.jpeg$_q&w=300';
  static const avatarOmer = 'https://images.pexels.com/photos/31654008/pexels-photo-31654008.jpeg$_q&w=300';
  static const avatarVolunteer = 'https://images.pexels.com/photos/34518154/pexels-photo-34518154.jpeg$_q&w=300';
}

class DisasterContext {
  const DisasterContext({
    required this.id,
    required this.label,
    required this.icon,
    required this.eyebrow,
    required this.heroTitle,
    required this.heroSub,
    required this.heroPhoto,
    required this.simTitle,
    required this.simSub,
    required this.bagTitle,
    required this.tipTitle,
    required this.tipSub,
  });

  final String id;
  final String label;
  final IconData icon;
  final String eyebrow;
  final String heroTitle;
  final String heroSub;
  final String heroPhoto;
  final String simTitle;
  final String simSub;
  final String bagTitle;
  final String tipTitle;
  final String tipSub;
}

const List<DisasterContext> disasterContexts = [
  DisasterContext(
    id: 'deprem',
    label: 'Deprem',
    icon: Lu.activity,
    eyebrow: 'DEPREM HAZIRLIĞI',
    heroTitle: 'Evin ve ailen afet anına hazır mı?',
    heroSub: '3 temel adımı tamamla, kriz anında saniyeler kazan.',
    heroPhoto: Photos.familyHome,
    simTitle: 'Deprem simülasyonu',
    simSub: 'Çök, kapan, tutun ve güvenli tahliye pratiği',
    bagTitle: 'Akıllı deprem çantası',
    tipTitle: 'Eşya sabitleme rehberi',
    tipSub: 'Yatak başı ve çıkış yolundaki riskleri 10 dakikada azalt',
  ),
  DisasterContext(
    id: 'sel',
    label: 'Sel',
    icon: Lu.droplets,
    eyebrow: 'SEL VE TAŞKIN HAZIRLIĞI',
    heroTitle: 'Ani yağış ve su baskınına karşı planın olsun',
    heroSub: 'Yüksek zemin rotanı ve su geçirmez çantanı önceden belirle.',
    heroPhoto: Photos.rainFlood,
    simTitle: 'Sel anı simülasyonu',
    simSub: 'Yüksek noktaya tahliye ve elektrik güvenliği adımları',
    bagTitle: 'Su geçirmez acil çanta',
    tipTitle: 'Su tahliye ve vana kontrolü',
    tipSub: 'Bodrum ve giriş katlar için pratik önlemler',
  ),
  DisasterContext(
    id: 'yangin',
    label: 'Yangın',
    icon: Lu.flame,
    eyebrow: 'YANGIN GÜVENLİĞİ',
    heroTitle: 'İlk 60 saniyede doğru karar hayat kurtarır',
    heroSub: 'Duman tahliyesi, çıkış planı ve acil ekipman kontrolü.',
    heroPhoto: Photos.fireRescue,
    simTitle: 'Yangın tahliye simülasyonu',
    simSub: 'Dumanlı ortamda güvenli çıkış pratiği',
    bagTitle: 'Hızlı tahliye çantası',
    tipTitle: 'Duman dedektörü ve tüp kontrolü',
    tipSub: 'Evdeki yangın söndürme noktalarını gözden geçir',
  ),
];

class BagItem {
  BagItem(this.id, this.category, this.name, this.checked);

  final String id;
  final String category;
  final String name;
  bool checked;
}

List<BagItem> initialBagItems() => [
      BagItem('b1', 'Su & Gıda', 'İçme suyu (kişi başı 4L)', true),
      BagItem('b2', 'Su & Gıda', 'Konserve ve yüksek enerjili gıda', true),
      BagItem('b3', 'Su & Gıda', 'Konserve açacağı & çakı', false),
      BagItem('b4', 'Su & Gıda', 'Kuru meyve & enerji barı', false),
      BagItem('b5', 'Su & Gıda', 'Evcil hayvan maması & kabı', false),
      BagItem('b6', 'Sağlık', 'İlk yardım kiti (gazlı bez, bant)', true),
      BagItem('b7', 'Sağlık', 'Düzenli kullanılan reçeteli ilaçlar', false),
      BagItem('b8', 'Sağlık', 'Ağrı kesici & antiseptik solüsyon', false),
      BagItem('b9', 'Sağlık', 'N95 toz maskesi (4 adet)', false),
      BagItem('b10', 'Sağlık', 'Islak mendil & hijyen paketi', false),
      BagItem('b11', 'İletişim', 'Yüksek sesli acil düdük', true),
      BagItem('b12', 'İletişim', 'El feneri + yedek pil', false),
      BagItem('b13', 'İletişim', 'Powerbank (20.000 mAh, dolu)', true),
      BagItem('b14', 'İletişim', 'Pilli veya dinamolu radyo', false),
      BagItem('b15', 'İletişim', 'Şarj kabloları', false),
      BagItem('b16', 'Belgeler', 'Kimlik & pasaport fotokopileri', false),
      BagItem('b17', 'Belgeler', 'DASK & sağlık sigortası belgeleri', false),
      BagItem('b18', 'Belgeler', 'Nakit para (küçük banknotlar)', false),
      BagItem('b19', 'Belgeler', 'Acil iletişim listesi (kağıt)', false),
      BagItem('b20', 'Barınma', 'Termal acil durum battaniyesi', false),
      BagItem('b21', 'Barınma', 'Yağmurluk & yedek iç giyim', false),
      BagItem('b22', 'Barınma', 'Sağlam ayakkabı & iş eldiveni', false),
      BagItem('b23', 'Barınma', 'Yedek ev ve araç anahtarı', false),
    ];

const List<String> bagCategories = ['Tümü', 'Su & Gıda', 'Sağlık', 'İletişim', 'Belgeler', 'Barınma'];

class SimOption {
  const SimOption(this.id, this.label, this.correct, this.feedback);

  final String id;
  final String label;
  final bool correct;
  final String feedback;
}

class SimStep {
  const SimStep(this.phase, this.title, this.photo, this.options);

  final String phase;
  final String title;
  final String photo;
  final List<SimOption> options;
}

const List<SimStep> simulationSteps = [
  SimStep('Sarsıntı Anı • 00:05', 'Şiddetli sarsıntı başladı. İlk ne yaparsın?', Photos.familyCozy, [
    SimOption('a', 'Hemen merdivenlere ve çıkış kapısına koşarım', false,
        'Merdivenler ve kapı girişleri sarsıntı sırasında en kırılgan alanlardır.'),
    // Not: Kaynak metindeki "yaşam üçgeni" ifadesi AFAD'ın önerisiyle
    // çeliştiği için Çök-Kapan-Tutun olarak düzeltildi.
    SimOption('b', 'Sağlam bir eşyanın yanında Çök - Kapan - Tutun yaparım', true,
        'Doğru karar! Başını ve enseni koruyarak Çök-Kapan-Tutun yapmak en güvenli adımdır.'),
    SimOption('c', 'Balkona çıkarak yardım beklerim', false,
        'Balkonlar taşıyıcı sisteme en zayıf bağlı alanlardır, kesinlikle çıkılmamalıdır.'),
  ]),
  SimStep('Sarsıntı Durdu • 00:55', 'Sarsıntı kesildi, binadan çıkmadan önce hangisi öncelikli?', Photos.emergencyBag, [
    SimOption('a', 'Asansöre binip hızlıca zemin kata inerim', false,
        'Elektrik kesintisi ve artçı sarsıntı nedeniyle asansörler kesinlikle kullanılmamalıdır.'),
    SimOption('b', 'Doğalgaz ve elektrik şalterini kapatıp çantamı alarak merdivenle çıkarım', true,
        'Harika! İkincil yangın riskini önleyip sakin biçimde tahliye olmak hayat kurtarır.'),
    SimOption('c', 'Tüm değerli eşyalarımı toplamak için odaları gezerim', false,
        'Artçı sarsıntılar dakikalar içinde başlayabilir, zaman kaybetmemelisin.'),
  ]),
  SimStep('Tahliye Sonrası • 04:20', 'Binadan güvenle çıktın. Şimdi nereye gitmelisin?', Photos.parkAerial, [
    SimOption('a', 'Binalardan ve elektrik direklerinden uzak toplanma alanına geçerim', true,
        'Mükemmel! Akım uygulamasından "Güvendeyim" bildirimi yaparak ailene haber verebilirsin.'),
    SimOption('b', 'Aracımla hemen şehir dışına çıkmaya çalışırım', false,
        'Araç trafiği ambulans ve kurtarma ekiplerinin yolunu kapatır.'),
    SimOption('c', 'Apartmanın hemen önünde beklerim', false,
        'Artçılarda cam kırıkları ve dış cephe parçaları düşebilir, açık alana uzaklaş.'),
  ]),
];

/// Yangın tahliye simülasyonu (itfaiye ve AFAD yangın güvenliği önerileri).
const List<SimStep> fireSimulationSteps = [
  SimStep('Duman Fark Edildi • 00:10', 'Gece duman kokusuyla uyandın, koridor dumanlı. İlk ne yaparsın?',
      Photos.fireRescue, [
    SimOption('a', 'Hemen ayağa kalkıp koşarak koridora çıkarım', false,
        'Sıcak duman ve zehirli gazlar tavanda toplanır. Ayakta yürümek bilinç kaybına yol açabilir.'),
    SimOption('b', 'Yere yakın, emekleyerek ilerler; ağzımı ve burnumu ıslak bezle kapatırım', true,
        'Doğru! Temiz hava zemine yakındır. Islak bez dumanın bir kısmını süzer.'),
    SimOption('c', 'Önce değerli eşyalarımı toplamak için odaları gezerim', false,
        'Yangında saniyeler önemlidir. Eşya için zaman kaybetme, hemen çık.'),
  ]),
  SimStep('Kapının Önü • 00:40', 'Çıkış kapısına ulaştın. Kapıyı açmadan önce ne yaparsın?', Photos.familyHome, [
    SimOption('a', 'Kapıyı tekmeleyerek hızla sonuna kadar açarım', false,
        'Arkada yangın varsa içeri dolan oksijen alevi büyütüp üzerine savurabilir.'),
    SimOption('b', 'Kapı kolunu elimin tersiyle yoklarım; sıcaksa açmaz, başka çıkış ararım', true,
        'Harika! Sıcak kapı arkasında yangın olduğunu gösterir. Soğuksa yavaşça aralayıp kontrol ederek çık.'),
    SimOption('c', 'Kapının önünde itfaiyeyi beklerim', false,
        'Duman hızla yayılır. Güvenli bir çıkış varsa beklemeden tahliye olmalısın.'),
  ]),
  SimStep('Merdiven Boşluğu • 01:10', 'Binadan çıkmak için en güvenli yol hangisi?', Photos.emergencyBag, [
    SimOption('a', 'Asansörle hızlıca zemin kata inerim', false,
        'Yangında asansör kesinlikle kullanılmaz. Elektrik kesilip kabinde mahsur kalabilir, kuyu dumanla dolar.'),
    SimOption('b', 'Merdivenden iner, çıktığım kapıları arkamdan kapatırım', true,
        'Doğru! Kapıları kapatmak dumanın ve alevin yayılmasını yavaşlatır.'),
    SimOption('c', 'Çatıya çıkıp yardım beklerim', false,
        'Duman yukarı çıkar. Mecbur kalmadıkça yukarı kat ya da çatıya yönelme.'),
  ]),
  SimStep('Mahsur Kaldın • 02:00', 'Tüm çıkışlar dumanlı, odada mahsur kaldın. Ne yaparsın?', Photos.fireRescue, [
    SimOption('a', 'Kapının altını ıslak havluyla kapatır, pencereden görünüp 112\'yi ararım', true,
        'Doğru! Dumanı odaya sokmaz, yerini ekiplere bildirirsin. Pencerede açık renkli bir bez sallayabilirsin.'),
    SimOption('b', 'Dolabın ya da yatağın altına saklanırım', false,
        'Saklanmak ekiplerin seni bulmasını zorlaştırır. Görünür ol ve sesini duyur.'),
    SimOption('c', 'Pencereden atlarım', false,
        'Yüksek katlardan atlamak ölümcül olabilir. Ekipler gelene kadar dumanı odadan uzak tut.'),
  ]),
  SimStep('Binanın Dışı • 03:30', 'Dışarı çıktın. Şimdi ne yapmalısın?', Photos.parkAerial, [
    SimOption('a', 'Evcil hayvanımı almak için içeri geri girerim', false,
        'Yanan binaya geri girme. Hayvanının içeride olduğunu itfaiyeye söyle.'),
    SimOption('b', 'Binanın hemen önünde, girişin yanında beklerim', false,
        'Düşen parçalar ve itfaiye araçlarının yolu için binadan uzaklaşmalısın.'),
    SimOption('c', 'Toplanma noktasına gider, 112\'ye içeride kalan olup olmadığını bildiririm', true,
        'Mükemmel! Akım\'dan "Güvendeyim" bildirimi yaparak ailene de haber verebilirsin.'),
  ]),
];

/// Afet türünün simülasyonu (sel için simülasyon yok).
List<SimStep>? simulationFor(String disaster) => switch (disaster) {
      'deprem' => simulationSteps,
      'yangin' => fireSimulationSteps,
      _ => null,
    };

class FirstAidTopic {
  const FirstAidTopic(this.id, this.group, this.title, this.subtitle, this.photo, this.steps);

  final String id;
  final String group;
  final String title;
  final String subtitle;
  final String photo;
  final List<String> steps;
}

const List<FirstAidTopic> firstAidTopics = [
  FirstAidTopic('cpr', 'hayati', 'Kalp masajı (KPR)', 'Bilinci yok ve normal nefes almıyor', Photos.cprRescue, [
    'Çevre güvenliğini kontrol et, omuzlarından sarsıp "İyi misin?" diye sor.',
    'Tepki yoksa hemen çevrendekilerden 112’yi aramasını iste.',
    'Kişiyi sert ve düz bir zemine sırtüstü yatır, göğüs kafesini aç.',
    'İki elini göğüs kemiğinin ortasına üst üste koy; dakikada 100-120 bası hızıyla 5-6 cm çöktür.',
    'Profesyonel ekip gelene veya kişi nefes alana kadar kesintisiz devam et.',
  ]),
  FirstAidTopic('bleeding', 'hayati', 'Kanama', 'Kesik, derin yara, durmayan kan', Photos.firstAidClean, [
    'Mümkünse eldiven giy veya temiz bir bez kullan.',
    'Kanayan bölgenin üzerine temiz gazlı bezle doğrudan ve güçlü bası uygula.',
    'Bez kanla dolarsa kaldırma, üzerine yeni temiz bez ekleyip baskıya devam et.',
    'Yara kol veya bacaktaysa ve kırık şüphesi yoksa kalp seviyesinin üzerine kaldır.',
  ]),
  FirstAidTopic('choking', 'hayati', 'Boğulma (bir şey kaçtı)', 'Nefes alamıyor, konuşamıyor, öksüremiyor', Photos.firstAid, [
    'Kişi öksürebiliyorsa öksürmeye teşvik et, sırtına vurma.',
    'Nefes alamıyorsa öne doğru eğ ve iki kürek kemiğinin arasına 5 kez güçlüçe vur.',
    'Cisim çıkmazsa arkasına geç, yumruğunu göbek deliğinin hemen üstüne yerleştirip içeri-yukarı 5 kez bastır (Heimlich).',
  ]),
  FirstAidTopic('unconscious', 'hayati', 'Bilinç kaybı', 'Seslenince cevap vermiyor', Photos.cprRescue, [
    'Nefes alıp almadığını 10 saniye boyunca bak-dinle-hisset yöntemiyle kontrol et.',
    'Nefes alıyorsa ve omurga yaralanması şüphesi yoksa güvenli yan yatış (koma) pozisyonuna al.',
    'Üzerini örterek vücut ısısını koru ve 112 gelene kadar solunumunu izle.',
  ]),
  FirstAidTopic('crush', 'hayati', 'Sıkışma ve ezilme', 'Enkaz ya da ağır bir şeyin altında kaldı', Photos.fireRescue, [
    '15 dakikadan uzun süredir ağır yük altında kalan uzvu, tıbbi ekip olmadan aniden serbest bırakma (ezilme sendromu riski).',
    'Kişiyle konuşarak bilincini açık tut, baş ve solunum yolunu tozdan koru.',
    'Konumunu 112 ve en yakın arama-kurtarma gönüllüsüyle hemen paylaş.',
  ]),
  FirstAidTopic('fracture', 'diger', 'Kırık şüphesi', 'Şekil bozukluğu, şiddetli ağrı, şişlik', Photos.firstAidClean, [
    'Kırık olduğundan şüphelendiğin bölgeyi kesinlikle düzeltmeye çalışma.',
    'İki yanından karton, tahta veya rulo yapılmış battaniye ile hareketsiz sabitle.',
    'Üzerine direkt temas etmeyecek şekilde soğuk uygulama yap.',
  ]),
  FirstAidTopic('burn', 'diger', 'Yanık', 'Ateş, sıcak su, elektrik, kimyasal', Photos.firstAid, [
    'Yanık bölgeyi en az 15-20 dakika boyunca serin (buzsuz) akan su altında tut.',
    'Yapışmış kıyafetleri çekip çıkarma; yüzük, saat gibi sıkı takıları şişmeden önce çıkar.',
    'Diş macunu, yoğurt veya yağ sürme; temiz streç film veya nemli bezle gevşekçe kapat.',
  ]),
  FirstAidTopic('hypothermia', 'diger', 'Hipotermi / Üşüme', 'Şiddetli titreme, soğuk cilt, halsizlik', Photos.campShelter, [
    'Islak giysileri nazikçe çıkar ve kişiyi rüzgarsız, kuru bir alana al.',
    'Termal battaniye veya kuru katmanlarla özellikle baş, boyun ve gövdeyi ısıt.',
    'Bilinci açıksa ılık ve şekerli içecek ver; alkol veya aşırı sıcak su uygulama.',
  ]),
];

class Volunteer {
  const Volunteer(this.id, this.name, this.role, this.distance, this.eta, this.avatar);

  final String id;
  final String name;
  final String role;
  final String distance;
  final String eta;
  final String avatar;
}


class ResponderReason {
  const ResponderReason(this.id, this.title, this.sub, this.icon, this.skill);

  final String id;
  final String title;
  final String sub;
  final IconData icon;

  /// Bu durumda çağrılacak gönüllünün becerisi.
  final String skill;
}

const List<ResponderReason> responderReasons = [
  ResponderReason('r1', 'Bilinç kaybı, nefes yok', 'KPR (kalp masajı)', Lu.heart, 'KPR'),
  ResponderReason('r2', 'Kanama', 'İlk yardım', Lu.droplets, 'İlk yardım'),
  ResponderReason('r3', 'Kırık ya da düşme', 'İlk yardım', Lu.activity, 'İlk yardım'),
  ResponderReason('r4', 'Enkaz altında biri var', 'Arama kurtarma', Lu.search, 'Arama kurtarma'),
  ResponderReason('r5', 'Panik ya da şok', 'Psikolojik destek', Lu.users, 'Psikolojik destek'),
];

class SupplyItem {
  const SupplyItem(this.id, this.name, this.unit, this.icon, this.bg, this.fg);

  final String id;
  final String name;
  final String unit;
  final IconData icon;
  final Color bg;
  final Color fg;
}

const List<SupplyItem> supplyItems = [
  SupplyItem('s1', 'Su', 'Koli', Lu.droplets, C.sky50, C.sky600),
  SupplyItem('s2', 'Gıda paketi', 'Paket', Lu.utensils, C.amber50, C.amber600),
  SupplyItem('s3', 'Battaniye', 'Adet', Lu.home, C.indigo50, C.indigo600),
  SupplyItem('s4', 'Çadır', 'Adet', Lu.tent, C.emerald50, C.emerald600),
  SupplyItem('s5', 'Isıtıcı', 'Adet', Lu.thermometer, C.orange50, C.orange600),
  SupplyItem('s6', 'Bebek bezi', 'Paket', Lu.baby, C.pink50, C.pink600),
  SupplyItem('s7', 'Bebek maması', 'Kutu', Lu.heart, C.rose50, C.rose600),
  SupplyItem('s8', 'İlaç', 'Set', Lu.pill, C.teal50, C.teal600),
  SupplyItem('s9', 'Hijyen paketi', 'Paket', Lu.sparkles, C.violet50, C.violet600),
  SupplyItem('s10', 'Giysi', 'Takım', Lu.shirt, C.stone100, C.stone700),
];

const List<String> requestStages = ['Alındı', 'Hazırlanıyor', 'Yolda', 'Teslim Edildi'];

class SupplyRequest {
  SupplyRequest(
    this.id,
    this.items,
    this.statusIndex,
    this.time, {
    this.docId = '',
    this.person = '',
    this.phone = '',
    this.counts = const {},
    DateTime? at,
    this.uid = '',
    this.lat,
    this.lng,
    this.placeId = '',
    this.placeName = '',
    this.people = 1,
    this.vulnerable = false,
    this.matchedUid = '',
    this.matchedName = '',
    this.matchedPhone = '',
  }) : at = at ?? DateTime.now();

  final String uid;

  /// Teslim noktası (yoksa null).
  final double? lat;
  final double? lng;

  /// Toplanma alanı seçildiyse kimliği ve adı.
  final String placeId;
  final String placeName;

  /// Kaç kişi için.
  final int people;

  /// Engelli, yaşlı, kronik hasta ya da bebek var.
  final bool vulnerable;

  /// Görevlendirilen gönüllü.
  final String matchedUid;
  final String matchedName;
  final String matchedPhone;

  bool get hasPoint => lat != null && lng != null;

  /// Telefon (yetkili arayabilsin diye).
  final String phone;

  /// Malzeme adı → adet.
  final Map<String, int> counts;

  final DateTime at;

  /// Ekranda görünen kod (REQ-408).
  final String id;

  /// Firestore belge kimliği.
  final String docId;

  /// Talebi gönderen (yetkili paneli için).
  final String person;
  final String items;
  int statusIndex;
  final String time;
}

class Hazard {
  Hazard(this.id, this.title, this.location, this.distance, this.time, this.high);

  final String id;
  final String title;
  final String location;
  final String distance;
  final String time;
  final bool high;

  /// Yetkili paneli: 0 yeni, 1 doğrulandı, 2 kapatıldı.
  int status = 0;
}

const List<String> hazardStatuses = ['Yeni', 'Doğrulandı', 'Kapatıldı'];

List<Hazard> initialHazards() => [
      Hazard('h1', 'Doğalgaz kokusu şüphesi', 'Çark Caddesi No: 42', '420 m', '12 dk önce', true),
      Hazard('h2', 'Kopan elektrik hattı', '9. Cadde kavşağı', '650 m', '24 dk önce', true),
      Hazard('h3', 'Yol yüzeyinde çatlak', 'Atatürk Bulvarı yan yol', '1,1 km', '41 dk önce', false),
    ];

class ChatMessage {
  const ChatMessage(this.id, this.sender, this.text, this.time, this.mine);

  final String id;
  final String sender;
  final String text;
  final String time;
  final bool mine;
}

class Conversation {
  Conversation({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.time,
    required this.unread,
    required this.avatar,
    required this.messages,
  });

  final String id;
  String name;
  String subtitle;
  String time;
  int unread;
  final String? avatar;
  List<ChatMessage> messages;
}

/// Sohbetlerin başlangıç hâli; mesajlar Firestore'dan gelir.
List<Conversation> emptyConversations() => [
      Conversation(
        id: 'c1',
        name: 'Ailem',
        subtitle: 'Aile sohbeti',
        time: '',
        unread: 0,
        avatar: Photos.familyCozy,
        messages: [],
      ),
      Conversation(
        id: 'c2',
        name: 'AFAD Bölge Bilgilendirme',
        subtitle: 'Resmi Duyuru • Sakarya / Adapazarı',
        time: '',
        unread: 0,
        avatar: null,
        messages: [],
      ),
      Conversation(
        id: 'c3',
        name: 'Ayşe K. (Gönüllü Hemşire)',
        subtitle: 'Doğrulanmış Bölge Müdahalecisi',
        time: '',
        unread: 0,
        avatar: Photos.avatarNurse,
        messages: [],
      ),
    ];

/// Yetkili panelinin ilk açılışında boş Firestore'a yazılan duyurular.
const List<String> seedAnnouncements = [
  'Hasarlı binalara kesinlikle girmeyiniz. Haberleşme için SMS ve internet tabanlı mesajlaşma uygulamalarını tercih ediniz.',
  'En yakın aktif destek noktası: Millet Bahçesi Toplanma Alanı (1,2 km) — Su, sıcak çorba ve mobil şarj istasyonu aktif.',
];

List<Conversation> initialConversations() => [
      Conversation(
        id: 'c1',
        name: 'Gübrüzcan Ailesi',
        subtitle: 'Anne, Zeynep ve sen • 3 kişi güvende',
        time: '19:24',
        unread: 1,
        avatar: Photos.familyCozy,
        messages: [
          const ChatMessage('m1', 'Anne', 'Ömer iyi misin oğlum? Biz bahçeye indik.', '19:21', false),
          const ChatMessage('m2', 'Zeynep', 'Ben de çıktım, Millet Bahçesi tarafına yürüyorum.', '19:22', false),
          const ChatMessage('m3', 'Sen', 'İyiyim, binadan çıktım. Konumumu paylaştım, 10 dakikaya oradayım.', '19:23', true),
          const ChatMessage('m4', 'Anne', 'Çok şükür! Kuzey kapısının yanındaki çınar ağacının altındayız.', '19:24', false),
        ],
      ),
      Conversation(
        id: 'c2',
        name: 'AFAD Bölge Bilgilendirme',
        subtitle: 'Resmi Duyuru • Sakarya / Adapazarı',
        time: '19:18',
        unread: 1,
        avatar: null,
        messages: [
          const ChatMessage('m5', 'AFAD',
              'Hasarlı binalara kesinlikle girmeyiniz. Haberleşme için SMS ve internet tabanlı mesajlaşma uygulamalarını tercih ediniz.',
              '19:15', false),
          const ChatMessage('m6', 'AFAD',
              'En yakın aktif destek noktası: Millet Bahçesi Toplanma Alanı (1,2 km) — Su, sıcak çorba ve mobil şarj istasyonu aktif.',
              '19:18', false),
        ],
      ),
      Conversation(
        id: 'c3',
        name: 'Ayşe K. (Gönüllü Hemşire)',
        subtitle: 'Doğrulanmış Bölge Müdahalecisi',
        time: 'Dün',
        unread: 0,
        avatar: Photos.avatarNurse,
        messages: [
          const ChatMessage('m7', 'Ayşe K.',
              'Merhaba, mahalle ilk yardım grubumuza hoş geldiniz. Herhangi bir ihtiyaçta uygulama üzerinden çağrı açabilirsiniz.',
              'Dün', false),
        ],
      ),
    ];

const List<String> quickReplies = ['Güvendeyim, konumum açık', 'Toplanma alanındayım', 'Şarjım azalıyor'];

class FamilyMember {
  const FamilyMember(this.id, this.name, this.relation, this.blood, this.note,
      [this.phone = '', this.address = '', this.verified = false]);

  /// Ev / bulunduğu adres.
  final String address;

  /// Telefonu uygulama içi kodla doğrulandı.
  final bool verified;

  final String id;
  final String name;
  final String relation;
  final String blood;
  final String note;

  /// Akım'a kayıtlıysa telefonundan durumu görülür ve mesaj atılır.
  final String phone;
}

List<FamilyMember> initialFamily() => [
      const FamilyMember('f1', 'Fatma Gübrüzcan', 'Anne', 'A Rh+', 'Tansiyon ilacı'),
      const FamilyMember('f2', 'Zeynep Gübrüzcan', 'Kardeş', '0 Rh+', 'Alerji yok'),
      const FamilyMember('f3', 'Pati', 'Evcil Hayvan (Kedi)', '—', 'Taşıma çantası hazır'),
    ];

class EmergencyAction {
  const EmergencyAction(this.id, this.title, this.sub, this.icon, this.bg, this.fg);

  final String id;
  final String title;
  final String sub;
  final IconData icon;
  final Color bg;
  final Color fg;
}

const List<EmergencyAction> emergencyActions = [
  EmergencyAction('trapped', 'Sıkıştım', 'Enkaz altındayım', Lu.alertTriangle, C.rose50, C.rose600),
  EmergencyAction('collapsed', 'Bina yıkıldı', 'Bulunduğum bina', Lu.home, C.rose50, C.rose600),
  EmergencyAction('injured', 'Yaralıyım', 'Tıbbi yardım lazım', Lu.heart, C.rose50, C.rose600),
  EmergencyAction('voice', 'Biri enkaz altında', 'Yakınımda ses var', Lu.radio, C.amber50, C.amber600),
];

class NearbyPlace {
  const NearbyPlace(this.id, this.type, this.name, this.dist, this.walk, this.status);

  final String id;
  final String type;
  final String name;
  final String dist;
  final String walk;
  final String status;
}

const List<NearbyPlace> nearbyPlaces = [
  NearbyPlace('p1', 'Toplanma', 'Millet Bahçesi Toplanma Alanı', '1,2 km', '15 dk', 'Açık • Su & Çadır mevcut'),
  NearbyPlace('p2', 'Hastane', 'Sakarya Eğitim ve Araştırma Hast.', '2,4 km', '28 dk', 'Acil Servis Aktif'),
  NearbyPlace('p3', 'Eczane', 'Merkez Nöbetçi Eczanesi', '680 m', '8 dk', 'Açık • 24 Saat'),
  NearbyPlace('p4', 'Toplanma', 'Kent Park Açık Alan', '1,6 km', '19 dk', 'Açık • Mobil Şarj Var'),
];

class Equipment {
  const Equipment(this.name, this.status, this.ok);

  final String name;
  final String status;
  final bool ok;
}

const List<Equipment> equipmentList = [
  Equipment('Temiz İçme Suyu Tankı', 'Mevcut • %85 Dolu', true),
  Equipment('Acil Barınma Çadırları', '42 / 60 Çadır Kuruldu', true),
  Equipment('Jeneratör & Telefon Şarj İstasyonu', 'Aktif • 24 Port', true),
  Equipment('Mobil İlk Yardım Kabini', '2 Sağlık Görevlisi Aktif', true),
  Equipment('Sıcak Yemek Dağıtımı', 'Saat 21:00’de Başlıyor', false),
];

const List<String> volunteerSkillOptions = [
  'İlk yardım',
  'KPR',
  'Arama kurtarma',
  'Hemşire / Doktor',
  'Psikolojik destek',
  'Lojistik',
];

// ============================================================================
// YETKİLİ PANELİ
// ============================================================================

/// Vatandaşlardan gelen acil durum / güvendeyim bildirimi.
class EmergencyReport {
  EmergencyReport({
    required this.id,
    this.kind = '',
    required this.title,
    required this.sub,
    required this.person,
    required this.detail,
    required this.location,
    required this.time,
    required this.icon,
    required this.urgent,
    this.status = 0,
    this.uid = '',
    this.phone = '',
    this.note = '',
    this.assignedName = '',
    this.assignedPhone = '',
    this.assignedUid = '',
    DateTime? at,
  }) : at = at ?? DateTime.now();

  final String assignedUid;
  final String uid;
  final String phone;
  final String note;
  final String assignedName;
  final String assignedPhone;
  final DateTime at;

  final String id;
  final String kind;
  final String title;
  final String sub;
  final String person;
  final String detail;
  final String location;
  final String time;
  final IconData icon;
  final bool urgent;

  /// 0 yeni, 1 ekip yönlendirildi, 2 çözüldü.
  int status;
}

const List<String> reportStatuses = ['Yeni', 'Ekip yönlendirildi', 'Çözüldü'];

List<EmergencyReport> initialReports() => [
      EmergencyReport(
        id: 'e3',
        title: 'Biri enkaz altında',
        sub: 'Yakınımda ses var',
        person: 'Selin A.',
        detail: 'Kan grubu bilinmiyor',
        location: 'Tığcılar Mh., Ankara Cd. No: 18 • 650 m',
        time: '19:12',
        icon: Lu.radio,
        urgent: true,
      ),
      EmergencyReport(
        id: 'e2',
        title: 'Yaralıyım',
        sub: 'Tıbbi yardım lazım',
        person: 'Hasan Y.',
        detail: 'Kan grubu B Rh+',
        location: 'Cumhuriyet Mh., 3. Sokak • 1,1 km',
        time: '19:16',
        icon: Lu.heart,
        urgent: true,
      ),
      EmergencyReport(
        id: 'e1',
        title: 'Bina yıkıldı',
        sub: 'Bulunduğum bina',
        person: 'Murat K.',
        detail: 'Kan grubu 0 Rh-',
        location: 'Semerciler Mh., Çark Cd. • 900 m',
        time: '19:08',
        icon: Lu.home,
        urgent: true,
        status: 1,
      ),
    ];

/// Gönüllü müdahaleci başvurusu.
class VolunteerApplication {
  VolunteerApplication(this.id, this.name, this.role, this.skills, this.document, this.time,
      {this.phone = '', this.docType = '', this.docNumber = ''});

  final String phone;
  final String docType;
  final String docNumber;

  final String id;
  final String name;
  final String role;
  final List<String> skills;
  final String? document;
  final String time;

  /// 0 bekliyor, 1 onaylandı, 2 reddedildi.
  int status = 0;

  DateTime createdAt = DateTime.now();
}

const List<String> applicationStatuses = ['Onay bekliyor', 'Onaylandı', 'Reddedildi'];

List<VolunteerApplication> initialApplications() => [
      VolunteerApplication('a1', 'Elif T.', 'Ebe • Sakarya EAH', ['İlk yardım', 'KPR'],
          'Saglik_Bakanligi_Sertifikasi.pdf', '18:40'),
      VolunteerApplication('a2', 'Burak S.', 'AKUT gönüllüsü', ['Arama kurtarma', 'Lojistik'],
          'AKUT_Egitim_Belgesi.pdf', '17:55'),
    ];

/// Bildirim türü → simge (Firestore'da tür adı saklanır).
IconData reportIcon(String kind) => switch (kind) {
      'trapped' => Lu.alertTriangle,
      'collapsed' => Lu.home,
      'injured' => Lu.heart,
      'voice' => Lu.radio,
      'safe' => Lu.checkCircle2,
      'help' => Lu.bell,
      _ => Lu.alertTriangle,
    };

/// Yetkilinin onayladığı gönüllü (herkes görür).
class VolunteerProfile {
  const VolunteerProfile(this.uid, this.name, this.role, this.phone, this.skills);

  final String uid;
  final String name;
  final String role;
  final String phone;
  final List<String> skills;
}

/// İki kişi arasındaki sohbet (telefon numarasıyla başlatılır).
class DmChat {
  DmChat({
    required this.id,
    required this.otherUid,
    required this.otherName,
    required this.otherPhone,
    required this.lastText,
    required this.time,
    required this.at,
    required this.unread,
  });

  final String id;
  final String otherUid;
  final String otherName;
  final String otherPhone;
  final String lastText;
  final String time;
  final DateTime at;
  final int unread;
}

/// Aile üyesinin Akım'daki durumu (telefonla bulunur).
class ContactStatus {
  const ContactStatus(this.uid, this.name, this.safe, this.safeTime);

  final String uid;
  final String name;
  final bool safe;
  final String safeTime;
}

const List<String> certificateTypes = ['Kızılay', 'AFAD', 'Sağlık Bakanlığı', 'AKUT', 'Diğer'];

const List<String> announcementLevels = ['Bilgi', 'Uyarı', 'Acil'];

/// "0532 123 45 67" biçiminde gösterir.
String formatPhone(String digits) {
  var d = digits.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('90') && d.length == 12) d = '0${d.substring(2)}';
  if (d.length != 11) return digits;
  return '${d.substring(0, 4)} ${d.substring(4, 7)} ${d.substring(7, 9)} ${d.substring(9)}';
}
