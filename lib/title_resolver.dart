import 'dart:convert';
import 'package:http/http.dart' as http;
import 'secrets.dart';
import 'models.dart';
import 'dict.dart';

class TitleResolver {
  static final Map<String, String> _cache = {};

  static Future<(String?, String?)> resolve(Drama d) async {
    final key = d.imdb.isNotEmpty ? d.imdb : 'name:${d.en}';
    if (_cache.containsKey(key)) {
      final v = _cache[key]!;
      if (v.isEmpty) return (null, null);
      return (v, 'cache');
    }
    if (d.imdb.isNotEmpty && Secrets.kinopoiskApiKey.isNotEmpty) {
      final r = await _kinopoiskByImdb(d.imdb);
      if (r != null) { _cache[key] = r; return (r, 'kinopoisk'); }
    }
    if (Secrets.kinopoiskApiKey.isNotEmpty) {
      final r = await _kinopoiskByName(d.en, d.year);
      if (r != null) { _cache[key] = r; return (r, 'kinopoisk'); }
    }
    _cache[key] = '';
    return (null, null);
  }

  static Future<List<RuHit>?> searchRu(String q) async {
    if (Secrets.kinopoiskApiKey.isEmpty) return null;
    try {
      final url = Uri.https('api.kinopoisk.dev', '/v1.4/movie/search', {'query': q, 'limit': '10'});
      final r = await http.get(url, headers: {
        'X-API-KEY': Secrets.kinopoiskApiKey,
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      final out = <RuHit>[];
      if (j is Map && j['docs'] is List) {
        for (final m in j['docs'] as List) {
          if (m is! Map) continue;
          final type = (m['type'] ?? '').toString();
          if (!type.contains('series')) continue;
          final ru = (m['name'] ?? '').toString();
          final en = (m['alternativeName'] ?? m['enName'] ?? '').toString();
          if (!hasCyr(ru)) continue;
          final ex = m['externalId'];
          final imdb = ex is Map && ex['imdb'] != null ? ex['imdb'].toString() : '';
          final yr = m['year'];
          out.add(RuHit(ru, en, yr is int ? yr : null, imdb, 'kinopoisk'));
        }
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _kinopoiskByImdb(String imdb) async {
    try {
      final url = Uri.parse('https://api.kinopoisk.dev/v1.4/movie?externalId.imdb=$imdb&limit=1');
      final r = await http.get(url, headers: {
        'X-API-KEY': Secrets.kinopoiskApiKey,
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is Map && j['docs'] is List && (j['docs'] as List).isNotEmpty) {
        final m = (j['docs'] as List)[0];
        final name = (m['name'] ?? '').toString();
        if (name.isNotEmpty && hasCyr(name)) return name;
        final alt = (m['alternativeName'] ?? '').toString();
        if (alt.isNotEmpty && hasCyr(alt)) return alt;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> _kinopoiskByName(String en, int? year) async {
    try {
      final params = <String, String>{'query': en, 'limit': '5', 'type': 'tv-series'};
      final url = Uri.https('api.kinopoisk.dev', '/v1.4/movie/search', params);
      final r = await http.get(url, headers: {
        'X-API-KEY': Secrets.kinopoiskApiKey,
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is Map && j['docs'] is List) {
        for (final m in j['docs'] as List) {
          if (m is! Map) continue;
          final yr = m['year'];
          if (year != null && yr is int && (yr - year).abs() > 1) continue;
          final cs = m['countries'];
          var known = false;
          var korean = false;
          if (cs is List && cs.isNotEmpty) {
            known = true;
            for (final c in cs) {
              if (c is Map) {
                final n = (c['name'] ?? '').toString();
                if (n == 'Южная Корея' || n == 'Корея Южная') korean = true;
              }
            }
          }
          final alt = (m['alternativeName'] ?? m['enName'] ?? '').toString();
          if (known && !korean) continue;
          if (!known && nk(alt) != nk(en)) continue;
          final name = (m['name'] ?? '').toString();
          if (name.isNotEmpty && hasCyr(name)) return name;
        }
      }
    } catch (_) {}
    return null;
  }

  static final Map<String, RealMeta?> _metaCache = {};

  static Future<RealMeta?> fetchRealMeta(Drama d) async {
    if (Secrets.kinopoiskApiKey.isEmpty) return null;
    final key = d.imdb.isNotEmpty ? 'im:${d.imdb}' : 'en:${nk(d.en)}:${d.year ?? 0}';
    if (_metaCache.containsKey(key)) return _metaCache[key];
    RealMeta? res;
    if (d.imdb.isNotEmpty) {
      res = await _kpMetaByImdb(d.imdb);
    }
    if (res == null && d.en.isNotEmpty) {
      res = await _kpMetaByName(d.en, d.year);
    }
    _metaCache[key] = res;
    return res;
  }

  static RealMeta? _parseKpMeta(Map m) {
    double? rating;
    var src = '';
    final rObj = m['rating'];
    if (rObj is Map) {
      final kp = (rObj['kp'] as num?)?.toDouble();
      final imdb = (rObj['imdb'] as num?)?.toDouble();
      if (kp != null && kp > 0.5) {
        rating = double.parse(kp.toStringAsFixed(1));
        src = 'kp';
      } else if (imdb != null && imdb > 0.5) {
        rating = double.parse(imdb.toStringAsFixed(1));
        src = 'imdb';
      }
    }
    var poster = '';
    final pObj = m['poster'];
    if (pObj is Map) {
      poster = (pObj['previewUrl'] ?? pObj['url'] ?? '').toString().trim();
    }
    var ru = (m['name'] ?? '').toString().trim();
    if (!hasCyr(ru)) ru = '';
    if (rating == null && poster.isEmpty && ru.isEmpty) return null;
    return RealMeta(rating: rating, ratingSource: src, poster: poster, ruTitle: ru);
  }

  static Future<RealMeta?> _kpMetaByImdb(String imdb) async {
    try {
      final url = Uri.parse('https://api.kinopoisk.dev/v1.4/movie?externalId.imdb=$imdb&limit=1');
      final r = await http.get(url, headers: {
        'X-API-KEY': Secrets.kinopoiskApiKey,
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is Map && j['docs'] is List && (j['docs'] as List).isNotEmpty) {
        final m = (j['docs'] as List)[0];
        if (m is Map) return _parseKpMeta(m);
      }
    } catch (_) {}
    return null;
  }

  static Future<RealMeta?> _kpMetaByName(String en, int? year) async {
    try {
      final params = <String, String>{'query': en, 'limit': '5', 'type': 'tv-series'};
      final url = Uri.https('api.kinopoisk.dev', '/v1.4/movie/search', params);
      final r = await http.get(url, headers: {
        'X-API-KEY': Secrets.kinopoiskApiKey,
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is Map && j['docs'] is List) {
        for (final m in j['docs'] as List) {
          if (m is! Map) continue;
          final yr = m['year'];
          if (year != null && yr is int && (yr - year).abs() > 1) continue;
          final cs = m['countries'];
          var known = false;
          var korean = false;
          if (cs is List && cs.isNotEmpty) {
            known = true;
            for (final c in cs) {
              if (c is Map) {
                final n = (c['name'] ?? '').toString();
                if (n == 'Южная Корея' || n == 'Корея Южная') korean = true;
              }
            }
          }
          final alt = (m['alternativeName'] ?? m['enName'] ?? '').toString();
          if (known && !korean) continue;
          if (!known && nk(alt) != nk(en)) continue;
          final meta = _parseKpMeta(m);
          if (meta != null) return meta;
        }
      }
    } catch (_) {}
    return null;
  }
}

class RealMeta {
  final double? rating;
  final String ratingSource;
  final String poster;
  final String ruTitle;
  const RealMeta({this.rating, this.ratingSource = '', this.poster = '', this.ruTitle = ''});
}
