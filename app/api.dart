import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const site = 'https://hamsatouirsmcompany.github.io/hamsa/';
const apiUrl = 'https://script.google.com/macros/s/AKfycbxRr2PYw2kkY9TiAGVT0MfswIBsxYPtrVuRBvXjzrOTVdr7ueGHOSLjHkUEZkshPmEOFg/exec';
const waNumber = '201026666454';
const landline = '034214929';
final mapsUrl = 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('37 بهاء الدين الغتوري سيدي جابر الإسكندرية')}';

Future<void> open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
Future<void> whatsapp(String text) => open('https://wa.me/$waNumber?text=${Uri.encodeComponent(text)}');
String imgUrl(String? p) => p == null || p.isEmpty ? '' : (p.startsWith('http') ? p : site + p);
String msg(Object e) => e.toString().replaceFirst('Exception: ', '');

class Api {
  static String? token;
  static Map? me;
  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('t');
    final m = p.getString('me');
    if (m != null) me = jsonDecode(m);
  }

  static Future<void> logout() async {
    token = null; me = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('t'); await p.remove('me');
  }

  // نسخة محفوظة من آخر رد (في الذاكرة وعلى الموبايل) عشان الصفحات تفتح فورًا وبعدين تتحدّث
  static final Map<String, Map> memo = {};
  static Future<Map?> cached(String action) async {
    if (memo[action] != null) return memo[action];
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString('c_$action');
      if (s != null) return memo[action] = jsonDecode(s) as Map;
    } catch (_) {}
    return null;
  }

  // يجيب العروض والفائزين في الخلفية وقت شاشة البداية
  static void prefetch() {
    for (final a in ['offers', 'winners']) {
      get(a).catchError((_) => <dynamic, dynamic>{});
    }
  }

  static Future<Map> get(String action) async {
    final r = await http.get(Uri.parse('$apiUrl?action=$action'));
    final body = utf8.decode(r.bodyBytes);
    final j = jsonDecode(body) as Map;
    if (action != 'live' && j['error'] == null) {
      memo[action] = j;
      SharedPreferences.getInstance().then((p) => p.setString('c_$action', body)).catchError((_) => false);
    }
    return j;
  }

  static Future<dynamic> getUrl(String url) async {
    final r = await http.get(Uri.parse(url));
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  // Apps Script بيرد على POST بتحويل (302) لازم نتبعه بـ GET
  static Future<Map> post(String action, [Map<String, dynamic> d = const {}]) async {
    final c = http.Client();
    try {
      var r = await c.post(Uri.parse(apiUrl), body: jsonEncode({'action': action, 'token': token, ...d}));
      if (r.statusCode >= 300 && r.statusCode < 400 && r.headers['location'] != null) {
        r = await c.get(Uri.parse(r.headers['location']!));
      }
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
      if (j['error'] != null) {
        if ('${j['error']}'.contains('سجّل الدخول')) await logout();
        throw Exception(j['error']);
      }
      return j;
    } finally { c.close(); }
  }

  static Future<void> login(String u, String p) async {
    final r = await post('login', {'u': u, 'p': p});
    token = r['token']; me = {'name': r['name'], 'role': r['role']};
    final s = await SharedPreferences.getInstance();
    await s.setString('t', token!); await s.setString('me', jsonEncode(me));
  }
}

// نفس منطق live.js في الموقع
String? liveSrc(String u) {
  final m = RegExp(r'''src=["']([^"']+)["']''').firstMatch(u);
  if (m != null) u = m.group(1)!.replaceAll('&amp;', '&');
  u = u.trim();
  final x = Uri.tryParse(u);
  if (x == null || x.scheme != 'https') return null;
  final h = x.host.replaceFirst(RegExp(r'^(www|m)\.'), '');
  if (h.endsWith('cloudflarestream.com')) {
    final p = x.path.replaceFirst(RegExp(r'/(watch|iframe)?/?$'), '');
    return x.replace(path: '$p/iframe', queryParameters: {'autoplay': 'true', 'muted': 'true'}).toString();
  }
  if (h == 'youtu.be' || h == 'youtube.com' || h == 'youtube-nocookie.com') {
    final id = h == 'youtu.be' ? (x.path.length > 1 ? x.path.substring(1) : null) : (x.queryParameters['v'] ?? RegExp(r'^/(?:live|embed|shorts)/([\w-]{6,})').firstMatch(x.path)?.group(1));
    final ch = RegExp(r'^/channel/(UC[\w-]+)').firstMatch(x.path)?.group(1);
    if (id != null && RegExp(r'^[\w-]{6,20}$').hasMatch(id)) return 'https://www.youtube-nocookie.com/embed/$id?autoplay=1&mute=1&rel=0&playsinline=1&controls=0&modestbranding=1&iv_load_policy=3&disablekb=1&fs=0&enablejsapi=1';
    if (ch != null) return 'https://www.youtube-nocookie.com/embed/live_stream?channel=$ch&autoplay=1&mute=1&rel=0&playsinline=1&controls=0&modestbranding=1&iv_load_policy=3&disablekb=1&fs=0&enablejsapi=1';
    return null;
  }
  if (h == 'facebook.com' || h == 'fb.watch') return 'https://www.facebook.com/plugins/video.php?href=${Uri.encodeComponent(u)}&show_text=false&autoplay=true&mute=1';
  return null;
}

// صفحة التشغيل: البث + لوجو الشركة، ومن غير أي طريق للخروج على YouTube/Facebook
String liveHtml(String s) {
  final yt = s.contains('youtube-nocookie.com'), fb = s.contains('facebook.com');
  final frame = yt ? 'position:absolute;left:0;top:-64px;width:100%;height:calc(100% + 128px);pointer-events:none' : 'position:absolute;left:0;top:0;width:100%;height:100%';
  final shield = fb ? '<div class="sh"></div>' : '';
  final mute = yt ? '<button class="um" id="um">🔊 تشغيل الصوت</button>' : '';
  return '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>'
      'html,body{margin:0;height:100%;background:#000;overflow:hidden}.w{position:relative;width:100%;height:100%;overflow:hidden}iframe{border:0}'
      '.lg{position:absolute;top:8px;right:8px;z-index:3;pointer-events:none;background:rgba(255,255,255,.93);border-radius:10px;padding:3px 8px;box-shadow:0 2px 8px rgba(0,0,0,.25)}.lg img{height:36px;display:block}'
      '.um{position:absolute;bottom:10px;left:10px;z-index:3;border:0;border-radius:20px;padding:8px 14px;background:#e7a131;color:#05384f;font:700 13px sans-serif}'
      '.sh{position:absolute;left:0;right:0;top:0;height:56px;z-index:2}</style></head><body><div class="w">'
      '<iframe src="$s" style="$frame" sandbox="allow-scripts allow-same-origin allow-presentation" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>'
      '$shield<span class="lg"><img src="${site}images/logo-live.webp"></span>$mute</div>'
      '<script>var b=document.getElementById("um");if(b)b.onclick=function(){var f=document.querySelector("iframe").contentWindow;'
      '["unMute","playVideo"].forEach(function(c){f.postMessage(JSON.stringify({event:"command",func:c,args:[]}),"*")});'
      'f.postMessage(JSON.stringify({event:"command",func:"setVolume",args:[100]}),"*");b.remove()}</script></body></html>';
}
