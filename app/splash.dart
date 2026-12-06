import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'api.dart';
import 'main.dart';

const _navy = Color(0xFF0B2F3A), _gold = Color(0xFFE7A131), _tint = Color(0xFFFFF4DE), _green = Color(0xFF1F7A4D);

// ---------------- شاشة "تواصل معنا" (واتساب / تليفون / لوكيشن) ----------------
void showContact(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('تواصل مع خُطى للحج والعمرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _navy))),
        ListTile(
          leading: const Icon(Icons.chat, color: Color(0xFF1F9D55)),
          title: const Text('واتساب'),
          subtitle: const Text('01026666454', textDirection: TextDirection.ltr, textAlign: TextAlign.start),
          onTap: () => whatsapp('السلام عليكم، أرغب في الاستفسار عن برامج خُطى للحج والعمرة'),
        ),
        ListTile(
          leading: const Icon(Icons.call, color: _navy),
          title: const Text('تليفون أرضي'),
          subtitle: const Text('034214929', textDirection: TextDirection.ltr, textAlign: TextAlign.start),
          onTap: () => open('tel:$landline'),
        ),
        ListTile(
          leading: const Icon(Icons.location_on, color: Color(0xFFB3261E)),
          title: const Text('لوكيشن الشركة'),
          subtitle: const Text('37 ش بهاء الدين الغتوري، سيدي جابر، الإسكندرية'),
          onTap: () => open(mapsUrl),
        ),
      ]),
    ),
  );
}

// ---------------- شاشة البداية ----------------
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashS();
}

class _SplashS extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  late final AnimationController scene = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  late final AnimationController bg = AnimationController(vsync: this, duration: Duration(seconds: 9 * bgs.length))..repeat();
  bool leaving = false;

  static const bgs = [
    'assets/splash/bg1_arch.jpg',
    'assets/splash/bg2_madinah.jpg',
    'assets/splash/bg3_makkah.jpg',
    'assets/splash/bg4_minarets.jpg',
    'assets/splash/bg5_kaaba_day.jpg',
    'assets/splash/bg6_dome.jpg',
    'assets/splash/bg7_kaaba_corner.jpg',
    'assets/splash/bg8_arafah.jpg',
    'assets/splash/bg9_madinah.jpg',
  ];
  static const bgAlign = [Alignment.center, Alignment.centerRight, Alignment.centerRight, Alignment.center, Alignment.center, Alignment.center, Alignment.center, Alignment.center, Alignment.center];
  static const tabs = [
    ['العروض', Icons.local_offer_outlined],
    ['الفنادق', Icons.hotel_outlined],
    ['الفائزون', Icons.emoji_events_outlined],
    ['البث', Icons.live_tv_outlined],
    ['حسابي', Icons.person_outline],
  ];

  @override
  void initState() {
    super.initState();
    Api.prefetch(); // يجيب العروض والفائزين في الخلفية من أول ما التطبيق يفتح
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final b in bgs.take(2)) {
      precacheImage(ResizeImage(AssetImage(b), width: 1080), context);
    }
  }

  Future<void> go(int tab) async {
    if (leaving) return;
    leaving = true;
    await Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, __, ___) => Home(initial: tab),
      transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      transitionDuration: const Duration(milliseconds: 500),
    ));
    leaving = false;
  }

  @override
  void dispose() {
    intro.dispose();
    scene.dispose();
    bg.dispose();
    super.dispose();
  }

  double _seg(double a, double b, Curve c) => c.transform(((intro.value - a) / (b - a)).clamp(0.0, 1.0));

  // خلفية الصور: زوم إن / زوم أوت بالتبادل مع انتقال ناعم بين الصور
  Widget _background() {
    return AnimatedBuilder(
      animation: bg,
      builder: (context, _) {
        final n = bgs.length;
        final kids = <Widget>[];
        for (var k = 0; k < n; k++) {
          var p = (bg.value * n - k) % n; // 0..n
          if (p < 0) p += n;
          final q = p > n - 0.15 ? p - n : p; // من -0.15 لـ n-0.15
          if (q < -0.15 || q > 1.15) continue;
          final o = q < 0 ? (q + 0.15) / 0.15 : (q > 1 ? 1 - (q - 1) / 0.15 : 1.0);
          final u = q.clamp(0.0, 1.0);
          final zoomIn = k.isEven;
          final scale = zoomIn ? 1.0 + 0.16 * u : 1.16 - 0.16 * u;
          kids.add(Positioned.fill(
            child: Opacity(
              opacity: o.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: scale,
                child: Image.asset(bgs[k], cacheWidth: 1080, fit: BoxFit.cover, alignment: bgAlign[k], errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
          ));
        }
        return Stack(fit: StackFit.expand, children: kids);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: _background()),
        // طبقة تغميق خفيفة عشان الكلام يتقري
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x22000000), Color(0x99000000)], stops: [0, .45, 1]),
          ),
        ),
        SafeArea(
          child: Column(children: [
            Expanded(
              child: AnimatedBuilder(
                animation: intro,
                builder: (context, _) {
                  final grow = _seg(0.0, 0.42, Curves.elasticOut);
                  final rise = _seg(0.42, 0.62, Curves.easeInOut);
                  return Stack(children: [
                    Align(
                      alignment: const Alignment(0, 0.42),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var k = 0; k < tabs.length; k++) _chip(k, _seg(0.62 + k * 0.07, 0.82 + k * 0.045, Curves.easeOutBack)),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment(0, -0.1 - 0.52 * rise),
                      child: AnimatedBuilder(
                        animation: scene,
                        builder: (context, child) => Transform.translate(offset: Offset(0, math.sin(scene.value * 2 * math.pi * 9) * 3 * rise), child: child), // طفو خفيف بعد ما يستقر
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            // توهج ذهبي + موجات + شرارات حوالين اللوجو
                            Positioned(left: -90, right: -90, top: -90, bottom: -90, child: IgnorePointer(child: CustomPaint(painter: _BurstPainter(_seg(0.08, 0.62, Curves.easeOutCubic))))),
                            Transform.rotate(
                              angle: (1 - _seg(0.0, 0.38, Curves.easeOutCubic)) * -0.5,
                              child: Transform.scale(
                                scale: grow.clamp(0.0, 1.15),
                                child: Opacity(
                                  opacity: (grow * 2).clamp(0.0, 1.0),
                                  child: ShaderMask(
                                    blendMode: BlendMode.srcATop,
                                    shaderCallback: (r) {
                                      final sp = _seg(0.40, 0.68, Curves.easeInOut); // لمعة بتعدي على اللوجو
                                      final x = -0.8 + 2.6 * sp;
                                      return LinearGradient(begin: Alignment(x - 0.5, -0.4), end: Alignment(x + 0.5, 0.4), colors: const [Color(0x00FFFFFF), Color(0xCCFFFFFF), Color(0x00FFFFFF)], stops: const [0, .5, 1]).createShader(r);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(color: Colors.white.withOpacity(.92), borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 8))]),
                                      child: Image.asset('assets/splash/logo.webp', width: 210, errorBuilder: (_, __, ___) => NetImg('${site}images/logo-header.webp', width: 180, errorBuilder: (_, __, ___) => const Padding(padding: EdgeInsets.all(18), child: Text('خُطى', style: TextStyle(fontSize: 52, fontWeight: FontWeight.bold, color: _navy))))),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, 0.92),
                      child: Opacity(opacity: _seg(0.9, 1.0, Curves.easeIn), child: const Text('اضغط على أي قسم للدخول', style: TextStyle(color: Colors.white70, fontSize: 12))),
                    ),
                  ]);
                },
              ),
            ),
            SizedBox(height: 262, width: double.infinity, child: RepaintBoundary(child: CustomPaint(painter: _ScenePainter(scene)))),
          ]),
        ),
      ]),
    );
  }

  Widget _chip(int k, double v) {
    final t = tabs[k];
    return Opacity(
      opacity: v.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1 - v) * -70),
        child: Transform.scale(
          scale: (0.6 + 0.4 * v).clamp(0.0, 1.1),
          child: Material(
            color: _navy.withOpacity(.92),
            elevation: 4,
            borderRadius: BorderRadius.circular(30),
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () => go(k),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(t[1] as IconData, color: _gold, size: 20),
                  const SizedBox(width: 8),
                  Text(t[0] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- مشهد الرحلة ----------------
class _ScenePainter extends CustomPainter {
  final Animation<double> anim;
  _ScenePainter(this.anim) : super(repaint: anim);

  double _ease(double x) => 0.5 - 0.5 * math.cos(math.pi * x.clamp(0.0, 1.0));
  double _lerp(double a, double b, double t) => a + (b - a) * t;
  Paint _fill(Color c) => Paint()..color = c;
  Paint _vgrad(Rect r, Color a, Color b) => Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b]).createShader(r);

  static final Map<String, TextPainter> _tpc = {}; // بنحسب شكل الكلام مرة واحدة بدل كل إطار
  void _text(Canvas c, String s, Offset center, double size, Color col, {FontWeight w = FontWeight.bold, bool shadow = true}) {
    final key = '$s|$size|$col|${w.value}|$shadow';
    final tp = _tpc[key] ??= TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: 'SFMada', color: col, fontSize: size, fontWeight: w, shadows: shadow ? const [Shadow(color: Color(0xCC000000), blurRadius: 3)] : null)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  Offset _bez(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return Offset(u * u * a.dx + 2 * u * t * b.dx + t * t * c.dx, u * u * a.dy + 2 * u * t * b.dy + t * t * c.dy);
  }

  // ===== طيارة ركاب (منظر جانبي) =====
  void _plane(Canvas c, Offset p, double ang, bool flip, double s, double alpha) {
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(flip ? -s : s, s);
    c.rotate(ang);
    if (alpha < 1) c.saveLayer(const Rect.fromLTWH(-60, -40, 120, 80), Paint()..color = Colors.white.withOpacity(alpha));
    // الذيل والجناح الخلفي
    c.drawPath(Path()..moveTo(-30, -3)..lineTo(-37, -18)..lineTo(-28, -18)..lineTo(-16, -4)..close(), _fill(_navy));
    c.drawPath(Path()..moveTo(-33, -9)..lineTo(-31.5, -9)..lineTo(-35, -14)..lineTo(-36, -13)..close(), _fill(_gold));
    c.drawPath(Path()..moveTo(-28, 1)..lineTo(-38, 6)..lineTo(-33, 6)..lineTo(-20, 2)..close(), _fill(const Color(0xFFB9C0CC)));
    // الجناح (بعيد)
    c.drawPath(Path()..moveTo(0, 0)..lineTo(-12, -7)..lineTo(-8, -7)..lineTo(8, 0)..close(), _fill(const Color(0xFF9AA3B2)));
    // جسم الطيارة
    final fus = Path()
      ..moveTo(-31, -3.5)
      ..cubicTo(-10, -6.5, 18, -6.5, 28, -2.5)
      ..quadraticBezierTo(35, 0.5, 28, 3.2)
      ..cubicTo(18, 5.8, -10, 5.8, -31, 3)
      ..close();
    c.drawPath(fus, _vgrad(const Rect.fromLTRB(-31, -6.5, 35, 6), Colors.white, const Color(0xFFCDD3DD)));
    c.save();
    c.clipPath(fus);
    c.drawRect(const Rect.fromLTRB(-32, 2.3, 36, 7), _fill(_navy));
    c.drawRect(const Rect.fromLTRB(-32, 1.5, 36, 2.3), _fill(_gold));
    c.restore();
    // الشبابيك وكابينة الطيار
    for (var x = -23.0; x <= 17; x += 4.2) {
      c.drawCircle(Offset(x, -1.6), 1.05, _fill(_navy.withOpacity(.75)));
    }
    c.drawPath(Path()..moveTo(22, -3.6)..lineTo(27.5, -2.2)..lineTo(26.5, -0.6)..lineTo(21.5, -0.6)..close(), _fill(const Color(0xFF1E2638)));
    // الجناح (قريب) + المحرك
    c.drawPath(Path()..moveTo(3, 1.5)..lineTo(-15, 11.5)..lineTo(-9.5, 11.5)..lineTo(11, 2)..close(), _vgrad(const Rect.fromLTRB(-15, 1.5, 11, 11.5), const Color(0xFFE3E7EE), const Color(0xFF9AA3B2)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-1, 6.2, 13, 5.2), const Radius.circular(2.6)), _vgrad(const Rect.fromLTWH(-1, 6.2, 13, 5.2), const Color(0xFFF3F5F8), const Color(0xFF8A94A4)));
    c.drawOval(const Rect.fromLTWH(10.2, 6.6, 3.4, 4.4), _fill(const Color(0xFF3A4254)));
    if (alpha < 1) c.restore();
    c.restore();
  }

  // ===== قطار الحرمين السريع (منظر جانبي، y=0 هو مستوى السكة، المقدمة ناحية +x) =====
  void _train(Canvas c) {
    const cw = 34.0, h = 11.0;
    const top = -14.0;
    for (var k = 0; k < 3; k++) {
      final l = -66.0 + k * 35.5;
      final body = RRect.fromRectAndRadius(Rect.fromLTWH(l, top, cw, h), const Radius.circular(2));
      c.drawRRect(body, _vgrad(Rect.fromLTWH(l, top, cw, h), Colors.white, const Color(0xFFD5DAE3)));
      c.drawRect(Rect.fromLTWH(l + 1.5, top + 2, cw - 3, 4.4), _fill(const Color(0xFF232B3F)));
      for (var j = 0; j < 6; j++) {
        c.drawRect(Rect.fromLTWH(l + 3 + j * 5.2, top + 2.6, 3.6, 3.2), _fill(j % 3 == 1 ? const Color(0xFFBBD3EE) : const Color(0xFF8FB0D6)));
      }
      c.drawRect(Rect.fromLTWH(l, top + 7.4, cw, 1.4), _fill(_gold));
      c.drawRect(Rect.fromLTWH(l, top + 8.8, cw, 2.2), _fill(_navy));
      // بوجي وعجلات
      for (final bx in [l + 6, l + cw - 6]) {
        c.drawRect(Rect.fromLTWH(bx - 5, -3.4, 10, 1.6), _fill(const Color(0xFF2B303B)));
        c.drawCircle(Offset(bx - 2.6, -1.6), 1.6, _fill(const Color(0xFF14171D)));
        c.drawCircle(Offset(bx + 2.6, -1.6), 1.6, _fill(const Color(0xFF14171D)));
      }
    }
    // الكابينة (مقدمة انسيابية)
    const nl = 39.0;
    final nose = Path()
      ..moveTo(nl - 1, top)
      ..cubicTo(nl + 11, top, nl + 21, top + 3.5, nl + 26, top + 8.5)
      ..lineTo(nl + 26, top + h)
      ..lineTo(nl - 1, top + h)
      ..close();
    c.drawPath(nose, _vgrad(Rect.fromLTWH(nl, top, 26, h), Colors.white, const Color(0xFFCCD2DC)));
    c.drawPath(Path()..moveTo(nl + 1.5, top + 1.4)..cubicTo(nl + 10, top + 1.4, nl + 17, top + 3.4, nl + 21, top + 6.4)..lineTo(nl + 1.5, top + 6.4)..close(), _fill(const Color(0xFF1B2233)));
    c.save();
    c.clipPath(nose);
    c.drawRect(Rect.fromLTWH(nl - 1, top + 7.4, 28, 1.4), _fill(_gold));
    c.drawRect(Rect.fromLTWH(nl - 1, top + 8.8, 28, 2.4), _fill(_navy));
    c.restore();
    c.drawCircle(const Offset(nl + 24.6, top + 9), 1.1, _fill(const Color(0xFFFFE7A0)));
    c.drawRect(const Rect.fromLTWH(nl + 2, -3.4, 10, 1.6), _fill(const Color(0xFF2B303B)));
    c.drawCircle(const Offset(nl + 4.4, -1.6), 1.6, _fill(const Color(0xFF14171D)));
    c.drawCircle(const Offset(nl + 9.6, -1.6), 1.6, _fill(const Color(0xFF14171D)));
    // بنتوجراف على السقف
    final pan = Paint()..color = const Color(0xFF3A3F4B)..strokeWidth = 0.9..style = PaintingStyle.stroke;
    c.drawPath(Path()..moveTo(-44, top)..lineTo(-39, top - 5)..lineTo(-34, top), pan);
    c.drawLine(const Offset(-42, top - 5), const Offset(-36, top - 5), pan);
  }

  // ===== باص VIP (منظر جانبي، y=0 هو الأرض، المقدمة ناحية +x) =====
  void _bus(Canvas c) {
    c.drawOval(Rect.fromCenter(center: const Offset(0, 0.5), width: 72, height: 3.5), _fill(const Color(0x44000000)));
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -26, 68, 22), const Radius.circular(4.5));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -29.5, 24, 4), const Radius.circular(1.5)), _fill(const Color(0xFFC3C9D3))); // تكييف السقف
    c.drawRRect(body, _vgrad(const Rect.fromLTWH(-34, -26, 68, 22), Colors.white, const Color(0xFFDDE2EA)));
    c.save();
    c.clipRRect(body);
    c.drawRect(const Rect.fromLTWH(-34, -12.5, 68, 9), _fill(_navy));
    c.drawRect(const Rect.fromLTWH(-34, -13.4, 68, 1.2), _fill(_gold));
    c.restore();
    // الشبابيك
    final win = RRect.fromRectAndRadius(const Rect.fromLTWH(-31, -23, 51, 9), const Radius.circular(2));
    c.drawRRect(win, _vgrad(const Rect.fromLTWH(-31, -23, 51, 9), const Color(0xFF55688A), const Color(0xFF1F283B)));
    final sep = Paint()..color = Colors.white.withOpacity(.85)..strokeWidth = 0.9;
    for (var x = -21.0; x < 19; x += 10) {
      c.drawLine(Offset(x, -23), Offset(x, -14), sep);
    }
    c.drawLine(const Offset(-28, -22), const Offset(-24, -15), Paint()..color = Colors.white24..strokeWidth = 1.2); // انعكاس
    // الزجاج الأمامي والباب
    c.drawPath(Path()..moveTo(22.5, -23)..lineTo(31, -23)..quadraticBezierTo(33.6, -22.4, 33.6, -17.5)..lineTo(33.6, -14)..lineTo(22.5, -14)..close(), _fill(const Color(0xFF263148)));
    c.drawRect(const Rect.fromLTWH(22.5, -13, 7.5, 9), Paint()..color = const Color(0xFFEDEFF3));
    c.drawRect(const Rect.fromLTWH(22.5, -13, 7.5, 9), Paint()..color = const Color(0xFF8A94A4)..style = PaintingStyle.stroke..strokeWidth = .6);
    // أبواب الشنط
    final bay = Paint()..color = Colors.white38..style = PaintingStyle.stroke..strokeWidth = .6;
    c.drawRect(const Rect.fromLTWH(-31, -11.2, 9, 6), bay);
    c.drawRect(const Rect.fromLTWH(11, -11.2, 9, 6), bay);
    _text(c, 'VIP', const Offset(-6, -8.2), 7.5, _gold, shadow: false);
    // الأنوار والصدام
    c.drawCircle(const Offset(33.2, -7.5), 1.8, _fill(const Color(0xFFFFE7A0)));
    c.drawRect(const Rect.fromLTWH(31.5, -5, 3.2, 1.8), _fill(const Color(0xFF2B303B)));
    c.drawRect(const Rect.fromLTWH(-34.3, -9, 1.5, 3), _fill(const Color(0xFFD93025)));
    // العجل
    for (final wx in [-20.0, 19.0]) {
      c.drawCircle(Offset(wx, -4.6), 6, _fill(const Color(0x99000000)));
      c.drawCircle(Offset(wx, -4.6), 4.7, _fill(const Color(0xFF15181E)));
      c.drawCircle(Offset(wx, -4.6), 2, _fill(const Color(0xFFB9BFCA)));
    }
  }

  // ===== شخص صغير مع شنطة =====
  void _person(Canvas c, Offset p, Color shirt, double alpha, {bool bag = true}) {
    c.drawCircle(p + const Offset(0, -7), 1.9, _fill(const Color(0xFFE0A87A).withOpacity(alpha)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx - 1.9, p.dy - 5, 3.8, 5.6), const Radius.circular(1)), _fill(shirt.withOpacity(alpha)));
    if (bag) c.drawRect(Rect.fromLTWH(p.dx + 2.2, p.dy - 1.8, 3.4, 2.8), _fill(const Color(0xFF6B4A2B).withOpacity(alpha)));
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, t = anim.value;
    final back = 140.0, trackY = 160.0, hotelBase = 214.0, roadTop = 226.0;
    final xMad = w * 0.46, xMak = w * 0.92, xCo = w * 0.09, xSaudi = w * 0.34, xSea = w * 0.20;

    // أرضية المشهد (شفافة عشان صورة الخلفية تبان)
    c.drawRect(Rect.fromLTWH(0, back - 6, w, s.height - back + 6), _vgrad(Rect.fromLTWH(0, back - 6, w, s.height - back + 6), const Color(0x00000000), const Color(0xB3101522)));
    c.drawRect(Rect.fromLTWH(0, back, xSea, s.height - back), _fill(const Color(0x55E7C98E))); // مصر
    c.drawRect(Rect.fromLTWH(xSea, back, xSaudi - xSea, s.height - back), _fill(const Color(0x773B8FD0))); // البحر الأحمر
    c.drawLine(Offset(0, back), Offset(w, back), Paint()..color = _gold.withOpacity(.55)..strokeWidth = 1.2);
    final wave = Paint()..color = Colors.white60..strokeWidth = 1.1..style = PaintingStyle.stroke;
    final ws = anim.value * 2 * math.pi * 3;
    for (var k = 0; k < 5; k++) {
      final y = back + 20 + k * 20.0;
      final path = Path()..moveTo(xSea + 4, y);
      var i = 0;
      for (var x = xSea + 4; x < xSaudi - 10; x += 12) {
        final a = math.sin(ws + k + i) * 1.6;
        path.relativeQuadraticBezierTo(3, -3 + a, 6, 0);
        path.relativeQuadraticBezierTo(3, 3 - a, 6, 0);
        i++;
      }
      c.drawPath(path, wave);
    }
    _text(c, 'البحر الأحمر', Offset((xSea + xSaudi) / 2, back + 10), 10.5, Colors.white, w: FontWeight.normal);
    c.drawRect(Rect.fromLTWH(xSaudi, roadTop, w - xSaudi, 27), _fill(const Color(0xFF2B303B)));
    c.drawRect(Rect.fromLTWH(xSaudi, roadTop, w - xSaudi, 1.4), _fill(const Color(0xFF8A94A4)));
    final dash = Paint()..color = Colors.white70..strokeWidth = 1.4;
    for (double x = xSaudi; x < w; x += 22) {
      c.drawLine(Offset(x, roadTop + 14), Offset(x + 10, roadTop + 14), dash);
    }

    // مكة: الكعبة
    final kb = Rect.fromCenter(center: Offset(xMak, back - 19), width: 30, height: 36);
    c.drawRect(kb, _vgrad(kb, const Color(0xFF26262B), const Color(0xFF0E0E11)));
    c.drawRect(Rect.fromLTWH(kb.left, kb.top + 9, kb.width, 4.2), _fill(_gold));
    c.drawRect(Rect.fromLTWH(kb.left + 17, kb.top + 14, 7, 18), _fill(_gold.withOpacity(.85)));
    _text(c, 'مكة المكرمة', Offset(xMak, back + 10), 11, Colors.white);

    // المدينة: المسجد النبوي
    final mb = Rect.fromCenter(center: Offset(xMad, back - 10), width: 46, height: 20);
    c.drawRect(mb, _vgrad(mb, const Color(0xFFF6E7C4), const Color(0xFFE3C98F)));
    c.drawArc(Rect.fromCenter(center: Offset(xMad + 6, back - 20), width: 22, height: 24), math.pi, math.pi, true, _fill(const Color(0xFF2F7F57)));
    c.drawArc(Rect.fromCenter(center: Offset(xMad - 9, back - 20), width: 14, height: 14), math.pi, math.pi, true, _fill(const Color(0xFFB9C0CC)));
    for (final dx in [-26.0, 26.0]) {
      c.drawRect(Rect.fromLTWH(xMad + dx - 2.5, back - 42, 5, 42), _vgrad(Rect.fromLTWH(xMad + dx - 2.5, back - 42, 5, 42), const Color(0xFFF1E3C0), const Color(0xFFD8BE86)));
      c.drawCircle(Offset(xMad + dx, back - 44), 2.8, _fill(_gold));
    }
    _text(c, 'المدينة المنورة', Offset(xMad, back + 10), 11, Colors.white);

    // مبنى الشركة في مصر
    final co = Rect.fromLTWH(xCo - 24, back - 58, 48, 58);
    c.drawRRect(RRect.fromRectAndRadius(co, const Radius.circular(3)), _vgrad(co, const Color(0xFF045873), _navy));
    for (var r = 0; r < 3; r++) {
      for (var k = 0; k < 4; k++) {
        c.drawRect(Rect.fromLTWH(co.left + 6 + k * 10.5, co.top + 26 + r * 10, 6, 5), _fill(_gold.withOpacity(.9)));
      }
    }
    c.drawRect(Rect.fromLTWH(xCo - 1, co.top - 10, 2, 10), _fill(Colors.white70));
    _text(c, 'خُطى', Offset(xCo, co.top + 12), 12.5, _gold);
    _text(c, 'مصر', Offset(xCo, back + 10), 11, Colors.white);

    // الطيارتين (كل دورة مرتين): واحدة لمكة وواحدة للمدينة
    final roof = Offset(xCo, co.top - 8);
    final u = (t * 2) % 1.0;
    if (u < 0.62) {
      final f = _ease(u / 0.62);
      final alpha = u > 0.5 ? (1 - (u - 0.5) / 0.12).clamp(0.0, 1.0) : 1.0;
      for (final dest in [Offset(xMak, back - 56), Offset(xMad, back - 56)]) {
        final ctrl = Offset((roof.dx + dest.dx) / 2, 6);
        for (var i = 1; i <= 9; i++) {
          final ff = f - i * 0.014;
          if (ff < 0) break;
          final tp = _bez(roof, ctrl, dest, ff);
          c.drawCircle(tp + const Offset(-2, 2), 2.4 - i * 0.2, _fill(Colors.white.withOpacity((0.4 - i * 0.04) * alpha)));
        }
        final p = _bez(roof, ctrl, dest, f);
        final q = _bez(roof, ctrl, dest, (f + 0.02).clamp(0.0, 1.0));
        final dx = q.dx - p.dx, dy = q.dy - p.dy;
        final flip = dx < 0;
        _plane(c, p, math.atan2(dy, flip ? -dx : dx).clamp(-0.6, 0.6), flip, 0.85, alpha);
      }
    }

    // سكة القطار + الكابل العلوي والأعمدة
    c.drawLine(Offset(xMad, trackY), Offset(xMak, trackY), Paint()..color = const Color(0xFFB9BFCA)..strokeWidth = 2);
    for (double x = xMad; x <= xMak; x += 9) {
      c.drawLine(Offset(x, trackY - 1), Offset(x, trackY + 2.5), Paint()..color = const Color(0xFF6B7280)..strokeWidth = 1);
    }
    final pole = Paint()..color = const Color(0xFF9CA3AF)..strokeWidth = 1;
    for (double x = xMad + 14; x <= xMak; x += 44) {
      c.drawLine(Offset(x, trackY), Offset(x, trackY - 24), pole);
    }
    c.drawLine(Offset(xMad, trackY - 20), Offset(xMak, trackY - 20), Paint()..color = const Color(0xFF9CA3AF).withOpacity(.8)..strokeWidth = .7);
    final ph = 2 * math.pi * t;
    final pos = 0.5 - 0.5 * math.cos(ph);
    final dir = math.sin(ph) >= 0 ? 1.0 : -1.0;
    final tx = _lerp(xMad + 52, xMak - 52, pos);
    c.save();
    c.translate(tx, trackY);
    c.scale(dir * 0.72, 0.72);
    _train(c);
    c.restore();
    _text(c, 'قطار الحرمين السريع', Offset((xMad + xMak) / 2, trackY + 12), 10, Colors.white70, w: FontWeight.normal);

    // الفنادق
    final hx = [w * 0.58, w * 0.69, w * 0.80];
    final hh = [32.0, 40.0, 32.0];
    final hc = [const Color(0xFFB8926A), const Color(0xFF8D99AE), const Color(0xFFCDAA6D)];
    for (var k = 0; k < 3; k++) {
      final r = Rect.fromLTWH(hx[k] - 16, hotelBase - hh[k], 32, hh[k]);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)), _vgrad(r, hc[k], Color.lerp(hc[k], Colors.black, .3)!));
      for (var a = 0; a < 4; a++) {
        for (var b = 0; b < 3; b++) {
          final wy = r.top + 5 + a * 8;
          if (wy < hotelBase - 12) {
            final lit = (a * 3 + b + k) % 3 != 0;
            c.drawRect(Rect.fromLTWH(r.left + 5 + b * 9, wy, 5, 4), _fill(lit ? const Color(0xFFFFE9A8) : const Color(0xFF3A4254)));
          }
        }
      }
      c.drawRect(Rect.fromLTWH(hx[k] - 5, hotelBase - 8, 10, 8), _fill(_navy));
      c.drawRect(Rect.fromLTWH(hx[k] - 7, hotelBase - 10, 14, 2.4), _fill(_gold));
      c.drawRect(Rect.fromLTWH(r.left + 6, r.top - 3, r.width - 12, 3), _fill(Colors.white54));
    }
    c.drawRect(Rect.fromLTWH(xSaudi, hotelBase, w - xSaudi, roadTop - hotelBase), _fill(const Color(0x66C9B88F))); // رصيف

    // باص الـ VIP: بيقف عند كل فندق وبينزّل ركاب
    const stops = [[0.20, 0.30], [0.45, 0.55], [0.70, 0.80]];
    double bx;
    if (t < stops[0][0]) {
      bx = _lerp(xSaudi - 60, hx[0], _ease(t / stops[0][0]));
    } else if (t < stops[0][1]) {
      bx = hx[0];
    } else if (t < stops[1][0]) {
      bx = _lerp(hx[0], hx[1], _ease((t - stops[0][1]) / (stops[1][0] - stops[0][1])));
    } else if (t < stops[1][1]) {
      bx = hx[1];
    } else if (t < stops[2][0]) {
      bx = _lerp(hx[1], hx[2], _ease((t - stops[1][1]) / (stops[2][0] - stops[1][1])));
    } else if (t < stops[2][1]) {
      bx = hx[2];
    } else {
      bx = _lerp(hx[2], w + 70, _ease((t - stops[2][1]) / (1 - stops[2][1])));
    }
    c.save();
    c.clipRect(Rect.fromLTWH(xSaudi, 0, w, s.height));
    c.save();
    c.translate(bx, roadTop + 23);
    c.scale(0.8, 0.8);
    _bus(c);
    c.restore();

    // الركاب بينزلوا من باب الباص ويدخلوا الفندق
    final shirts = [Colors.white, _gold, const Color(0xFFE7EDF7)];
    for (var k = 0; k < 3; k++) {
      final a = stops[k][0], b = stops[k][1];
      if (t >= a + 0.01 && t <= b + 0.03) {
        final pp = (t - a) / (b - a);
        for (var i = 0; i < 3; i++) {
          final f = (pp * 1.5 - i * 0.2).clamp(0.0, 1.0);
          if (f <= 0 || f >= 1) continue;
          final from = Offset(hx[k] + 15, roadTop + 14);
          final to = Offset(hx[k] - 2 + i * 2, hotelBase - 1);
          final p = Offset(_lerp(from.dx, to.dx, f), _lerp(from.dy, to.dy, f));
          _person(c, p, shirts[i], f > .85 ? (1 - f) / .15 : 1.0, bag: i != 1);
        }
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => true;
}

// توهج + موجات + شرارات ذهبية حوالين اللوجو وقت ظهوره
class _BurstPainter extends CustomPainter {
  final double t;
  _BurstPainter(this.t);
  @override
  void paint(Canvas c, Size s) {
    if (t <= 0) return;
    final o = s.center(Offset.zero);
    final gr = 95 + 55 * t;
    c.drawCircle(o, gr, Paint()..shader = RadialGradient(colors: [_gold.withOpacity(.40 * t), _gold.withOpacity(0)]).createShader(Rect.fromCircle(center: o, radius: gr)));
    for (var r = 0; r < 3; r++) {
      final rt = ((t - r * 0.16) / (1 - r * 0.16)).clamp(0.0, 1.0);
      if (rt <= 0 || rt >= 1) continue;
      c.drawCircle(o, 70 + 115 * rt, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.6 * (1 - rt) + .6..color = _gold.withOpacity(.7 * (1 - rt)));
    }
    final fade = (1 - t).clamp(0.0, 1.0);
    for (var k = 0; k < 18; k++) {
      final a = k / 18 * 2 * math.pi + (k.isEven ? .1 : -.1);
      final f = 0.65 + 0.35 * ((k * 37) % 10) / 10;
      final d = 70 + 130 * t * f;
      final p = o + Offset(math.cos(a) * d, math.sin(a) * d * .85);
      final sz = (3 + (k % 3) * 1.6) * (0.4 + fade);
      final path = Path()
        ..moveTo(p.dx, p.dy - sz * 1.6)..lineTo(p.dx + sz * .5, p.dy)..lineTo(p.dx, p.dy + sz * 1.6)..lineTo(p.dx - sz * .5, p.dy)..close()
        ..moveTo(p.dx - sz * 1.6, p.dy)..lineTo(p.dx, p.dy + sz * .5)..lineTo(p.dx + sz * 1.6, p.dy)..lineTo(p.dx, p.dy - sz * .5)..close();
      c.drawPath(path, Paint()..color = (k.isEven ? _gold : Colors.white).withOpacity(fade));
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.t != t;
}
