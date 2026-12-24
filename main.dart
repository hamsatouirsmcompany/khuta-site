import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'api.dart';
import 'splash.dart';
import 'admin_offers.dart';
import 'broadcast.dart';
import 'push.dart';

const navy = Color(0xFF062A45), gold = Color(0xFFC9A24A), tint = Color(0xFFEEF4F8);
const khutaRed = Color(0xFFA83B34);

final navKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.init();
  runApp(const HamsaApp());
  unawaited(Push.init(navKey)); // إشعارات العروض الجديدة (من غير ما تعطّل فتح التطبيق)
}

class HamsaApp extends StatelessWidget {
  const HamsaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: navKey,
        title: 'خُطى للحج والعمرة',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'SFMada',
          colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, secondary: gold),
          appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: navy, surfaceTintColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, centerTitle: true, shape: Border(bottom: BorderSide(color: gold, width: 3))),
          navigationBarTheme: const NavigationBarThemeData(indicatorColor: gold, backgroundColor: Colors.white),
        ),
        home: const SplashPage(),
      );
}

class Home extends StatefulWidget {
  final int initial;
  const Home({super.key, this.initial = 0});
  @override
  State<Home> createState() => _HomeS();
}

class _HomeS extends State<Home> {
  late int i = widget.initial;
  final Set<int> seen = {}; // التابات اللي اتفتحت (بتتحمّل أول ما تتفتح)
  @override
  void initState() { super.initState(); offersInSection.value = false; }
  static const titles = ['العروض', 'الفنادق', 'الفائزون', 'البث المباشر', 'حسابي'];
  static const _icons = [
    [Icons.local_offer_outlined, Icons.local_offer],
    [Icons.hotel_outlined, Icons.hotel],
    [Icons.emoji_events_outlined, Icons.emoji_events],
    [Icons.live_tv_outlined, Icons.live_tv],
    [Icons.person_outline, Icons.person],
  ];

  // عنوان الصفحة تحت الشريط: خط كبير بكحلي مع ظل ذهبي وزخرفة على الجانبين
  Widget _titleBar() {
    Widget line(bool right) => Expanded(
          child: Container(
            height: 2.4,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), gradient: LinearGradient(colors: right ? const [gold, Color(0x00C9A24A)] : const [Color(0x00C9A24A), gold])),
          ),
        );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, -.35), end: Offset.zero).animate(a), child: c)),
      child: Padding(
        key: ValueKey(i),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
        child: Row(children: [
          line(true),
          const SizedBox(width: 10),
          const Text('✦', style: TextStyle(color: gold, fontSize: 15)),
          const SizedBox(width: 10),
          Text(titles[i], style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: navy, letterSpacing: .4, height: 1.2, shadows: [Shadow(color: Color(0x99C9A24A), offset: Offset(2.2, 2.2))])),
          const SizedBox(width: 10),
          const Text('✦', style: TextStyle(color: gold, fontSize: 15)),
          const SizedBox(width: 10),
          line(false),
        ]),
      ),
    );
  }

  Widget _navItem(int k) {
    final sel = i == k;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => i = k),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: sel ? gold : Colors.transparent, borderRadius: BorderRadius.circular(20), boxShadow: sel ? const [BoxShadow(color: Color(0x44B88A3A), blurRadius: 10, offset: Offset(0, 3))] : null),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedScale(scale: sel ? 1.18 : 1.0, duration: const Duration(milliseconds: 260), curve: Curves.easeOutBack, child: Icon(_icons[k][sel ? 1 : 0] as IconData, size: 24, color: sel ? navy : const Color(0xFF7A8296))),
            const SizedBox(height: 3),
            Text(titles[k] == 'البث المباشر' ? 'البث' : titles[k], maxLines: 1, style: TextStyle(fontSize: 11.5, fontWeight: sel ? FontWeight.w800 : FontWeight.w500, color: sel ? navy : const Color(0xFF7A8296))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    seen.add(i);
    final builders = <Widget Function()>[() => const OffersPage(), () => const HotelsPage(), () => const WinnersPage(), () => LivePage(active: i == 3), () => AccountPage(onChanged: () => setState(() {}))];
    final pages = [for (var k = 0; k < builders.length; k++) seen.contains(k) ? builders[k]() : const SizedBox.shrink()];
    return ValueListenableBuilder<bool>(
      valueListenable: offersInSection,
      builder: (context, inSec, _) => PopScope(
        // الرجوع من الموبايل: لو جوه قسم في العروض يرجع لاختيار القسم، غير كده يرجع للصفحة الرئيسية (مش بيقفل التطبيق)
        canPop: !(i == 0 && inSec),
        onPopInvokedWithResult: (didPop, _) { if (!didPop) offersInSection.value = false; },
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: navy,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            shape: const Border(bottom: BorderSide(color: gold, width: 3)),
            leading: IconButton(icon: const Icon(Icons.home_rounded, size: 28), tooltip: 'الصفحة الرئيسية', onPressed: () => Navigator.pop(context)),
            title: Image.asset('assets/splash/logo.webp', height: 46, errorBuilder: (_, __, ___) => const Text('خُطى للحج والعمرة', style: TextStyle(color: navy, fontWeight: FontWeight.w800))),
            actions: [
              IconButton(icon: const Icon(Icons.photo_library_outlined), tooltip: 'الصور', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GalleryPage()))),
              IconButton(icon: const Icon(Icons.support_agent), tooltip: 'تواصل معنا', onPressed: () => showContact(context)),
            ],
          ),
          body: Column(children: [_titleBar(), Expanded(child: IndexedStack(index: i, children: pages))]),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), boxShadow: [BoxShadow(color: navy.withOpacity(.16), blurRadius: 20, offset: const Offset(0, -4))]),
            child: SafeArea(
              top: false,
              child: Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 8), child: Row(children: [for (var k = 0; k < 5; k++) _navItem(k)])),
            ),
          ),
        ),
      ),
    );
  }
}


// نفس منطق offers.html: صورة العرض لو موجودة، وإلا صورة تلقائية حسب التصنيف
const picByCat = {
  'cash': ['kaaba-sky', 'haram-crowd', 'kaaba-day'],
  'tayseer': ['madinah-sunset', 'nabawi-minarets', 'madinah-lamp'],
  'hajj': ['kaaba-aerial', 'hajar-aswad', 'nabawi-towers'],
};
String offerImg(Map o) {
  final u = '${o['image'] ?? ''}'.trim();
  if (RegExp(r'^(https://|images/)').hasMatch(u)) return imgUrl(u);
  final a = picByCat['${o['category']}'] ?? picByCat['cash']!;
  var h = 0;
  for (final c in '${o['title']}'.codeUnits) { h = (h * 31 + c) & 0xFFFFFFFF; }
  return '${site}images/${a[h % a.length]}.webp';
}

// بتقول لـ Home إن صفحة العروض جوه قسم (عشان زرار الرجوع يرجّع لاختيار القسم الأول)
final offersInSection = ValueNotifier<bool>(false);

void snack(BuildContext c, String t) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

// ---------------- العروض ----------------
class OffersPage extends StatefulWidget {
  const OffersPage({super.key});
  @override
  State<OffersPage> createState() => _OffersS();
}

// ---- قسم من أقسام العروض (التيسير / الكاش / الحج) ----
class _Cat {
  final String key, name, tag, img;
  final IconData icon;
  final List<String> perks;
  const _Cat(this.key, this.name, this.tag, this.img, this.icon, this.perks);
}

const _cats = [
  _Cat('tayseer', 'عمرة التيسير', 'ادفع على أقساط مريحة، وسافر لما تجهز', 'madinah-sunset', Icons.volunteer_activism, ['من غير مقدم', 'من غير فوايد', 'قرعة كل 3 شهور']),
  _Cat('cash', 'عمرة الكاش', 'رحلات بمواعيد وأسعار واضحة، احجز مكانك على طول', 'kaaba-sky', Icons.payments_outlined, ['أسعار واضحة', 'مواعيد محددة', 'حجز مباشر']),
  _Cat('hajj', 'الحج · موسم 1448هـ', 'برامج لكل ميزانية مع إشراف ديني وإداري متكامل', 'kaaba-aerial', Icons.mosque_outlined, ['9 برامج', 'مشرفين دينيين', 'هدايا لكل حاج']),
];

// حركة ظهور ناعمة (تتأخر حسب ترتيب العنصر)
class Reveal extends StatelessWidget {
  final Widget child;
  final int i;
  const Reveal({super.key, required this.child, this.i = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 420 + (i > 6 ? 6 : i) * 110),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 28), child: c)),
        child: child,
      );
}

class _OffersS extends State<OffersPage> {
  List offers = [];
  bool loading = true, failed = false;
  String? cat; // null = شاشة اختيار القسم
  @override
  void initState() { super.initState(); load(); offersInSection.addListener(_syncBack); }
  @override
  void dispose() { offersInSection.removeListener(_syncBack); super.dispose(); }
  void _syncBack() { if (!offersInSection.value && cat != null && mounted) setState(() => cat = null); }
  void _setCat(String? v) { setState(() => cat = v); offersInSection.value = v != null; }
  Future<void> load() async {
    final saved = await Api.cached('offers');
    if (saved != null && mounted && offers.isEmpty) setState(() { offers = (saved['offers'] as List?) ?? []; loading = false; });
    try {
      final j = await Api.get('offers');
      setState(() { offers = (j['offers'] as List?) ?? []; loading = false; failed = false; });
    } catch (_) { setState(() { loading = false; failed = offers.isEmpty; }); }
  }

  int countOf(String k) => offers.where((o) => '${o['category']}' == k).length;
  String catImg(_Cat c) => '${site}images/${c.img}.webp';

  Widget logoChip({double h = 54}) => Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.96), borderRadius: BorderRadius.circular(14)),
        child: Image.asset('assets/splash/logo-taiseer.png', height: h, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
      );

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (failed) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('مشكلة في الاتصال'), TextButton(onPressed: () { setState(() => loading = true); load(); }, child: const Text('جرّب تاني'))]));
    return RefreshIndicator(
      onRefresh: load,
      child: cat == null ? landing() : section(_cats.firstWhere((c) => c.key == cat)),
    );
  }

  // ===== الشاشة الأولى: حابب تشوف عروض أنهي نوع؟ =====
  Widget landing() => ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 24), children: [
        Reveal(
          child: Column(children: [
            const Text('✦', style: TextStyle(color: gold, fontSize: 22)),
            const SizedBox(height: 4),
            const Text('حابب تشوف عروض أنهي نوع؟', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: navy, height: 1.4)),
            const SizedBox(height: 6),
            Text('اختار رحلتك، وإحنا نوصّلك لبيت الله براحة', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey.shade700)),
            const SizedBox(height: 20),
          ]),
        ),
        for (var k = 0; k < _cats.length; k++) Reveal(i: k + 1, child: catCard(_cats[k])),
      ]);

  Widget catCard(_Cat c) {
    final n = countOf(c.key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Material(
        color: Colors.white,
        elevation: 7,
        shadowColor: navy.withOpacity(.35),
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _setCat(c.key),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 175,
              child: Stack(fit: StackFit.expand, children: [
                NetImg(catImg(c), fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: navy)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x14000000), Color(0xDD04304F)]))),
                if (c.key == 'tayseer') PositionedDirectional(top: 12, end: 12, child: logoChip()),
                PositionedDirectional(
                  bottom: 12, start: 16, end: 16,
                  child: Row(children: [
                    Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: gold, shape: BoxShape.circle), child: Icon(c.icon, color: navy, size: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(c.name, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black54, blurRadius: 6)]))),
                  ]),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.tag, style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.black87)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, children: [for (final p in c.perks) _pill(p)]),
                const SizedBox(height: 14),
                Row(children: [
                  Text(n == 0 ? 'قريبًا' : '$n ${n > 2 ? 'عروض' : 'عرض'} متاحة', style: const TextStyle(color: Color(0xFF8A6A22), fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(24)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('شوف العروض', style: TextStyle(color: navy, fontWeight: FontWeight.bold)), SizedBox(width: 6), Icon(Icons.arrow_back, color: navy, size: 18)]),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _pill(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFCDDBE6))),
        child: Text(t, style: const TextStyle(fontSize: 12.5, color: navy, fontWeight: FontWeight.w600)),
      );

  // ===== شاشة القسم: صورة + شرح + العروض =====
  Widget section(_Cat c) {
    final list = offers.where((o) => '${o['category']}' == c.key).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 24), children: [
      Reveal(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 200,
            child: Stack(fit: StackFit.expand, children: [
              NetImg(catImg(c), fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: navy)),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x33000000), Color(0xE604304F)]))),
              PositionedDirectional(
                top: 12, start: 12,
                child: Material(
                  color: Colors.black45,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _setCat(null),
                    child: const Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.arrow_back, color: Colors.white, size: 18), SizedBox(width: 6), Text('كل الأقسام', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))])),
                  ),
                ),
              ),
              PositionedDirectional(
                bottom: 14, start: 16, end: 16,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black54, blurRadius: 6)])),
                  const SizedBox(height: 2),
                  Text(c.tag, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                ]),
              ),
            ]),
          ),
        ),
      ),
      Reveal(i: 1, child: explain(c)),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(children: [
          Container(width: 5, height: 22, decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 8),
          const Text('العروض المتاحة', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: navy)),
          const Spacer(),
          Text('${list.length}', style: const TextStyle(color: Color(0xFF8A6A22), fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
      ),
      if (list.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('مفيش عروض دلوقتي، تابعنا قريب'))),
      for (var k = 0; k < list.length; k++) Reveal(i: k + 2, child: OfferCard(o: list[k] as Map)),
    ]);
  }

  Widget explain(_Cat c) {
    switch (c.key) {
      case 'tayseer':
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [navy, Color(0xFF0A4468)]), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              logoChip(h: 62),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('يعني إيه عمرة التيسير؟', style: TextStyle(color: gold, fontSize: 19, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('اختار نظام السداد اللي يناسبك، وخطّط لرحلتك براحة', style: TextStyle(color: Colors.white, height: 1.6)),
              ])),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final p in ['من غير مقدم', 'من غير فوايد', 'من غير مصاريف إدارية']) _goldPill(p)]),
            const SizedBox(height: 14),
            _step(1, 'تختار الوقت اللي يناسبك'),
            _step(2, 'تختار البرنامج'),
            _step(3, 'تدفع الفرق بين أقساطك وسعر البرنامج'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.1), borderRadius: BorderRadius.circular(14)),
              child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('🎁', style: TextStyle(fontSize: 24)),
                SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('قرعة كل 3 شهور', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
                  SizedBox(height: 2),
                  Text('8 قرعات خلال 24 شهر، و4 قرعات خلال 12 شهر', style: TextStyle(color: Colors.white70, height: 1.6)),
                ])),
              ]),
            ),
            const SizedBox(height: 14),
            const Text('خطط الأقساط', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            _plan('خطة مريحة · 24 شهر', '1,000 · 1,250 · 1,500 جنيه شهريًا'),
            _plan('خطة سنوية · 12 شهر', '2,000 · 2,500 · 3,000 جنيه شهريًا'),
            _plan('GOLD · 12 شهر', '4,000 ج.م / شهر (إجمالي 48,000 جنيه)'),
            _plan('PLATINUM · 12 شهر', '5,000 ج.م / شهر (إجمالي 60,000 جنيه)'),
            const SizedBox(height: 10),
            const Text('مثال: قسط 1500 × 24 شهر = 36,000 جنيه. لو البرنامج 40,000 تدفع الفرق 4,000 جنيه كاش وتسافر.', style: TextStyle(color: Colors.white, height: 1.7)),
          ]),
        );
      case 'hajj':
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFCDDBE6))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('برامج الحج · موسم 1448 هـ', style: TextStyle(color: navy, fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('تسعة برامج لموسم 1448 هجريًا: حج بري واقتصادي وسياحي بمستويات تناسب كل ميزانية. كل الأسعار للفرد في الغرفة الرباعية أو الخماسية.', style: TextStyle(height: 1.7)),
            const SizedBox(height: 12),
            const Text('كل البرامج تشمل', style: TextStyle(color: Color(0xFF8A6A22), fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            _check('ندوات دينية بالشرح التفصيلي للمناسك طوال فترة البرنامج'),
            _check('المزارات الدينية وجميع المناسك بصحبة مشرفين دينيين'),
            _check('إشراف إداري من الشركة في جميع مراحل الرحلة'),
            _check('هدايا لكل حاج: كتيب مناسك، كيس حذاء، كيس جمرات، حقيبة سفر ترولي، حقيبة ظهر'),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: const ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.only(bottom: 4),
                title: Text('شروط الحجز والشروط العامة', style: TextStyle(color: navy, fontWeight: FontWeight.bold)),
                children: [
                  _Dot('ألا يقل عمر المتقدم عن 25 عامًا ميلاديًا (سيدات – رجال) بالنسبة لمقدم الطلب بنفسه.'),
                  _Dot('عمر المرافق لمقدم الطلب يبدأ من 12 عامًا فأكثر، ومن الأقارب حتى الدرجة الرابعة.'),
                  _Dot('ألا تقل صلاحية جواز السفر عن عام من تاريخ الرحلة (للحجاج الفائزين).'),
                  _Dot('ألا تقل صلاحية بطاقة الرقم القومي عن عام.'),
                  _Dot('يُستثنى من التقدم لقرعة حج السياحة من له سابقة حج، أو تقدم بقرعة حج التضامن أو الداخلية.'),
                  _Dot('في حالة عدم التوفيق في القرعة يتم استرداد مبلغ جدية الحجز في مدة لا تقل عن شهر، بحوالة بالرقم القومي للمتقدم ببنك مصر أو ما تقرره وزارة السياحة.'),
                  _Dot('يُسمح بتسجيل الارتباط العائلي بحد أقصى 5 أفراد لكل ارتباط.'),
                  _Dot('متاح برنامج حج مباشر (باقات وزارة السياحة) بدون قرعة ولمن سبق له الحج من قبل.'),
                ],
              ),
            ),
          ]),
        );
      default:
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFCDDBE6))),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('يعني إيه عمرة الكاش؟', style: TextStyle(color: navy, fontSize: 19, fontWeight: FontWeight.w800)),
            SizedBox(height: 6),
            Text('رحلات عمرة بمواعيد محددة وأسعار واضحة للفرد حسب نوع الغرفة (رباعي، ثلاثي، ثنائي، سينجل) مع أسعار للأطفال والرضع. تختار الرحلة المناسبة وتدفع كاش وتحجز مكانك.', style: TextStyle(height: 1.7)),
          ]),
        );
    }
  }

  Widget _goldPill(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 13)),
      );

  Widget _step(int n, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          CircleAvatar(radius: 13, backgroundColor: gold, child: Text('$n', style: const TextStyle(color: navy, fontWeight: FontWeight.bold))),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 15))),
        ]),
      );

  Widget _plan(String a, String b) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 13.5))),
          Expanded(flex: 2, child: Text(b, style: const TextStyle(color: Colors.white, fontSize: 13.5), textAlign: TextAlign.end)),
        ]),
      );

  Widget _check(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.check_circle, color: Color(0xFF1F9D55), size: 19),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(height: 1.6))),
        ]),
      );
}

class _Dot extends StatelessWidget {
  final String t;
  const _Dot(this.t);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 8), child: Icon(Icons.circle, size: 6, color: gold)),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(height: 1.6))),
        ]),
      );
}

class OfferCard extends StatelessWidget {
  final Map o;
  const OfferCard({super.key, required this.o});

  Widget _mini(IconData i, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 15, color: navy), const SizedBox(width: 5), Text(t, style: const TextStyle(fontSize: 12.5, color: navy))]),
      );

  @override
  Widget build(BuildContext context) {
    final img = offerImg(o);
    final price = '${o['price'] ?? ''}', hotel = '${o['hotel'] ?? ''}', stars = '${o['stars'] ?? ''}', dur = '${o['duration'] ?? ''}', air = '${o['airline'] ?? ''}';
    void details() => showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => OfferSheet(o: o));
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: navy.withOpacity(.22), blurRadius: 18, offset: const Offset(0, 8))]),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: details,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 200,
            child: Stack(fit: StackFit.expand, children: [
              if (img.isNotEmpty) NetImg(img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: navy)) else Container(color: navy),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xE604304F)], stops: [.35, 1]))),
              if (price.isNotEmpty)
                PositionedDirectional(
                  top: 12, end: 12,
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)]), child: Text(price, style: const TextStyle(color: navy, fontWeight: FontWeight.w800, fontSize: 14))),
                ),
              PositionedDirectional(
                bottom: 12, start: 14, end: 14,
                child: Text('${o['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.4, shadows: [Shadow(color: Colors.black54, blurRadius: 6)])),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 6, children: [
                if (hotel.isNotEmpty) _mini(Icons.hotel, stars.isNotEmpty ? '$hotel · $stars نجوم' : hotel),
                if (dur.isNotEmpty) _mini(Icons.schedule, dur),
                if (air.isNotEmpty) _mini(Icons.flight, air),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: details, child: const Text('التفاصيل'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: navy), onPressed: () => showDialog(context: context, builder: (_) => LeadDialog(service: '${o['title']}')), child: const Text('اطلب الحجز', style: TextStyle(fontWeight: FontWeight.bold)))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class OfferSheet extends StatelessWidget {
  final Map o;
  const OfferSheet({super.key, required this.o});
  @override
  Widget build(BuildContext context) {
    final rows = {'المدينة': o['city'], 'شركة الطيران': o['airline'], 'المدة': o['duration'], 'الفندق': o['hotel']};
    return DraggableScrollableSheet(expand: false, initialChildSize: .75, maxChildSize: .95, builder: (_, sc) => ListView(controller: sc, padding: const EdgeInsets.all(16), children: [
      ClipRRect(borderRadius: BorderRadius.circular(12), child: NetImg(offerImg(o), height: 190, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
      const SizedBox(height: 10),
      Text('${o['title']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
      if ('${o['price'] ?? ''}'.isNotEmpty) Text('${o['price']}', style: const TextStyle(fontSize: 20, color: Color(0xFF8A6A22), fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      for (final e in rows.entries) if ('${e.value ?? ''}'.isNotEmpty) ListTile(dense: true, title: Text(e.key), trailing: Text('${e.value}')),
      if ('${o['details'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('${o['details']}', style: const TextStyle(height: 1.8))),
      const SizedBox(height: 8),
      FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: navy), onPressed: () => showDialog(context: context, builder: (_) => LeadDialog(service: '${o['title']}')), child: const Text('اطلب الحجز')),
      OutlinedButton(onPressed: () => whatsapp('استفسار عن: ${o['title']}'), child: const Text('اسأل على واتساب')),
    ]));
  }
}

class LeadDialog extends StatefulWidget {
  final String service;
  const LeadDialog({super.key, required this.service});
  @override
  State<LeadDialog> createState() => _LeadS();
}

class _LeadS extends State<LeadDialog> {
  final n = TextEditingController(), p = TextEditingController(), note = TextEditingController();
  bool busy = false;
  @override
  void initState() { super.initState(); if (Api.me != null) n.text = '${Api.me!['name']}'; }
  Future<void> send() async {
    if (n.text.trim().length < 2 || p.text.trim().length < 8) return snack(context, 'اكتب الاسم ورقم الموبايل صح');
    setState(() => busy = true);
    try {
      await Api.post('lead', {'name': n.text, 'phone': p.text, 'service': widget.service, 'notes': note.text});
      if (!mounted) return;
      Navigator.pop(context); snack(context, 'تم إرسال طلبك، هنتواصل معاك قريب');
    } catch (e) { if (mounted) { setState(() => busy = false); snack(context, msg(e)); } }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.service, style: const TextStyle(fontSize: 16)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'الاسم')),
          TextField(controller: p, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'رقم الموبايل')),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: busy ? null : send, child: Text(busy ? '...' : 'إرسال'))],
      );
}

// ---------------- الفنادق (نفس بيانات وصور الموقع) ----------------
const hotelGroups = [
  {'s': 5, 'd': 'في برج الساعة', 'walk': 'من 3 لـ 5 دقايق', 'h': [['الشهداء', 'shohada'], ['الصفوة', 'safwa'], ['موفنبيك', 'movenpick']]},
  {'s': 4, 'd': 'ضهر برج الساعة', 'walk': 'من 5 لـ 10 دقايق', 'h': [['الماسة جراند', 'masa-grand'], ['رمادا دار الفايزين', 'dar-alfaezeen'], ['العليان أجياد', 'olayan-ajyad']]},
  {'s': 3, 'd': 'حوالي 600 متر من الحرم', 'walk': 'من 8 لـ 10 دقايق', 'h': [['أعمار آفاق', 'amaar-afaq'], ['واحة الضيافة', 'waha-diyafa']]},
  {'s': 3, 'd': 'حوالي 1 كم من الحرم', 'walk': 'من 12 لـ 15 دقيقة', 'h': [['قصر العليان', 'qasr-olayan'], ['أبراج الكسوة', 'kiswa'], ['أبراج القصواء', 'qaswaa'], ['سرايا الجوار', 'saraya-jiwar']]},
];
String hotelImg(String f) => '${site}images/hotels/$f.webp';
String hotelImgFor(String name) {
  final n = name.replaceAll('فندق', '').trim();
  if (n.length < 3) return '';
  for (final g in hotelGroups) { for (final h in g['h'] as List<List<String>>) { if (n.contains(h[0]) || h[0].contains(n)) return hotelImg(h[1]); } }
  return '';
}

class HotelsPage extends StatelessWidget {
  const HotelsPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(12), children: [
        for (final g in hotelGroups) ...[
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text('${'★' * (g['s'] as int)}  ${g['d']}', style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16))),
          for (final h in g['h'] as List<List<String>>)
            Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => whatsapp('استفسار عن فندق ${h[0]} (${g['s']} نجوم)'),
              child: Row(children: [
                NetImg(hotelImg(h[1]), width: 96, height: 84, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 96, height: 84, child: Icon(Icons.hotel, color: navy))),
                Expanded(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('مشي ${g['walk']} تقريبًا', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                ]))),
                IconButton(icon: const Icon(Icons.map_outlined), tooltip: 'الخريطة', onPressed: () => open('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('فندق ${h[0]} مكة المكرمة')}')),
              ]),
            )),
        ],
        const Padding(padding: EdgeInsets.all(12), child: Text('المسافات ومدة المشي تقريبية.', style: TextStyle(color: Colors.black54))),
      ]);
}

// ---------------- معرض الصور ----------------
const galCats = {'umra': 'في رحاب الحرمين', 'qora': 'مبادرة تيسير العمرة'};
const gal = [
  ['umra', 'umra-1', 'أمام الكعبة المشرفة'], ['umra', 'umra-2', 'رحلة المدينة المنورة'], ['umra', 'umra-3', 'رحلة المدينة المنورة'],
  ['umra', 'umra-4', 'من زيارات المدينة المنورة'], ['umra', 'umra-5', 'داخل المسجد الحرام'], ['umra', 'umra-6', 'لحظة الانطلاق'],
  ['qora', 'qora-1', 'مبروك عمرة التيسير'], ['qora', 'init-1', 'مبادرة تيسير العمرة'], ['qora', 'qora-2', 'حضور سحب قرعة التيسير'],
  ['qora', 'init-2', 'مبادرة تيسير العمرة'], ['qora', 'qora-3', 'فرحة الحضور'], ['qora', 'init-3', 'مبادرة تيسير العمرة'],
  ['qora', 'qora-4', 'لحظات الفرح بعد الإعلان'], ['qora', 'init-4', 'مبادرة تيسير العمرة'], ['qora', 'qora-5', 'دموع الفرح'],
];

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});
  @override
  State<GalleryPage> createState() => _GalS();
}

class _GalS extends State<GalleryPage> {
  String cat = 'umra';
  @override
  Widget build(BuildContext context) {
    final items = gal.where((p) => p[0] == cat).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('الصور')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(8), child: Wrap(spacing: 8, children: [for (final e in galCats.entries) ChoiceChip(label: Text(e.value), selected: cat == e.key, selectedColor: gold, onSelected: (_) => setState(() => cat = e.key))])),
        Expanded(child: GridView.builder(
          padding: const EdgeInsets.all(8), itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemBuilder: (_, i) => InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PhotoViewer(items: items, start: i))),
            child: ClipRRect(borderRadius: BorderRadius.circular(12), child: NetImg('${site}images/gallery/${items[i][1]}-t.webp', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: tint, child: const Icon(Icons.image_not_supported)))),
          ),
        )),
      ]),
    );
  }
}

class PhotoViewer extends StatelessWidget {
  final List<List<String>> items;
  final int start;
  const PhotoViewer({super.key, required this.items, required this.start});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('')),
        body: PageView.builder(
          controller: PageController(initialPage: start), itemCount: items.length,
          itemBuilder: (_, k) => Column(children: [
            Expanded(child: InteractiveViewer(child: Center(child: Image.network('${site}images/gallery/${items[k][1]}.webp', loadingBuilder: (_, c, p) => p == null ? c : const Center(child: CircularProgressIndicator(color: gold)), errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54, size: 48))))),
            Padding(padding: const EdgeInsets.all(16), child: Text('${items[k][2]}  (${k + 1} من ${items.length})', style: const TextStyle(color: Colors.white))),
          ]),
        ),
      );
}

// ---------------- الفائزون ----------------
class WinnersPage extends StatefulWidget {
  const WinnersPage({super.key});
  @override
  State<WinnersPage> createState() => _WinS();
}

class _Confetti {
  final double x, phase, speed, size, spin;
  final int color;
  const _Confetti(this.x, this.phase, this.speed, this.size, this.spin, this.color);
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Confetti> parts;
  _ConfettiPainter(this.t, this.parts) : super(repaint: t);
  static const cols = [gold, Colors.white, Color(0xFF8FB0D6), Color(0xFFE9A97B), Color(0xFFF5CF8A)];
  @override
  void paint(Canvas c, Size s) {
    for (final p in parts) {
      final y = ((t.value * p.speed + p.phase) % 1.0) * (s.height + 20) - 10;
      final x = p.x * s.width + math.sin((t.value * 6.28 * p.speed) + p.phase * 9) * 10;
      c.save();
      c.translate(x, y);
      c.rotate(t.value * 6.28 * p.spin + p.phase * 6);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55), const Radius.circular(1.5)), Paint()..color = cols[p.color].withOpacity(.9));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => true;
}

class _WinS extends State<WinnersPage> with SingleTickerProviderStateMixin {
  List all = [];
  bool loading = true;
  String q = '', grp = '';
  late final AnimationController fx = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  late final List<_Confetti> parts = () {
    final r = math.Random(11);
    return List.generate(34, (_) => _Confetti(r.nextDouble(), r.nextDouble(), 1 + r.nextInt(3).toDouble(), 6 + r.nextDouble() * 6, 1 + r.nextInt(4).toDouble(), r.nextInt(5)));
  }();

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { fx.dispose(); super.dispose(); }

  Future<void> load() async {
    final saved = await Api.cached('winners');
    if (saved != null && mounted && all.isEmpty) setState(() { all = (saved['winners'] as List?) ?? []; loading = false; });
    List l = [];
    try { l = ((await Api.get('winners'))['winners'] as List?) ?? []; } catch (_) {}
    if (l.isEmpty) { // نفس الموقع: لو ورقة Winners فاضية نقرا winners.json
      try { l = (await Api.getUrl('${site}winners.json')) as List; } catch (_) {}
    }
    if (mounted) setState(() { all = l; loading = false; });
  }

  String _s(dynamic v) => '${v ?? ''}'.trim();

  Widget header() => ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 236,
          child: Stack(fit: StackFit.expand, children: [
            NetImg('${site}images/gallery/qora-1-t.webp', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: navy)),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x9904304F), Color(0xF004304F)]))),
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ConfettiPainter(fx, parts)))),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.96), borderRadius: BorderRadius.circular(14)),
                  child: Image.asset('assets/splash/logo-taiseer.png', height: 48, errorBuilder: (_, __, ___) => const Icon(Icons.emoji_events, color: gold, size: 40)),
                ),
                const SizedBox(height: 10),
                const Text('مبروك لكل من نادته مكة', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black54, blurRadius: 8)])),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
                  child: Text(all.isEmpty ? 'فائزو قرعة مبادرة تيسير العمرة' : '${all.length} فائز في قرعة مبادرة تيسير العمرة', style: const TextStyle(color: navy, fontWeight: FontWeight.w800, fontSize: 13.5)),
                ),
              ]),
            ),
          ]),
        ),
      );

  Widget winnerCard(Map w) {
    final name = _s(w['اسم العميل']), group = _s(w['المجموعه']);
    final prize = _s(w['الجائزة']).isNotEmpty ? _s(w['الجائزة']) : _s(w['المجاني']);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: const Color(0xFFB88A3A).withOpacity(.22), blurRadius: 16, offset: const Offset(0, 6))]),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 7, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [gold, Color(0xFFB88A3A)]))),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              width: 54, height: 54,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFFF5CF8A), gold, Color(0xFFB88A3A)]), boxShadow: [BoxShadow(color: Color(0x55B88A3A), blurRadius: 8)]),
              child: const Icon(Icons.emoji_events, color: navy, size: 28),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 12, top: 12, bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: navy, height: 1.35)),
                if (group.isNotEmpty || prize.isNotEmpty) const SizedBox(height: 7),
                Wrap(spacing: 7, runSpacing: 6, children: [
                  if (group.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(14)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.groups_2_outlined, color: gold, size: 14), const SizedBox(width: 5), Text(group, style: const TextStyle(color: Colors.white, fontSize: 12))]),
                    ),
                  if (prize.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFCDDBE6))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [const Text('🎁', style: TextStyle(fontSize: 12)), const SizedBox(width: 5), Flexible(child: Text(prize, style: const TextStyle(color: Color(0xFF5A4513), fontSize: 12, fontWeight: FontWeight.w700)))]),
                    ),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final groups = <String>[];
    for (final w in all) {
      final g = _s((w as Map)['المجموعه']);
      if (g.isNotEmpty && !groups.contains(g)) groups.add(g);
    }
    final l = all.where((w) {
      final m = w as Map;
      return (q.isEmpty || _s(m['اسم العميل']).contains(q)) && (grp.isEmpty || _s(m['المجموعه']) == grp);
    }).toList();
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 24), children: [
        Reveal(child: header()),
        const SizedBox(height: 14),
        Reveal(
          i: 1,
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, color: navy),
              hintText: 'ابحث باسمك',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0xFFCDDBE6))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0xFFCDDBE6))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: gold, width: 2)),
            ),
            onChanged: (v) => setState(() => q = v.trim()),
          ),
        ),
        if (groups.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SizedBox(
              height: 42,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final g in ['', ...groups])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(label: Text(g.isEmpty ? 'كل المجموعات' : g), selected: grp == g, selectedColor: gold, backgroundColor: Colors.white, onSelected: (_) => setState(() => grp = g)),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 14),
        if (l.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('مفيش نتائج'))),
        for (var k = 0; k < l.length; k++) Reveal(i: k > 5 ? 0 : k + 2, child: winnerCard(l[k] as Map)),
      ]),
    );
  }
}

// ---------------- البث المباشر ----------------
class LivePage extends StatefulWidget {
  final bool active;
  const LivePage({super.key, required this.active});
  @override
  State<LivePage> createState() => _LiveS();
}

class _LiveS extends State<LivePage> with SingleTickerProviderStateMixin {
  Map c = {};
  Timer? t;
  String cur = '';
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  final wc = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) => (r.isMainFrame && !(r.url.startsWith(site) || r.url.startsWith('about:') || r.url.startsWith('data:'))) ? NavigationDecision.prevent : NavigationDecision.navigate));
  @override
  void initState() { super.initState(); load(); schedule(); }
  // كل ~30-45 ثانية (عشوائي عشان الآلاف ما يضربوش السيرفر في نفس اللحظة)، ومن غير ما التطبيق يكون في الخلفية
  void schedule() {
    t = Timer(Duration(seconds: 30 + math.Random().nextInt(15)), () async {
      if (widget.active && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) await load();
      if (mounted) schedule();
    });
  }
  @override
  void dispose() { t?.cancel(); pulse.dispose(); super.dispose(); }
  Future<void> load() async {
    try {
      final j = await Api.get('live');
      if (!mounted) return;
      setState(() => c = (j['live'] ?? {}) as Map);
      final s = liveSrc('${c['url'] ?? ''}');
      if (c['status'] == 'live' && s != null) {
        if (s != cur) {
          cur = s;
          wc.loadHtmlString(liveHtml(s), baseUrl: site);
        }
      } else if (cur.isNotEmpty) { cur = ''; wc.loadHtmlString('<html></html>'); }
    } catch (_) {}
  }

  // شارة "مباشر" بنقطة بتنبض
  Widget liveBadge() => AnimatedBuilder(
        animation: pulse,
        builder: (_, __) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: const Color(0xFFD93025), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: const Color(0xFFD93025).withOpacity(.55 * (1 - pulse.value)), blurRadius: 4 + 14 * pulse.value, spreadRadius: 2 * pulse.value)]),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.white.withOpacity(.8 * (1 - pulse.value)), blurRadius: 6)])),
            const SizedBox(width: 7),
            const Text('مباشر الآن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
        ),
      );

  // كارت الحالة لما مفيش بث شغال (قريبًا / انتهى / مفيش بث)
  Widget stateCard(String st) {
    final soon = st == 'soon', ended = st == 'ended';
    final icon = soon ? Icons.schedule : (ended ? Icons.check_circle_outline : Icons.live_tv_outlined);
    final title = soon ? 'البث هيبدأ قريبًا' : (ended ? 'انتهى البث' : 'مفيش بث دلوقتي');
    final sub = soon ? '' : (ended ? 'شكرًا لمتابعتكم' : 'ارجع هنا وقت البث وهتلاقيه شغال');
    final when = '${c['when'] ?? ''}'.trim();
    return Stack(fit: StackFit.expand, children: [
      NetImg('${site}images/kaaba-day.webp', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: navy)),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xCC04304F), Color(0xF004304F)]))),
      Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (_, __) => SizedBox(
              width: 82, height: 82,
              child: Stack(alignment: Alignment.center, children: [
                Container(width: 56 + 26 * pulse.value, height: 56 + 26 * pulse.value, decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withOpacity(.30 * (1 - pulse.value)))),
                Container(width: 56, height: 56, decoration: const BoxDecoration(shape: BoxShape.circle, color: gold), child: Icon(icon, color: navy, size: 30)),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
          if (soon && when.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.event, color: navy, size: 16), const SizedBox(width: 6), Text(when, style: const TextStyle(color: navy, fontWeight: FontWeight.w800))]),
            ),
          if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final st = '${c['status'] ?? 'off'}', live = st == 'live' && cur.isNotEmpty;
    final title = '${c['title'] ?? ''}'.trim().isEmpty ? 'البث المباشر' : '${c['title']}';
    final desc = '${c['desc'] ?? ''}'.trim(), note = '${c['note'] ?? ''}'.trim();
    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 24), children: [
      Reveal(
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.live_tv, color: gold, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: navy, height: 1.3)),
            if (desc.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(desc, style: TextStyle(color: Colors.grey.shade700, height: 1.5))),
          ])),
          if (live) liveBadge(),
        ]),
      ),
      const SizedBox(height: 14),
      Reveal(
        i: 1,
        child: Container(
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: live ? const [Color(0xFFD93025), gold, Color(0xFFD93025)] : const [gold, Color(0xFFB88A3A)]),
            boxShadow: [BoxShadow(color: (live ? const Color(0xFFD93025) : navy).withOpacity(.35), blurRadius: 22, offset: const Offset(0, 10))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22.5),
            child: AspectRatio(aspectRatio: 16 / 9, child: live ? WebViewWidget(controller: wc) : stateCard(st)),
          ),
        ),
      ),
      if (note.isNotEmpty)
        Reveal(
          i: 2,
          child: Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFCDDBE6))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.campaign_outlined, color: Color(0xFF8A6A22), size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text(note, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.7, color: Color(0xFF4A3A10)))),
            ]),
          ),
        ),
    ]);
  }
}

// ---------------- حسابي ----------------
// يحوّل الأرقام العربية للإنجليزي
String _latin(String s) => s.replaceAllMapped(RegExp(r'[٠-٩۰-۹]'), (m) { final c = m[0]!.codeUnitAt(0); return (c >= 0x06F0 ? c - 0x06F0 : c - 0x0660).toString(); });

class AccountPage extends StatefulWidget {
  final VoidCallback onChanged;
  const AccountPage({super.key, required this.onChanged});
  @override
  State<AccountPage> createState() => _AccS();
}

class _AccS extends State<AccountPage> {
  bool reg = false, busy = false, hide = true;
  final name = TextEditingController(), u = TextEditingController(), p = TextEditingController(), user = TextEditingController(), phone = TextEditingController(), mail = TextEditingController();
  List leads = [];
  @override
  void initState() { super.initState(); if (Api.token != null) loadLeads(); }
  Future<void> loadLeads() async {
    try { final j = await Api.post('myLeads'); if (mounted) setState(() => leads = (j['leads'] as List?) ?? []); } catch (_) { if (mounted) setState(() {}); }
  }
  Future<void> submit() async {
    var id = u.text.trim();
    final ph = _latin(phone.text).replaceAll(RegExp(r'\D'), '');
    if (reg) {
      id = user.text.trim().toLowerCase();
      if (name.text.trim().length < 2) return snack(context, 'اكتب اسمك');
      if (!RegExp(r'^(?=.*[A-Za-z])[A-Za-z0-9_.]{3,20}$').hasMatch(id)) return snack(context, 'اليوزر نيم: من 3 لـ 20 حرف إنجليزي أو أرقام أو _ أو .');
      if (!RegExp(r'^01[0125]\d{8}$').hasMatch(ph)) return snack(context, 'رقم الموبايل لازم يكون 11 رقم (01xxxxxxxxx)');
      final em = mail.text.trim();
      if (em.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(em)) return snack(context, 'الإيميل مش بصيغة صحيحة');
      if (p.text.length < 8) return snack(context, 'كلمة السر 8 حروف أو أكتر');
    }
    setState(() => busy = true);
    try {
      if (reg) await Api.post('register', {'name': name.text.trim(), 'username': id, 'phone': ph, 'email': mail.text.trim(), 'password': p.text});
      await Api.login(id, p.text);
      p.clear(); widget.onChanged(); loadLeads();
    } catch (e) { if (mounted) snack(context, msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) {
    if (Api.token != null) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text('${Api.me?['name'] ?? ''}'), subtitle: Text(Api.me?['role'] == 'visitor' ? 'زائر' : 'إدارة')),
        if (Api.me?['role'] != 'visitor') Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: navy), icon: const Icon(Icons.admin_panel_settings), label: const Text('لوحة الإدارة'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPage())))),
        if (Api.me?['role'] != 'visitor') Padding(padding: const EdgeInsets.only(bottom: 8), child: OutlinedButton.icon(icon: const Icon(Icons.videocam), label: const Text('ابدأ بث مباشر من الموبايل'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BroadcastPage())))),
        const Divider(),
        const Text('طلباتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        if (leads.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('مفيش طلبات لسه')),
        for (final l in leads) Card(child: ListTile(title: Text('${(l as Map)['service']}'), subtitle: Text('${l['time']}'.split('T').first), trailing: Text('${l['status']}'))),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () async { await Api.logout(); setState(() => leads = []); widget.onChanged(); }, child: const Text('تسجيل الخروج')),
      ]);
    }
    return ListView(padding: const EdgeInsets.all(20), children: [
      SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('دخول')), ButtonSegment(value: true, label: Text('حساب جديد'))], selected: {reg}, onSelectionChanged: (s) => setState(() => reg = s.first)),
      const SizedBox(height: 16),
      if (reg) ...[
        TextField(controller: name, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'الاسم', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: user, textDirection: TextDirection.ltr, autocorrect: false, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'اليوزر نيم', helperText: 'حروف إنجليزي وأرقام، مثال: ahmed_25', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'رقم الموبايل (الأساسي)', hintText: '01xxxxxxxxx', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: mail, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr, autocorrect: false, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'الإيميل (اختياري)', border: OutlineInputBorder())),
      ] else
        TextField(controller: u, textDirection: TextDirection.ltr, autocorrect: false, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'اليوزر نيم أو الموبايل أو الإيميل', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: p, obscureText: hide, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: 'كلمة السر', border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(hide ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => hide = !hide)))),
      const SizedBox(height: 16),
      FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: navy, minimumSize: const Size.fromHeight(48)), onPressed: busy ? null : submit, child: Text(busy ? '...' : (reg ? 'إنشاء الحساب' : 'دخول'))),
    ]);
  }
}

// ---------------- لوحة الإدارة (للمدير والموظفين بس) ----------------
String phoneLocal(Object? p) {
  final d = '$p'.replaceAll(RegExp(r'[^\d]'), '');
  return d.length == 10 && d.startsWith('1') ? '0$d' : d; // الشيت ساعات بيشيل الصفر
}
String phoneIntl(Object? p) { final d = phoneLocal(p); return d.length == 11 && d.startsWith('0') ? '20${d.substring(1)}' : d; }

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(title: const Text('لوحة الإدارة'), bottom: const TabBar(labelColor: navy, unselectedLabelColor: Colors.black54, indicatorColor: gold, tabs: [Tab(text: 'الطلبات'), Tab(text: 'العروض'), Tab(text: 'البث')])),
          body: const TabBarView(children: [AdminLeads(), AdminOffers(), AdminLive()]),
        ),
      );
}

class AdminLeads extends StatefulWidget {
  const AdminLeads({super.key});
  @override
  State<AdminLeads> createState() => _ALS();
}

class _ALS extends State<AdminLeads> {
  List leads = [];
  bool loading = true;
  String? err;
  String f = '';
  static const sts = ['جديد', 'تم التواصل', 'تم الحجز', 'ملغي'];
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try { final j = await Api.post('leads'); if (mounted) setState(() { leads = (j['leads'] as List?) ?? []; loading = false; err = null; }); }
    catch (e) { if (mounted) setState(() { loading = false; err = msg(e); }); }
  }
  Future<void> setStatus(Map l, String v) async {
    final old = l['status'];
    setState(() => l['status'] = v);
    try { await Api.post('leadStatus', {'id': l['id'], 'status': v}); }
    catch (e) { if (mounted) { setState(() => l['status'] = old); snack(context, msg(e)); } }
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(err!), TextButton(onPressed: () { setState(() => loading = true); load(); }, child: const Text('جرّب تاني'))]));
    final list = leads.where((l) => f.isEmpty || '${(l as Map)['status']}' == f).toList();
    return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(12), children: [
      SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final s in ['', ...sts]) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(label: Text(s.isEmpty ? 'الكل (${leads.length})' : s), selected: f == s, selectedColor: gold, onSelected: (_) => setState(() => f = s))),
      ])),
      if (list.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('مفيش طلبات'))),
      for (final l in list) Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${(l as Map)['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: navy))),
          DropdownButton<String>(value: sts.contains('${l['status']}') ? '${l['status']}' : 'جديد', items: [for (final s in sts) DropdownMenuItem(value: s, child: Text(s))], onChanged: (v) { if (v != null) setStatus(l, v); }),
        ]),
        Text(phoneLocal(l['phone']), textDirection: TextDirection.ltr),
        if ('${l['service'] ?? ''}'.isNotEmpty) Text('${l['service']}'),
        Text([l['governorate'], if ('${l['people'] ?? ''}'.isNotEmpty) '${l['people']} أفراد', l['travelDate'], l['payment']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · '), style: const TextStyle(color: Colors.black54)),
        if ('${l['notes'] ?? ''}'.isNotEmpty) Text('ملاحظات: ${l['notes']}'),
        Text('${l['time']}'.split('T').first, style: const TextStyle(color: Colors.black45, fontSize: 12)),
        Row(children: [
          TextButton.icon(onPressed: () => open('tel:${phoneLocal(l['phone'])}'), icon: const Icon(Icons.call), label: const Text('اتصال')),
          TextButton.icon(onPressed: () => open('https://wa.me/${phoneIntl(l['phone'])}'), icon: const Icon(Icons.chat), label: const Text('واتساب')),
        ]),
      ]))),
    ]));
  }
}

class AdminLive extends StatefulWidget {
  const AdminLive({super.key});
  @override
  State<AdminLive> createState() => _ALvS();
}

class _ALvS extends State<AdminLive> {
  String st = 'off';
  final url = TextEditingController(), title = TextEditingController(), desc = TextEditingController(), when = TextEditingController(), note = TextEditingController();
  bool loading = true, busy = false;
  String? err;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final c = ((await Api.post('liveGet'))['live'] ?? {}) as Map;
      if (!mounted) return;
      setState(() {
        st = ['off', 'soon', 'live', 'ended'].contains(c['status']) ? '${c['status']}' : 'off';
        url.text = '${c['url'] ?? ''}'; title.text = '${c['title'] ?? ''}'; desc.text = '${c['desc'] ?? ''}'; when.text = '${c['when'] ?? ''}'; note.text = '${c['note'] ?? ''}';
        loading = false; err = null;
      });
    } catch (e) { if (mounted) setState(() { loading = false; err = msg(e); }); }
  }
  Future<void> save() async {
    final has = url.text.trim().isNotEmpty;
    if (has && liveSrc(url.text) == null) return snack(context, 'لينك البث مش مدعوم (YouTube أو Facebook أو Cloudflare، https)');
    if (st == 'live' && !has) return snack(context, 'حط لينك البث الأول');
    setState(() => busy = true);
    try {
      await Api.post('liveSave', {'live': {'status': st, 'url': url.text.trim(), 'title': title.text, 'desc': desc.text, 'when': when.text, 'note': note.text}});
      if (mounted) snack(context, 'اتحفظ واتنشر ✓');
    } catch (e) { if (mounted) snack(context, msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  Widget field(String l, TextEditingController c, {int lines = 1, bool ltr = false}) => Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: c, maxLines: lines, textDirection: ltr ? TextDirection.ltr : null, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder())));
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(err!), TextButton(onPressed: () { setState(() => loading = true); load(); }, child: const Text('جرّب تاني'))]));
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('حالة البث', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'off', label: Text('إيقاف')), ButtonSegment(value: 'soon', label: Text('قريبًا')), ButtonSegment(value: 'live', label: Text('مباشر')), ButtonSegment(value: 'ended', label: Text('انتهى'))],
        selected: {st}, showSelectedIcon: false, onSelectionChanged: (s) => setState(() => st = s.first)),
      const SizedBox(height: 16),
      field('لينك البث (YouTube / Facebook / Cloudflare)', url, ltr: true),
      field('عنوان البث', title),
      field('وصف قصير', desc),
      field('موعد البث (يظهر في حالة قريبًا)', when),
      field('شريط الإعلان تحت الفيديو', note, lines: 2),
      FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: navy, minimumSize: const Size.fromHeight(48)), onPressed: busy ? null : save, child: Text(busy ? '...' : 'حفظ ونشر')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => open('${site}liveadmin.html'), child: const Text('الإرسال من الكاميرا (صفحة التحكم الكاملة)')),
    ]);
  }
}

// صورة من النت بتتحفظ على الموبايل (مش بتتحمل كل مرة) وبتتفك بحجم أصغر عشان السرعة
class NetImg extends StatelessWidget {
  final String url;
  final BoxFit? fit;
  final double? width, height;
  final Alignment alignment;
  final ImageErrorWidgetBuilder? errorBuilder;
  const NetImg(this.url, {super.key, this.fit, this.width, this.height, this.alignment = Alignment.center, this.errorBuilder});
  @override
  Widget build(BuildContext context) => CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        memCacheWidth: 900,
        fadeInDuration: const Duration(milliseconds: 180),
        placeholder: (_, __) => const SizedBox.shrink(),
        errorWidget: (c, u, e) => errorBuilder != null ? errorBuilder!(c, e, null) : const SizedBox.shrink(),
      );
}
