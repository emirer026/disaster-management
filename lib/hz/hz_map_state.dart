part of 'hz_state.dart';

// Harita, olay bildirimi, rota, koridor, araç, nakil ve eşleştirme durumu.
// HzState'in parçasıdır: aynı dinleyici listesini ve bildirim çubuğunu kullanır.

class HzMap {
  HzMap(this._s);

  final HzState _s;

  // ---------------------------------------------------------------- canlı veriler
  List<Incident> incidents = [];
  List<AidPlace> places = [];
  List<Corridor> corridors = [];
  List<Vehicle> vehicles = [];
  List<TransportRequest> myTransports = [];
  List<TransportRequest> driverTransports = [];
  List<TransportRequest> allTransports = [];
  List<SupplyRequest> myAssignments = [];
  Map<String, LatLng> volunteerPoints = {};
  Map<String, DateTime> volunteerLocAt = {};
  DateTime? disasterStart;
  String orsKey = '';

  /// Yıkılan bina bildiriminin haritaya düşmesi için gereken kişi sayısı.
  int collapseThreshold = 10;
  final Set<String> _publicClusters = {};

  List<Incident>? _clusterSrc;
  int _clusterThreshold = -1;
  List<CollapseCluster> _clusters = const [];
  Map<String, CollapseCluster> _clusterOf = const {};

  final Set<String> _seenAssignments = {};
  bool _assignmentsLoaded = false;
  final Map<String, int> _driverStatus = {};
  bool _driverLoaded = false;
  final Map<String, int> _myTransportStatus = {};
  bool _myTransportsLoaded = false;
  final Set<String> _seenIncidents = {};
  bool _incidentsLoaded = false;

  // ---------------------------------------------------------------- konumum
  LatLng? myPoint;
  bool locating = false;

  // ---------------------------------------------------------------- harita ekranı
  /// browse | report | route | summary | addPlace | addCorridor
  String mode = 'browse';
  String layer = 'Tümü';
  String needCategory = 'Tümü';
  String selectedKind = '';
  String selectedId = '';

  /// Haritayı belli noktalara sığdırma isteği (sayaç değişince uygulanır).
  int fitTick = 0;
  List<LatLng> fitPoints = [];

  // Olay bildirme
  LatLng? pickPoint;
  String? pickAddress;
  bool pickAddressLoading = false;
  String reportType = 'yol_kapali';
  final TextEditingController reportNote = TextEditingController();
  bool sending = false;
  int _addressToken = 0;

  // Rota
  LatLng? routeFrom;
  String routeFromName = '';
  LatLng? routeTo;
  String routeToName = '';
  String routeMode = 'yuruyus';
  bool pickingStart = false;
  bool routing = false;
  String? routeError;
  RoutePlan? plan;
  final TextEditingController searchCtrl = TextEditingController();
  List<GeoHit> searchHits = [];
  bool searching = false;
  String? searchError;

  // Gün özeti: 0 bugün, 1 dün, 2 son 7 gün, 3 tümü
  int summaryRange = 0;

  // Yakınımdakiler (OpenStreetMap)
  List<OsmPlace> osmPlaces = [];
  bool osmLoading = false;
  String? osmError;
  String nearbyKind = 'Tümü';

  // İhtiyaç formu
  String needPlaceId = '';
  int needPeople = 1;
  bool needVulnerable = false;

  // Yetkili: yer / koridor ekleme
  final TextEditingController formName = TextEditingController();
  final TextEditingController formNote = TextEditingController();
  String placeKindKey = 'toplanma';
  int formPeople = 0;
  int formVulnerable = 0;
  LatLng? corridorFrom;
  String corridorFromName = '';
  LatLng? corridorTo;
  String corridorToName = '';
  bool corridorAccessible = true;
  bool corridorSaving = false;

  void _changed() => _s._set(() {});

  // ======================================================================
  // DİNLEYİCİLER
  // ======================================================================

  void attach(String me, {required bool admin}) {
    _s._listen(HzFirebase.hazards.orderBy('createdAt', descending: true).limit(400).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      incidents = [for (final d in q.docs) _incidentFrom(d)];
      // Yeni yol kapanması ve ağır tehlikeler herkese anında bildirilir.
      for (final i in incidents) {
        if (_incidentsLoaded &&
            !_seenIncidents.contains(i.id) &&
            i.uid != me &&
            i.active &&
            i.type.key != 'enkaz' &&
            (i.type.blocksRoad || i.type.radius >= 60)) {
          _s._alert('${i.type.label}: ${i.place}');
        }
        _seenIncidents.add(i.id);
      }
      // Yıkılan bina: eşik aşılınca ya da onaylanınca bir kez haber verilir.
      for (final c in collapseClusters) {
        if (isClusterPublic(c) && !_publicClusters.contains(c.id)) {
          if (_incidentsLoaded) {
            _s._alert(c.approved
                ? 'Yıkılan bina doğrulandı: ${c.address}'
                : 'Yıkılan bina: ${c.address} (${c.count} kişi bildirdi)');
          }
          _publicClusters.add(c.id);
        }
      }
      _incidentsLoaded = true;
    });

    _s._listen(HzFirebase.places.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      places = [
        for (final d in q.docs)
          if (_point(d.data()) != null)
            AidPlace(
              id: d.id,
              kind: placeKind(HzState._str(d.data(), 'kind', 'toplanma')),
              name: HzState._str(d.data(), 'name', 'Toplanma alanı'),
              point: _point(d.data())!,
              address: HzState._str(d.data(), 'address'),
              people: HzState._int(d.data(), 'people'),
              vulnerable: HzState._int(d.data(), 'vulnerable'),
              note: HzState._str(d.data(), 'note'),
            ),
      ]..sort((a, b) => a.name.compareTo(b.name));
    });

    _s._listen(HzFirebase.corridors.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      corridors = [for (final d in q.docs) _corridorFrom(d)]..sort((a, b) => a.at.compareTo(b.at));
    });

    _s._listen(HzFirebase.vehicles.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      vehicles = [for (final d in q.docs) _vehicleFrom(d)];
    });

    _s._listen(HzFirebase.appConfig.snapshots(), (DocumentSnapshot<Map<String, dynamic>> snap) {
      final d = snap.data() ?? const <String, dynamic>{};
      final start = d['disasterStart'];
      disasterStart = start is Timestamp ? start.toDate() : null;
      orsKey = (d['orsKey'] as String?) ?? '';
      final t = d['collapseThreshold'];
      collapseThreshold = t is num ? max(1, t.toInt()) : 10;
    });

    _s._listen(HzFirebase.transports.where('uid', isEqualTo: me).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      myTransports = [for (final d in q.docs) _transportFrom(d)]..sort((a, b) => b.at.compareTo(a.at));
      for (final t in myTransports) {
        final before = _myTransportStatus[t.id];
        if (_myTransportsLoaded && before != null && before != t.status && t.status == 1) {
          _s._alert('Aracın yola çıktı: ${t.driverName}${t.driverPhone.isEmpty ? '' : ' • ${formatPhone(t.driverPhone)}'}');
        }
        _myTransportStatus[t.id] = t.status;
      }
      _myTransportsLoaded = true;
    });

    _s._listen(HzFirebase.transports.where('driverUid', isEqualTo: me).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      driverTransports = [for (final d in q.docs) _transportFrom(d)]..sort((a, b) => b.at.compareTo(a.at));
      for (final t in driverTransports) {
        if (_driverLoaded && t.status == 1 && _driverStatus[t.id] != 1) {
          _s._alert('Yeni nakil görevi: ${t.people} kişi • ${t.fromName}');
        }
        _driverStatus[t.id] = t.status;
      }
      _driverLoaded = true;
    });

    _s._listen(HzFirebase.requests.where('matchedUid', isEqualTo: me).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      myAssignments = _s._requestsFrom(q);
      for (final r in myAssignments) {
        if (_assignmentsLoaded && r.statusIndex < 3 && !_seenAssignments.contains(r.docId)) {
          _s._alert('Sana teslimat atandı: ${r.items}');
        }
        _seenAssignments.add(r.docId);
      }
      _assignmentsLoaded = true;
    });

    if (admin) attachAdmin();
  }

  void attachAdmin() {
    _s._listen(HzFirebase.transports.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      allTransports = [for (final d in q.docs) _transportFrom(d)]..sort((a, b) => b.at.compareTo(a.at));
    });
  }

  void detach() {
    incidents = [];
    places = [];
    corridors = [];
    vehicles = [];
    myTransports = [];
    driverTransports = [];
    allTransports = [];
    myAssignments = [];
    volunteerPoints = {};
    volunteerLocAt = {};
    disasterStart = null;
    orsKey = '';
    _seenAssignments.clear();
    _assignmentsLoaded = false;
    _driverStatus.clear();
    _driverLoaded = false;
    _myTransportStatus.clear();
    _myTransportsLoaded = false;
    _seenIncidents.clear();
    _incidentsLoaded = false;
    _publicClusters.clear();
    _clusterSrc = null;
    collapseThreshold = 10;
    clearRoute();
    mode = 'browse';
    selectedKind = '';
    selectedId = '';
    pickPoint = null;
  }

  void dispose() {
    reportNote.dispose();
    searchCtrl.dispose();
    formName.dispose();
    formNote.dispose();
  }

  /// Gönüllü belgelerindeki konumlar (HzState gönüllü dinleyicisinden).
  void readVolunteerPoints(QuerySnapshot<Map<String, dynamic>> q) {
    final points = <String, LatLng>{};
    final at = <String, DateTime>{};
    for (final d in q.docs) {
      final p = _point(d.data());
      if (p == null) continue;
      points[d.id] = p;
      final t = d.data()['locAt'];
      if (t is Timestamp) at[d.id] = t.toDate();
    }
    volunteerPoints = points;
    volunteerLocAt = at;
  }

  // ---------------------------------------------------------------- dönüştürücüler

  static LatLng? _point(Map<String, dynamic> d, [String lat = 'lat', String lng = 'lng']) {
    final a = d[lat];
    final b = d[lng];
    if (a is num && b is num) return LatLng(a.toDouble(), b.toDouble());
    return null;
  }

  Incident _incidentFrom(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final typeKey = HzState._str(data, 'type');
    final title = HzState._str(data, 'title', 'Tehlike');
    final type = typeKey.isEmpty ? incidentType(title) : incidentType(typeKey);
    return Incident(
      id: d.id,
      type: type,
      title: typeKey.isEmpty ? title : type.label,
      point: _point(data),
      address: HzState._str(data, 'address', HzState._str(data, 'location')),
      note: HzState._str(data, 'note'),
      person: HzState._str(data, 'person'),
      uid: HzState._str(data, 'uid'),
      status: HzState._int(data, 'status'),
      confirmedBy: List<String>.from((data['confirmedBy'] as List?) ?? const []),
      at: HzState._ts(data['createdAt']).toDate(),
    );
  }

  Corridor _corridorFrom(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final pts = <LatLng>[
      for (final p in ((data['points'] as List?) ?? const []))
        if (p is GeoPoint) LatLng(p.latitude, p.longitude),
    ];
    return Corridor(
      id: d.id,
      name: HzState._str(data, 'name', 'Koridor'),
      fromName: HzState._str(data, 'fromName'),
      toName: HzState._str(data, 'toName'),
      points: pts,
      status: HzState._int(data, 'status'),
      accessible: data['accessible'] != false,
      note: HzState._str(data, 'note'),
      distance: ((data['distance'] as num?) ?? 0).toDouble(),
      at: HzState._ts(data['createdAt']).toDate(),
    );
  }

  Vehicle _vehicleFrom(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    return Vehicle(
      id: d.id,
      uid: HzState._str(data, 'uid'),
      ownerName: HzState._str(data, 'ownerName'),
      phone: HzState._str(data, 'phone'),
      type: HzState._str(data, 'type', 'Araç'),
      capacity: HzState._int(data, 'capacity'),
      accessible: data['accessible'] == true,
      point: _point(data),
      status: HzState._int(data, 'status'),
      corridorId: HzState._str(data, 'corridorId'),
      note: HzState._str(data, 'note'),
    );
  }

  TransportRequest _transportFrom(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    return TransportRequest(
      id: d.id,
      uid: HzState._str(data, 'uid'),
      person: HzState._str(data, 'person'),
      phone: HzState._str(data, 'phone'),
      from: _point(data, 'fromLat', 'fromLng'),
      fromName: HzState._str(data, 'fromName', 'Konum'),
      toName: HzState._str(data, 'toName'),
      to: _point(data, 'toLat', 'toLng'),
      people: max(1, HzState._int(data, 'people')),
      wheelchair: HzState._int(data, 'wheelchair'),
      note: HzState._str(data, 'note'),
      status: HzState._int(data, 'status'),
      vehicleId: HzState._str(data, 'vehicleId'),
      driverUid: HzState._str(data, 'driverUid'),
      driverName: HzState._str(data, 'driverName'),
      driverPhone: HzState._str(data, 'driverPhone'),
      corridorId: HzState._str(data, 'corridorId'),
      at: HzState._ts(data['createdAt']).toDate(),
    );
  }

  // ======================================================================
  // TÜRETİLEN BİLGİLER
  // ======================================================================

  /// Haritada gösterilen aktif olaylar. Yıkılan bina bildirimleri yalnızca eşik
  /// aşılınca ya da yetkili onaylayınca görünür (bildiren kendi bildirimini görür).
  List<Incident> get activeIncidents =>
      incidents.where((i) => i.active && i.point != null && (isPublic(i) || i.uid == _s.uid)).toList();

  /// Yetkili haritası: onay bekleyenler dahil tüm aktif olaylar.
  List<Incident> get allActiveIncidents => incidents.where((i) => i.active && i.point != null).toList();

  /// Yıkılan bina bildirimlerini konuma göre gruplar (50 m).
  List<CollapseCluster> get collapseClusters {
    if (identical(_clusterSrc, incidents) && _clusterThreshold == collapseThreshold) return _clusters;
    final list = incidents.where((i) => i.type.key == 'enkaz' && i.point != null).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final out = <CollapseCluster>[];
    final of = <String, CollapseCluster>{};
    for (final i in list) {
      CollapseCluster? target;
      for (final c in out) {
        if (metersBetween(c.center, i.point!) <= 50) {
          target = c;
          break;
        }
      }
      if (target == null) {
        target = CollapseCluster(i);
        out.add(target);
      }
      target.add(i);
      of[i.id] = target;
    }
    out.sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : b.lastAt.compareTo(a.lastAt);
    });
    _clusterSrc = incidents;
    _clusterThreshold = collapseThreshold;
    _clusters = out;
    _clusterOf = of;
    return out;
  }

  CollapseCluster? clusterOf(Incident i) {
    collapseClusters;
    return _clusterOf[i.id];
  }

  /// Onaylandı ya da (reddedilmeden) eşik aşıldı.
  bool isClusterPublic(CollapseCluster c) => !c.rejected && (c.approved || c.count >= collapseThreshold);

  bool isPublic(Incident i) {
    if (i.type.key != 'enkaz') return true;
    final c = clusterOf(i);
    return c != null && isClusterPublic(c);
  }

  int get pendingCollapseCount => collapseClusters.where((c) => !c.approved && !c.rejected).length;

  /// "Yol açık" bildirimi, daha önce 60 m içinde bildirilmiş yol kapanmasını kaldırır.
  bool isCleared(Incident i) {
    if (!i.type.blocksRoad || i.point == null) return false;
    for (final o in incidents) {
      if (o.active && o.type.isOpenRoad && o.point != null && o.at.isAfter(i.at)) {
        if (metersBetween(o.point!, i.point!) <= 60) return true;
      }
    }
    return false;
  }

  /// Rotada kaçınılacak noktalar.
  List<RouteObstacle> get obstacles => [
        for (final c in collapseClusters)
          if (isClusterPublic(c) && c.incidents.any((i) => i.active) && !isCleared(c.first))
            RouteObstacle(
              id: c.id,
              point: c.center,
              radius: incidentType('enkaz').radius,
              label: 'Yıkılan bina',
              address: c.address,
            ),
        for (final i in incidents)
          if (i.active && i.point != null && i.type.key != 'enkaz' && i.type.radius > 0 && !isCleared(i))
            RouteObstacle(
              id: i.id,
              point: i.point!,
              radius: i.type.radius,
              label: i.type.label,
              address: i.address,
              blocksRoad: i.type.blocksRoad,
            ),
      ];

  int get closedRoadCount => obstacles.where((o) => o.blocksRoad).length;
  int get dangerCount => obstacles.where((o) => !o.blocksRoad).length;

  /// Rota hesaplandıktan sonra yeni engel çıktıysa true.
  bool get planOutdated {
    final p = plan;
    if (p == null) return false;
    final known = {for (final h in p.stillBlocked) h.obstacle.id};
    for (final o in obstacles) {
      if (known.contains(o.id)) continue;
      if (nearestOnLine(o.point, p.route.points).meters <= o.radius + 8) return true;
    }
    return false;
  }

  /// Koridorun üstündeki engeller.
  List<ObstacleHit> corridorBlocks(Corridor c) {
    if (c.points.length < 2) return const [];
    final out = <ObstacleHit>[];
    for (final o in obstacles) {
      final n = nearestOnLine(o.point, c.points);
      if (n.meters <= o.radius + 10) out.add(ObstacleHit(o, o.address, n.meters));
    }
    return out;
  }

  List<Vehicle> vehiclesOn(Corridor c) => vehicles.where((v) => v.corridorId == c.id && v.status < 2).toList();
  List<Vehicle> get myVehicles => vehicles.where((v) => v.uid == _s.uid).toList();
  List<Vehicle> get readyVehicles => vehicles.where((v) => v.status == 0).toList();

  AidPlace? placeById(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  Corridor? corridorById(String id) {
    for (final c in corridors) {
      if (c.id == id) return c;
    }
    return null;
  }

  Vehicle? vehicleById(String id) {
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  /// Toplanma alanları, konumuma yakından uzağa.
  List<AidPlace> get placesByDistance {
    final list = places.toList();
    final me = myPoint;
    if (me != null) {
      list.sort((a, b) => metersBetween(me, a.point).compareTo(metersBetween(me, b.point)));
    }
    return list;
  }

  String get disasterLabel {
    final start = disasterStart;
    final now = DateTime.now();
    final clock = HzState.nowClock();
    if (start == null) return 'Canlı • $clock';
    final day = now.difference(start).inDays + 1;
    return 'Afet ${max(1, day)}. gün • $clock';
  }

  // ======================================================================
  // GEZİNME VE HARİTA
  // ======================================================================

  void setMode(String m) {
    mode = m;
    if (m != 'report') pickPoint = null;
    if (m != 'route') pickingStart = false;
    if (m == 'addPlace' || m == 'addCorridor') {
      formName.clear();
      formNote.clear();
      formPeople = 0;
      formVulnerable = 0;
      corridorFrom = null;
      corridorTo = null;
      corridorFromName = '';
      corridorToName = '';
    }
    _changed();
  }

  void setLayer(String l) {
    layer = l;
    _changed();
  }

  void setNeedCategory(String c) {
    needCategory = c;
    _changed();
  }

  void select(String kind, String id) {
    // Rota modunda bir alana dokunmak onu hedef yapar.
    if (mode == 'route' && kind == 'place') {
      final p = placeById(id);
      if (p != null) {
        setDestination(p.point, p.name);
        return;
      }
    }
    if (selectedKind == kind && selectedId == id) {
      selectedKind = '';
      selectedId = '';
    } else {
      selectedKind = kind;
      selectedId = id;
    }
    _changed();
  }

  void clearSelection() {
    selectedKind = '';
    selectedId = '';
    _changed();
  }

  void fitTo(List<LatLng> points) {
    if (points.isEmpty) return;
    fitPoints = points;
    fitTick++;
    _changed();
  }

  /// Haritaya dokunulunca: moda göre yer seçer.
  void onMapTap(LatLng p) {
    switch (mode) {
      case 'report':
        setPick(p);
      case 'route':
        if (pickingStart) {
          _setRouteEnd(start: true, p: p);
        } else {
          _setRouteEnd(start: false, p: p);
        }
      case 'addPlace':
        pickPoint = p;
        _lookupAddress(p);
        _changed();
      case 'addCorridor':
        if (corridorFrom == null || corridorTo != null) {
          corridorFrom = p;
          corridorFromName = '';
          corridorTo = null;
          corridorToName = '';
          streetAt(p).then((n) {
            if (corridorFrom == p) {
              corridorFromName = n ?? coordText(p);
              _changed();
            }
          });
        } else {
          corridorTo = p;
          corridorToName = '';
          streetAt(p).then((n) {
            if (corridorTo == p) {
              corridorToName = n ?? coordText(p);
              _changed();
            }
          });
        }
        _changed();
      default:
        if (selectedKind.isNotEmpty) clearSelection();
    }
  }

  /// Konumumu bulur. fit true ise harita oraya gider.
  Future<LatLng?> locate({bool fit = true, bool quiet = false}) async {
    if (locating) return myPoint;
    locating = true;
    _changed();
    final fix = await fetchMyLocation();
    locating = false;
    if (fix.point != null) {
      myPoint = fix.point;
      if (fit) fitTo([fix.point!]);
    } else if (!quiet) {
      _s.showToast(fix.error ?? 'Konum alınamadı.');
    }
    _changed();
    return myPoint;
  }

  // ======================================================================
  // OLAY BİLDİRME
  // ======================================================================

  void startReport({String? type, LatLng? at}) {
    mode = 'report';
    if (type != null) reportType = type;
    reportNote.clear();
    selectedKind = '';
    selectedId = '';
    final p = at ?? myPoint;
    if (p != null) {
      setPick(p);
    } else {
      pickPoint = null;
      pickAddress = null;
      _changed();
    }
  }

  void setReportType(String key) {
    reportType = key;
    _changed();
  }

  void setPick(LatLng p) {
    pickPoint = p;
    _lookupAddress(p);
    _changed();
  }

  Future<void> useMyLocationForReport() async {
    final p = await locate();
    if (p != null) setPick(p);
  }

  void _lookupAddress(LatLng p) {
    final token = ++_addressToken;
    pickAddress = null;
    pickAddressLoading = true;
    streetAt(p).then((name) {
      if (token != _addressToken) return;
      pickAddress = name;
      pickAddressLoading = false;
      _changed();
    });
  }

  Future<void> submitReport() async {
    final p = pickPoint;
    if (p == null) {
      _s.showToast('Önce haritada olayın yerine dokun ya da "Konumum" de.');
      return;
    }
    if (sending) return;
    sending = true;
    _changed();
    final type = incidentType(reportType);
    final address = pickAddress ?? '';
    final ok = await _s._write(() => HzFirebase.hazards.add({
          'uid': _s.uid,
          'person': _s.userName,
          'type': type.key,
          'title': type.label,
          'lat': p.latitude,
          'lng': p.longitude,
          'address': address,
          'location': address.isEmpty ? coordText(p) : address,
          'note': reportNote.text.trim(),
          'high': type.radius >= 45,
          'status': 0,
          'confirmedBy': <String>[],
          'createdAt': FieldValue.serverTimestamp(),
        }));
    sending = false;
    if (ok) {
      reportNote.clear();
      pickPoint = null;
      mode = 'browse';
      if (type.key == 'enkaz') {
        CollapseCluster? near;
        for (final c in collapseClusters) {
          if (metersBetween(c.center, p) <= 50) near = c;
        }
        final reporters = {...?near?.reporters, if (_s.uid != null) _s.uid!};
        final n = reporters.length;
        _s.showToast(near != null && isClusterPublic(near)
            ? 'Bildirimin eklendi. Bu bina zaten haritada; onay sayısı $n oldu.'
            : 'Bildirimin alındı. Bu konum için $n/$collapseThreshold kişi bildirdi. '
                '$collapseThreshold kişiye ulaşınca haritaya eklenir; AFAD ayrıca doğrular.');
      } else {
        _s.showToast(type.isOpenRoad
            ? 'Teşekkürler. Yolun açıldığı haritaya işlendi; rotalar buna göre çizilecek.'
            : '"${type.label}" haritaya işlendi. Rotalar artık bu noktadan kaçınacak.');
      }
    }
    _changed();
  }

  Future<void> confirmIncident(Incident i) async {
    if (i.confirmedBy.contains(_s.uid)) return;
    final ok = await _s._write(() => HzFirebase.hazards.doc(i.id).update({
          'confirmedBy': FieldValue.arrayUnion([_s.uid]),
        }));
    if (ok) _s.showToast('Onayın eklendi. Teşekkürler.');
  }

  /// Kapalı bir yerin açıldığını bildirir (aynı noktaya "Yol açık").
  Future<void> reportOpenAt(Incident i) async {
    final p = i.point;
    if (p == null) return;
    final ok = await _s._write(() => HzFirebase.hazards.add({
          'uid': _s.uid,
          'person': _s.userName,
          'type': 'yol_acik',
          'title': 'Yol açık',
          'lat': p.latitude,
          'lng': p.longitude,
          'address': i.address,
          'location': i.place,
          'note': '"${i.type.label}" bildirimi için: yol artık açık',
          'high': false,
          'status': 0,
          'confirmedBy': <String>[],
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) _s.showToast('Yolun açıldığı işlendi. Rotalar buradan yeniden geçebilir.');
  }

  Future<void> setIncidentStatus(Incident i, int status) async {
    final ok = await _s._write(() => HzFirebase.hazards.doc(i.id).update({'status': status}));
    if (ok) _s.showToast(status == 1 ? '"${i.type.label}" doğrulandı.' : '"${i.type.label}" çözüldü olarak kapatıldı.');
  }

  Future<void> deleteIncident(Incident i) async {
    final ok = await _s._write(() => HzFirebase.hazards.doc(i.id).delete());
    if (ok) {
      if (selectedId == i.id) clearSelection();
      _s.showToast('Bildirim silindi.');
    }
  }

  // ======================================================================
  // ROTA
  // ======================================================================

  /// Rota modunu açar. Başlangıç konumum (alınamazsa haritadan seçilir).
  Future<void> startRoute({LatLng? to, String toName = '', LatLng? from, String fromName = ''}) async {
    mode = 'route';
    selectedKind = '';
    selectedId = '';
    routeError = null;
    plan = null;
    searchHits = [];
    searchError = null;
    if (to != null) {
      routeTo = to;
      routeToName = toName.isEmpty ? coordText(to) : toName;
    }
    if (from != null) {
      routeFrom = from;
      routeFromName = fromName.isEmpty ? coordText(from) : fromName;
    }
    _changed();
    if (routeFrom == null) {
      final p = await locate(fit: false, quiet: true);
      if (p != null && routeFrom == null) {
        routeFrom = p;
        routeFromName = 'Konumum';
      }
      if (routeFrom == null) {
        pickingStart = true;
        routeError = 'Konumun alınamadı. Başlangıç için haritaya dokun.';
      }
      _changed();
    }
    if (routeFrom != null && routeTo != null) await computeRoute();
  }

  void setPickingStart(bool v) {
    pickingStart = v;
    _changed();
  }

  Future<void> useMyLocationAsStart() async {
    final p = await locate(fit: false);
    if (p == null) return;
    routeFrom = p;
    routeFromName = 'Konumum';
    pickingStart = false;
    plan = null;
    _changed();
    if (routeTo != null) await computeRoute();
  }

  void _setRouteEnd({required bool start, required LatLng p}) {
    if (start) {
      routeFrom = p;
      routeFromName = coordText(p);
      pickingStart = false;
    } else {
      routeTo = p;
      routeToName = coordText(p);
    }
    plan = null;
    routeError = null;
    _changed();
    streetAt(p).then((name) {
      if (name == null) return;
      if (start && routeFrom == p) routeFromName = name;
      if (!start && routeTo == p) routeToName = name;
      _changed();
    });
    if (routeFrom != null && routeTo != null) computeRoute();
  }

  Future<void> setDestination(LatLng p, String name) async {
    routeTo = p;
    routeToName = name;
    searchHits = [];
    plan = null;
    routeError = null;
    _changed();
    if (routeFrom == null) {
      final me = await locate(fit: false, quiet: true);
      if (me != null && routeFrom == null) {
        routeFrom = me;
        routeFromName = 'Konumum';
      }
    }
    if (routeFrom == null) {
      pickingStart = true;
      routeError = 'Başlangıç için haritaya dokun ya da "Konumum" de.';
      _changed();
      return;
    }
    await computeRoute();
  }

  void setRouteMode(String m) {
    if (routeMode == m) return;
    routeMode = m;
    _changed();
    if (routeFrom != null && routeTo != null) computeRoute();
  }

  Future<void> searchDestination() async {
    final q = searchCtrl.text.trim();
    if (q.length < 2) {
      searchError = 'En az 2 harf yaz.';
      _changed();
      return;
    }
    searching = true;
    searchError = null;
    searchHits = [];
    _changed();
    // Önce uygulamadaki toplanma alanları.
    final lower = q.toLowerCase();
    final local = [
      for (final p in places)
        if (p.name.toLowerCase().contains(lower)) GeoHit(p.name, p.kind.label, p.point),
    ];
    try {
      final hits = await searchPlaces(q);
      searchHits = [...local, ...hits];
      if (searchHits.isEmpty) searchError = '"$q" bulunamadı. Haritaya dokunarak da hedef seçebilirsin.';
    } catch (_) {
      searchHits = local;
      if (local.isEmpty) searchError = 'Arama yapılamadı. İnternetini kontrol et ya da haritaya dokun.';
    }
    searching = false;
    _changed();
  }

  Future<void> computeRoute() async {
    final a = routeFrom;
    final b = routeTo;
    if (a == null || b == null || routing) return;
    routing = true;
    routeError = null;
    _changed();
    try {
      final result = await planRoute(from: a, to: b, mode: routeMode, obstacles: obstacles, orsKey: orsKey);
      // Bu sırada uçlar değiştiyse sonuç atılır.
      if (routeFrom == a && routeTo == b) {
        plan = result;
        fitTo([a, b, ...result.route.points]);
      }
    } on RouteException catch (e) {
      routeError = e.message;
      plan = null;
    } catch (e) {
      routeError = 'Rota hesaplanamadı. İnternet bağlantını kontrol edip tekrar dene.';
      plan = null;
      debugPrint('Rota hatası: $e');
    }
    routing = false;
    _changed();
  }

  void swapRoute() {
    final f = routeFrom;
    final fn = routeFromName;
    routeFrom = routeTo;
    routeFromName = routeToName;
    routeTo = f;
    routeToName = fn;
    plan = null;
    _changed();
    if (routeFrom != null && routeTo != null) computeRoute();
  }

  void clearRoute() {
    routeTo = null;
    routeToName = '';
    plan = null;
    routeError = null;
    searchHits = [];
    searchError = null;
    pickingStart = false;
    searchCtrl.clear();
  }

  void resetRoute() {
    clearRoute();
    _changed();
  }

  /// "Şu cadde kapalı, şuradan git" açıklaması.
  List<String> routeAdvice(RoutePlan p) {
    final out = <String>[];
    if (p.avoided.isEmpty && p.stillBlocked.isEmpty) {
      out.add('Bu rotada bildirilmiş kapalı yol ya da tehlike yok.');
    }
    for (final h in p.avoided) {
      final where = h.street.isEmpty ? 'Rotadaki bir nokta' : h.street;
      out.add('$where: ${h.obstacle.label.toLowerCase()}. Bu nokta atlandı.');
    }
    if (p.avoided.isNotEmpty) {
      if (p.detourStreets.isNotEmpty) {
        out.add('Bunun yerine ${_join(p.detourStreets)} üzerinden git.');
      } else {
        out.add('Rota kapalı noktanın çevresinden dolaşıyor; haritadaki yeşil çizgiyi izle.');
      }
      final extra = p.route.distance - p.baseline.distance;
      if (extra > 30) out.add('Sapma yolu ${distanceText(extra)} uzatıyor.');
    }
    for (final h in p.stillBlocked) {
      final where = h.street.isEmpty ? 'Rotadaki bir nokta' : h.street;
      out.add('DİKKAT: $where (${h.obstacle.label.toLowerCase()}) atlanamadı. '
          'Bu bölgeye yaklaşma, mümkünse yetkililere danış.');
    }
    return out;
  }

  static String _join(List<String> items) {
    if (items.length <= 1) return items.join();
    return '${items.sublist(0, items.length - 1).join(', ')} ve ${items.last}';
  }

  // ======================================================================
  // GÜN ÖZETİ
  // ======================================================================

  static const List<String> summaryRanges = ['Bugün', 'Dün', 'Son 7 gün', 'Tümü'];

  void setSummaryRange(int i) {
    summaryRange = i;
    _changed();
  }

  List<Incident> get summaryIncidents {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return incidents.where((i) => isPublic(i)).where((i) {
      switch (summaryRange) {
        case 0:
          return !i.at.isBefore(today);
        case 1:
          return !i.at.isBefore(today.subtract(const Duration(days: 1))) && i.at.isBefore(today);
        case 2:
          return !i.at.isBefore(today.subtract(const Duration(days: 6)));
        default:
          return true;
      }
    }).toList();
  }

  /// Özet metni (kopyalamak ya da duyuru olarak yayınlamak için).
  String summaryText() {
    final list = summaryIncidents;
    final closed = list.where((i) => i.active && i.type.blocksRoad && !isCleared(i)).toList();
    final opened = list.where((i) => i.type.isOpenRoad || (i.type.blocksRoad && (isCleared(i) || i.status == 2))).toList();
    final dangers = list.where((i) => i.active && !i.type.blocksRoad && !i.type.isOpenRoad).toList();
    final b = StringBuffer('Akım durum özeti (${summaryRanges[summaryRange].toLowerCase()}, saat ${HzState.nowClock()})\n');
    b.writeln('Toplam ${list.length} bildirim.');
    b.writeln();
    b.writeln('KAPALI YOLLAR (${closed.length}):');
    for (final i in closed) {
      b.writeln('- ${i.place}: ${i.type.label.toLowerCase()}');
    }
    if (closed.isEmpty) b.writeln('- Yok');
    b.writeln();
    b.writeln('AÇILAN YOLLAR (${opened.length}):');
    for (final i in opened) {
      b.writeln('- ${i.place}');
    }
    if (opened.isEmpty) b.writeln('- Yok');
    b.writeln();
    b.writeln('TEHLİKELER (${dangers.length}):');
    for (final i in dangers) {
      b.writeln('- ${i.type.label}: ${i.place}');
    }
    if (dangers.isEmpty) b.writeln('- Yok');
    return b.toString().trim();
  }

  Future<void> copySummary() async {
    await Clipboard.setData(ClipboardData(text: summaryText()));
    _s.showToast('Özet panoya kopyalandı.');
  }

  Future<void> publishSummary() async {
    final ok = await _s.sendAnnouncement(summaryText(), level: closedRoadCount > 0 ? 'Uyarı' : 'Bilgi');
    if (ok) _s.showToast('Durum özeti AFAD kanalında yayınlandı.');
  }

  // ======================================================================
  // YAKINIMDAKİLER (OpenStreetMap)
  // ======================================================================

  Future<void> loadOsmPlaces({bool force = false}) async {
    if (osmLoading || (osmPlaces.isNotEmpty && !force)) return;
    osmLoading = true;
    osmError = null;
    _changed();
    final center = myPoint ?? await locate(fit: false, quiet: true) ?? sakaryaCenter;
    try {
      osmPlaces = await fetchOsmPlaces(center);
      if (osmPlaces.isEmpty) osmError = 'Çevrende kayıtlı yer bulunamadı.';
    } catch (e) {
      osmError = 'Yerler alınamadı. İnternetini kontrol edip yenile.\n(Ayrıntı: $e)';
      debugPrint('Yakındaki yerler: $e');
    }
    osmLoading = false;
    _changed();
  }

  void setNearbyKind(String k) {
    nearbyKind = k;
    _changed();
  }

  // ======================================================================
  // İHTİYAÇ FORMU
  // ======================================================================

  void setNeedPlace(String id) {
    needPlaceId = needPlaceId == id ? '' : id;
    _changed();
  }

  void setNeedPeople(int n) {
    needPeople = n.clamp(1, 5000);
    _changed();
  }

  void toggleNeedVulnerable() {
    needVulnerable = !needVulnerable;
    _changed();
  }

  /// İhtiyaç talebinin teslim yeri (alan seçildiyse onun konumu, yoksa benim konumum).
  Future<({LatLng? point, String name, String placeId})> needTarget() async {
    final place = placeById(needPlaceId);
    if (place != null) return (point: place.point, name: place.name, placeId: place.id);
    final me = myPoint ?? await locate(fit: false, quiet: true);
    if (me == null) return (point: null, name: 'Konum paylaşılmadı', placeId: '');
    final street = await streetAt(me);
    return (point: me, name: street ?? 'Bulunduğum konum', placeId: '');
  }

  // ======================================================================
  // GÖNÜLLÜ: KONUM PAYLAŞ, TESLİMAT
  // ======================================================================

  Future<void> shareVolunteerLocation() async {
    if (!_s.isApprovedVolunteer) return;
    final p = await locate(fit: false);
    if (p == null) return;
    final ok = await _s._write(() => HzFirebase.volunteers.doc(_s.uid).update({
          'lat': p.latitude,
          'lng': p.longitude,
          'locAt': FieldValue.serverTimestamp(),
        }));
    if (ok) _s.showToast('Konumun koordinasyon ekibiyle paylaşıldı. Sana en yakın işler atanacak.');
  }

  Future<void> deliverRequest(SupplyRequest r) async {
    final ok = await _s._write(() => HzFirebase.requests.doc(r.docId).update({
          'statusIndex': 3,
          'deliveredAt': FieldValue.serverTimestamp(),
        }));
    if (ok) _s.showToast('${r.id} teslim edildi olarak işaretlendi. Teşekkürler!');
  }

  // ======================================================================
  // ARAÇ VE NAKİL
  // ======================================================================

  Future<bool> offerVehicle({
    required String type,
    required int capacity,
    required bool accessible,
    required String note,
  }) async {
    final p = myPoint ?? await locate(fit: false, quiet: true);
    final ok = await _s._write(() => HzFirebase.vehicles.add({
          'uid': _s.uid,
          'ownerName': _s.userName,
          'phone': _s.phone,
          'type': type,
          'capacity': capacity,
          'accessible': accessible,
          'lat': p?.latitude,
          'lng': p?.longitude,
          'status': 0,
          'corridorId': '',
          'note': note.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) _s.showToast('Aracın lojistik havuzuna eklendi. Görev atanınca bildirim alacaksın.');
    return ok;
  }

  Future<void> setVehicleStatus(Vehicle v, int status) async {
    final ok = await _s._write(() => HzFirebase.vehicles.doc(v.id).update({'status': status}));
    if (ok) _s.showToast('${v.type}: ${vehicleStatuses[status]}');
  }

  Future<void> setVehicleCorridor(Vehicle v, String corridorId) async {
    final ok = await _s._write(() => HzFirebase.vehicles.doc(v.id).update({'corridorId': corridorId}));
    if (ok) {
      final c = corridorById(corridorId);
      _s.showToast(c == null ? '${v.type} koridordan çıkarıldı.' : '${v.type} → ${c.name}');
    }
  }

  Future<void> deleteVehicle(Vehicle v) async {
    final ok = await _s._write(() => HzFirebase.vehicles.doc(v.id).delete());
    if (ok) _s.showToast('Araç listeden kaldırıldı.');
  }

  Future<bool> requestTransport({
    required int people,
    required int wheelchair,
    required String toPlaceId,
    required String corridorId,
    required String note,
  }) async {
    final me = myPoint ?? await locate(fit: false, quiet: true);
    final fromName = me == null ? 'Konum paylaşılmadı' : (await streetAt(me) ?? 'Bulunduğum konum');
    final place = placeById(toPlaceId);
    final ok = await _s._write(() => HzFirebase.transports.add({
          'uid': _s.uid,
          'person': _s.userName,
          'phone': _s.phone,
          'fromLat': me?.latitude,
          'fromLng': me?.longitude,
          'fromName': fromName,
          'toName': place?.name ?? '',
          'toLat': place?.point.latitude,
          'toLng': place?.point.longitude,
          'people': people,
          'wheelchair': wheelchair,
          'note': note.trim(),
          'corridorId': corridorId,
          'status': 0,
          'vehicleId': '',
          'driverUid': '',
          'driverName': '',
          'driverPhone': '',
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) {
      _s.showToast(me == null
          ? 'Talebin alındı. Konumun alınamadı; ekip seni telefonla arayacak.'
          : 'Nakil talebin koordinasyon ekibine iletildi.');
    }
    return ok;
  }

  Future<void> cancelTransport(TransportRequest t) async {
    final ok = await _s._write(() => HzFirebase.transports.doc(t.id).update({'status': 3}));
    if (ok) _s.showToast('Nakil talebin iptal edildi.');
  }

  /// Yetkili: nakil talebine araç atar.
  Future<void> assignTransport(TransportRequest t, Vehicle v) async {
    final ok = await _s._write(() async {
      final batch = HzFirebase.db.batch();
      batch.update(HzFirebase.transports.doc(t.id), {
        'status': 1,
        'vehicleId': v.id,
        'driverUid': v.uid,
        'driverName': v.ownerName,
        'driverPhone': v.phone,
        'assignedAt': FieldValue.serverTimestamp(),
      });
      batch.update(HzFirebase.vehicles.doc(v.id), {'status': 1});
      await batch.commit();
    });
    if (ok) {
      _s.showToast('${t.person} için ${v.type} (${v.ownerName}) yola çıkarıldı.');
      await _s.notifyAssignment(
        toUid: v.uid,
        toName: v.ownerName,
        toPhone: v.phone,
        text: 'Nakil: ${t.person}${t.phone.isEmpty ? '' : ' ${formatPhone(t.phone)}'} • ${t.people} kişi'
            '${t.wheelchair > 0 ? ' (${t.wheelchair} tekerlekli sandalye)' : ''} • Nereden: ${t.fromName}'
            '${t.toName.isEmpty ? '' : ' • Nereye: ${t.toName}'}. Rota için: Erişilebilir ulaşım ekranı.',
      );
    }
  }

  /// Yetkili ya da sürücü: nakli tamamlar, aracı yeniden hazıra alır.
  Future<void> finishTransport(TransportRequest t) async {
    final ok = await _s._write(() async {
      final batch = HzFirebase.db.batch();
      batch.update(HzFirebase.transports.doc(t.id), {'status': 2});
      final v = vehicleById(t.vehicleId);
      if (v != null && (_s.isAdmin || v.uid == _s.uid)) {
        batch.update(HzFirebase.vehicles.doc(v.id), {'status': 0});
      }
      await batch.commit();
    });
    if (ok) _s.showToast('Nakil tamamlandı.');
  }

  /// Bir noktaya en yakın hazır araçlar (tekerlekli sandalye varsa uygun olanlar önce).
  List<({Vehicle vehicle, double? meters})> vehicleCandidates(TransportRequest t) {
    final list = [
      for (final v in vehicles)
        if (v.status == 0)
          (vehicle: v, meters: (t.from != null && v.point != null) ? metersBetween(t.from!, v.point!) : null),
    ];
    list.sort((a, b) {
      if (t.wheelchair > 0 && a.vehicle.accessible != b.vehicle.accessible) return a.vehicle.accessible ? -1 : 1;
      final cap = (b.vehicle.capacity >= t.people ? 1 : 0) - (a.vehicle.capacity >= t.people ? 1 : 0);
      if (cap != 0) return cap;
      return (a.meters ?? 1e9).compareTo(b.meters ?? 1e9);
    });
    return list;
  }

  // ======================================================================
  // YETKİLİ: EŞLEŞTİRME
  // ======================================================================

  /// Talebe uygun gönüllüler: beceri uyanlar önce, sonra yakından uzağa.
  List<({VolunteerProfile volunteer, double? meters, bool skill, int busy})> candidatesFor(SupplyRequest r) {
    final wanted = skillsFor(r).map((e) => e.toLowerCase()).toSet();
    final target = r.hasPoint ? LatLng(r.lat!, r.lng!) : null;
    final list = [
      for (final v in _s.volunteers)
        (
          volunteer: v,
          meters: (target != null && volunteerPoints[v.uid] != null)
              ? metersBetween(target, volunteerPoints[v.uid]!)
              : null,
          skill: v.skills.any((s) => wanted.contains(s.toLowerCase())),
          busy: _s.adminRequests.where((x) => x.matchedUid == v.uid && x.statusIndex < 3).length,
        ),
    ];
    list.sort((a, b) {
      if (a.skill != b.skill) return a.skill ? -1 : 1;
      if (a.busy != b.busy) return a.busy.compareTo(b.busy);
      return (a.meters ?? 1e9).compareTo(b.meters ?? 1e9);
    });
    return list;
  }

  Future<void> assignRequest(SupplyRequest r, VolunteerProfile v) async {
    final ok = await _s._write(() => HzFirebase.requests.doc(r.docId).update({
          'matchedUid': v.uid,
          'matchedName': v.name,
          'matchedPhone': v.phone,
          'statusIndex': 2,
          'matchedAt': FieldValue.serverTimestamp(),
        }));
    if (ok) {
      _s.showToast('${r.id}: ${v.name} görevlendirildi. Mesaj kutusuna da bildirim gitti.');
      await _s.notifyAssignment(
        toUid: v.uid,
        toName: v.name,
        toPhone: v.phone,
        text: '${r.id} teslimatı: ${r.items} • ${r.placeName.isEmpty ? 'teslim yeri belirtilmedi' : r.placeName}'
            ' (${r.people} kişi)${r.vulnerable ? ' • engelli/yaşlı/hasta var' : ''}. '
            'Talep sahibi: ${r.person}${r.phone.isEmpty ? '' : ' ${formatPhone(r.phone)}'}. '
            'Rota ve "Teslim ettim" için: Sonra sekmesi.',
      );
    }
  }

  Future<void> unassignRequest(SupplyRequest r) async {
    final ok = await _s._write(() => HzFirebase.requests.doc(r.docId).update({
          'matchedUid': '',
          'matchedName': '',
          'matchedPhone': '',
          'statusIndex': 1,
        }));
    if (ok) _s.showToast('${r.id}: eşleştirme kaldırıldı.');
  }

  // ======================================================================
  // YETKİLİ: YERLER, KORİDORLAR, AYARLAR
  // ======================================================================

  void setPlaceKind(String k) {
    placeKindKey = k;
    _changed();
  }

  void setFormPeople(int n) {
    formPeople = max(0, n);
    _changed();
  }

  void setFormVulnerable(int n) {
    formVulnerable = max(0, n);
    _changed();
  }

  Future<void> savePlace() async {
    final p = pickPoint;
    final name = formName.text.trim();
    if (p == null) {
      _s.showToast('Haritada yerin üstüne dokun.');
      return;
    }
    if (name.isEmpty) {
      _s.showToast('Yerin adını yaz.');
      return;
    }
    final ok = await _s._write(() => HzFirebase.places.add({
          'kind': placeKindKey,
          'name': name,
          'lat': p.latitude,
          'lng': p.longitude,
          'address': pickAddress ?? '',
          'people': formPeople,
          'vulnerable': formVulnerable,
          'note': formNote.text.trim(),
          'createdBy': _s.uid,
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) {
      _s.showToast('$name haritaya eklendi.');
      pickPoint = null;
      mode = 'browse';
      _changed();
    }
  }

  Future<void> updatePlaceCounts(AidPlace p, {required int people, required int vulnerable}) async {
    final ok = await _s._write(() => HzFirebase.places.doc(p.id).update({
          'people': max(0, people),
          'vulnerable': max(0, vulnerable),
        }));
    if (ok) _s.showToast('${p.name} güncellendi.');
  }

  Future<void> deletePlace(AidPlace p) async {
    final ok = await _s._write(() => HzFirebase.places.doc(p.id).delete());
    if (ok) {
      if (selectedId == p.id) clearSelection();
      _s.showToast('${p.name} kaldırıldı.');
    }
  }

  void setCorridorAccessible(bool v) {
    corridorAccessible = v;
    _changed();
  }

  /// İki nokta arasını kapalı yollardan kaçınarak hesaplar ve koridor olarak kaydeder.
  Future<void> createCorridor() async {
    final a = corridorFrom;
    final b = corridorTo;
    final name = formName.text.trim();
    if (a == null || b == null) {
      _s.showToast('Haritada önce başlangıç, sonra varış noktasına dokun.');
      return;
    }
    if (name.isEmpty) {
      _s.showToast('Koridora bir ad ver.');
      return;
    }
    if (corridorSaving) return;
    corridorSaving = true;
    _changed();
    try {
      final result = await planRoute(
        from: a,
        to: b,
        mode: corridorAccessible ? 'engelsiz' : 'arac',
        obstacles: obstacles,
        orsKey: orsKey,
      );
      final ok = await _s._write(() => HzFirebase.corridors.add({
            'name': name,
            'fromName': corridorFromName.isEmpty ? coordText(a) : corridorFromName,
            'toName': corridorToName.isEmpty ? coordText(b) : corridorToName,
            'points': _thin(result.route.points).map((p) => GeoPoint(p.latitude, p.longitude)).toList(),
            'distance': result.route.distance,
            'status': result.stillBlocked.isEmpty ? 0 : 1,
            'accessible': corridorAccessible,
            'note': formNote.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          }));
      if (ok) {
        _s.showToast(result.stillBlocked.isEmpty
            ? '$name koridoru oluşturuldu (${distanceText(result.route.distance)}).'
            : '$name oluşturuldu ama bir engel atlanamadı; durumu "Kısıtlı".');
        mode = 'browse';
        corridorFrom = null;
        corridorTo = null;
      }
    } on RouteException catch (e) {
      _s.showToast(e.message);
    } catch (_) {
      _s.showToast('Koridor rotası hesaplanamadı. İnterneti kontrol edip tekrar dene.');
    }
    corridorSaving = false;
    _changed();
  }

  /// Koridoru güncel engellere göre yeniden hesaplar.
  Future<void> recalcCorridor(Corridor c) async {
    if (c.points.length < 2) return;
    _s.showToast('${c.name} yeniden hesaplanıyor...');
    try {
      final result = await planRoute(
        from: c.points.first,
        to: c.points.last,
        mode: c.accessible ? 'engelsiz' : 'arac',
        obstacles: obstacles,
        orsKey: orsKey,
      );
      final ok = await _s._write(() => HzFirebase.corridors.doc(c.id).update({
            'points': _thin(result.route.points).map((p) => GeoPoint(p.latitude, p.longitude)).toList(),
            'distance': result.route.distance,
            'status': result.stillBlocked.isEmpty ? 0 : 1,
          }));
      if (ok) {
        _s.showToast(result.stillBlocked.isEmpty
            ? '${c.name} engellerden kaçacak şekilde güncellendi.'
            : '${c.name} güncellendi ama bir engel atlanamadı.');
      }
    } on RouteException catch (e) {
      _s.showToast(e.message);
    } catch (_) {
      _s.showToast('Koridor yeniden hesaplanamadı.');
    }
  }

  Future<void> setCorridorStatus(Corridor c, int status) async {
    final ok = await _s._write(() => HzFirebase.corridors.doc(c.id).update({'status': status}));
    if (ok) _s.showToast('${c.name}: ${corridorStatuses[status]}');
  }

  Future<void> deleteCorridor(Corridor c) async {
    final ok = await _s._write(() async {
      final batch = HzFirebase.db.batch();
      batch.delete(HzFirebase.corridors.doc(c.id));
      for (final v in vehicles.where((v) => v.corridorId == c.id)) {
        batch.update(HzFirebase.vehicles.doc(v.id), {'corridorId': ''});
      }
      await batch.commit();
    });
    if (ok) _s.showToast('${c.name} silindi.');
  }

  /// Yıkılan bina kümesindeki tüm bildirimlerin durumunu değiştirir.
  /// 1: onayla, 2: reddet, 0: yeniden incelemeye al.
  Future<void> setClusterStatus(CollapseCluster c, int status) async {
    final ok = await _s._write(() async {
      final batch = HzFirebase.db.batch();
      for (final i in c.incidents) {
        batch.update(HzFirebase.hazards.doc(i.id), {'status': status});
      }
      await batch.commit();
    });
    if (ok) {
      _s.showToast(switch (status) {
        1 => 'Onaylandı: ${c.address}. Haritada ve rotalarda kullanılıyor.',
        2 => 'Reddedildi: ${c.address}. Haritadan kaldırıldı.',
        _ => 'Yeniden incelemeye alındı: ${c.address}',
      });
    }
  }

  Future<void> setCollapseThreshold(int n) async {
    final v = max(1, n);
    final ok = await _s._write(() => HzFirebase.appConfig.set({'collapseThreshold': v}, SetOptions(merge: true)));
    if (ok) _s.showToast('Yıkılan bina eşiği $v kişi olarak kaydedildi.');
  }

  Future<void> setDisasterStartNow() async {
    final ok = await _s._write(() => HzFirebase.appConfig.set({
          'disasterStart': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)));
    if (ok) _s.showToast('Afet başlangıcı şimdi olarak ayarlandı.');
  }

  Future<void> saveOrsKey(String key) async {
    final ok = await _s._write(() => HzFirebase.appConfig.set({'orsKey': key.trim()}, SetOptions(merge: true)));
    if (ok) {
      _s.showToast(key.trim().isEmpty
          ? 'Rota anahtarı kaldırıldı; yedek rota servisi kullanılacak.'
          : 'Rota anahtarı kaydedildi. Kapalı yollar artık kesin olarak atlanacak.');
    }
  }

  /// Çok uzun çizgileri seyreltir (Firestore belgesi küçük kalsın).
  static List<LatLng> _thin(List<LatLng> pts) {
    if (pts.length <= 400) return pts;
    final step = pts.length / 400;
    final out = <LatLng>[];
    for (var i = 0.0; i < pts.length; i += step) {
      out.add(pts[i.floor()]);
    }
    if (out.last != pts.last) out.add(pts.last);
    return out;
  }
}
