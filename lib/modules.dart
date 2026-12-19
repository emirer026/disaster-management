import 'package:flutter/material.dart';

import 'models.dart';
import 'screens/car_escape_screen.dart';
import 'screens/equipment_screen.dart';
import 'screens/first_aid_screen.dart';
import 'screens/flood_report_screen.dart';
import 'screens/hazard_map_screen.dart';
import 'screens/nearby_screen.dart';
import 'screens/prep_screens.dart';
import 'screens/quake_bag_screen.dart';
import 'screens/needs_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/responders_screen.dart';
import 'screens/seasonal_screen.dart';
import 'screens/smoke_escape_screen.dart';
import 'screens/triage_screen.dart';

const Set<Disaster> allDisasters = {Disaster.earthquake, Disaster.flood, Disaster.fire};

/// Ana ekrandaki tüm modüller.
/// Yeni modül eklemek için bu listeye bir AppModule ekle:
/// hangi bölümde (phases) ve hangi afet türünde (disasters) görüneceğini yaz.
final List<AppModule> appModules = [
  // ---------- Önce ----------
  AppModule(
    id: 'seasonal',
    title: 'Mevsimsel hazırlık',
    subtitle: 'Mevsime göre yapılacaklar',
    icon: Icons.event_note,
    phases: const {Phase.before},
    disasters: allDisasters,
    builder: (_) => const SeasonalScreen(),
  ),
  AppModule(
    id: 'profile',
    title: 'Profilim ve ailem',
    subtitle: 'Ailen, hayvanların, ilaçların',
    icon: Icons.pets,
    phases: const {Phase.before},
    disasters: allDisasters,
    builder: (_) => const ProfileScreen(),
  ),
  AppModule(
    id: 'volunteer',
    title: 'Gönüllü müdahaleci ol',
    subtitle: 'Eğitimliysen yakındakilere yardım et',
    icon: Icons.volunteer_activism,
    phases: const {Phase.after},
    disasters: allDisasters,
    builder: (_) => const VolunteerScreen(),
  ),
  AppModule(
    id: 'simulation',
    title: 'Deprem simülasyonu',
    subtitle: 'Deprem anında ne yapacağını dene',
    icon: Icons.play_circle_outline,
    phases: const {Phase.before},
    disasters: const {Disaster.earthquake},
    builder: (_) => const SimulationScreen(),
  ),
  AppModule(
    id: 'quake_bag',
    title: 'Akıllı deprem çantası',
    subtitle: 'Hanene göre hazır liste',
    icon: Icons.backpack,
    phases: const {Phase.before},
    disasters: const {Disaster.earthquake},
    builder: (_) => const QuakeBagScreen(),
  ),
  AppModule(
    id: 'car_escape',
    title: 'Araçtan çıkış',
    subtitle: 'Su basan araçtan nasıl çıkılır',
    icon: Icons.directions_car,
    phases: const {Phase.before, Phase.during},
    disasters: const {Disaster.flood},
    builder: (_) => const CarEscapeScreen(),
  ),
  AppModule(
    id: 'smoke',
    title: 'Dumandan korunma',
    subtitle: 'Eğil, ıslak bez, rüzgârı arkana al',
    icon: Icons.cloud,
    phases: const {Phase.before, Phase.during},
    disasters: const {Disaster.fire},
    builder: (_) => const SmokeEscapeScreen(),
  ),

  // ---------- Anında ----------
  AppModule(
    id: 'triage',
    title: 'Canlı triaj',
    subtitle: 'Yaralının önceliğini belirle',
    icon: Icons.medical_services,
    phases: const {Phase.during},
    disasters: allDisasters,
    builder: (_) => const TriageScreen(),
  ),
  AppModule(
    id: 'responder',
    title: 'En yakın müdahaleci',
    subtitle: 'Eğitimli gönüllüyü çağır',
    icon: Icons.directions_run,
    phases: const {Phase.during},
    disasters: allDisasters,
    builder: (_) => const ResponderCallScreen(),
  ),
  AppModule(
    id: 'flood_report',
    title: 'Sel bildir',
    subtitle: 'Bulunduğun yerdeki suyu bildir',
    icon: Icons.water_drop,
    phases: const {Phase.during},
    disasters: const {Disaster.flood},
    builder: (_) => const FloodReportScreen(),
  ),
  AppModule(
    id: 'first_aid',
    title: 'İlk yardım asistanı',
    subtitle: 'Kanama, kırık, yanık',
    icon: Icons.healing,
    phases: const {Phase.during, Phase.after},
    disasters: allDisasters,
    builder: (_) => const FirstAidScreen(),
  ),
  AppModule(
    id: 'nearby',
    title: 'Yakınımdakiler',
    subtitle: 'Toplanma, eczane, hastane. İnternetsiz',
    icon: Icons.place,
    phases: const {Phase.during, Phase.after},
    disasters: allDisasters,
    builder: (_) => const NearbyScreen(),
  ),

  // ---------- Sonra ----------
  AppModule(
    id: 'hazards',
    title: 'Tehlike haritası',
    subtitle: 'Yol çöktü, gaz kaçağı, kopan tel',
    icon: Icons.report_problem,
    phases: const {Phase.after},
    disasters: allDisasters,
    builder: (_) => const HazardMapScreen(),
  ),
  AppModule(
    id: 'needs',
    title: 'İhtiyaç ve destek',
    subtitle: 'Bebek bezi, battaniye iste',
    icon: Icons.shopping_basket,
    phases: const {Phase.after},
    disasters: allDisasters,
    builder: (_) => const NeedsScreen(),
  ),
  AppModule(
    id: 'equipment',
    title: 'Alan ekipmanları',
    subtitle: 'Toplanma alanlarında neler var',
    icon: Icons.build,
    phases: const {Phase.after},
    disasters: allDisasters,
    builder: (_) => const EquipmentScreen(),
  ),
];
