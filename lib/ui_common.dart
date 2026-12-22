import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'config.dart';
import 'models.dart';
import 'store.dart';

/// Классическая, спокойная для глаз кинематографическая палитра (Midnight Slate & Warm Gold):
/// • Глубокий графитово-сланцевый фон (#0F1115) вместо резкого чёрного (#000000) — снижает усталость глаз
/// • Мягкий тёплый белый (#F1F3F6) вместо слепящего #FFFFFF — комфортное чтение вечером
/// • Благородное тёплое золото (#E2B45A) — главный классический акцент кинопремий и навигации
/// • Спокойный стальной сине-бирюзовый (#5FA8D3) — статус эфира, серии и прогресс
class C {
  static const bg = Color(0xFF0F1115);
  static const s1 = Color(0xFF171A21);
  static const s2 = Color(0xFF20242E);
  static const line = Color(0xFF2B3140);
  static const tx = Color(0xFFF1F3F6);
  static const tx2 = Color(0xFF949DAD);
  static const pk = Color(0xFFE2B45A);
  static const jd = Color(0xFF5FA8D3);
  static const gd = Color(0xFFE8C06A);
  static const ok = Color(0xFF59C38E);
  static const shade = Color(0xDE0F1115);
  static const onPk = Color(0xFF16130C);
  static const rd = Color(0xFFE06C75);
}

String two(int n) => n.toString().padLeft(2, '0');

String fmtNum(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

String _fmtDate(String iso) => fmtDate(iso);
String fmtDate(String iso) {
  if (iso.length < 10) return iso;
  final y = int.tryParse(iso.substring(0, 4));
  final m = int.tryParse(iso.substring(5, 7));
  final d = int.tryParse(iso.substring(8, 10));
  if (y == null || m == null || d == null || m < 1 || m > 12) return iso;
  return '$d ${Cfg.months[m - 1]} $y';
}
String ruStatus(String s) => Cfg.statuses[s] ?? s;
String ruGenre(String g) => Cfg.genres[g] ?? g;

class Poster extends StatelessWidget {
  final Drama d;
  final int? cacheWidth;
  const Poster(this.d, {this.cacheWidth, super.key});
  @override
  Widget build(BuildContext context) {
    final t = store.ruTitle(d);
    final ph = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF212633), Color(0xFF13161D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0x1FE2B45A),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x55E2B45A), width: 1),
            ),
            child: Text(
              t.isEmpty ? '?' : t.substring(0, 1).toUpperCase(),
              style: const TextStyle(color: C.pk, fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: C.tx2, fontSize: 11, fontWeight: FontWeight.w600, height: 1.2),
          ),
        ],
      ),
    );
    if (d.poster.isEmpty) {
      store.ensureDramaPoster(d);
      return ph;
    }
    return CachedPic(
      d.poster,
      placeholder: ph,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      memCacheWidth: cacheWidth,
    );
  }
}

class CachedPic extends StatelessWidget {
  final String url;
  final Widget placeholder;
  final BoxFit fit;
  final Alignment alignment;
  final int? memCacheWidth;
  final int? memCacheHeight;
  const CachedPic(
    this.url, {
    required this.placeholder,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.memCacheWidth,
    this.memCacheHeight,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final clean = url.trim();
    if (clean.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: clean,
      fit: fit,
      alignment: alignment,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}

class Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const Pill(this.icon, this.text, this.color, {super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xE612151C),
        border: Border.all(color: const Color(0x2EFFFFFF), width: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        if (text.isNotEmpty) const SizedBox(width: 4),
        if (text.isNotEmpty)
          Text(
            text,
            style: TextStyle(color: color == C.gd ? C.tx : color, fontSize: 11, fontWeight: FontWeight.w700),
          ),
      ]),
    );
  }
}

class FilterPill extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  const FilterPill(this.label, this.on, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? C.pk : C.s1,
          border: Border.all(color: on ? C.pk : C.line, width: 0.9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: on ? C.onPk : C.tx2,
            fontWeight: on ? FontWeight.w800 : FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

class ChipRow extends StatelessWidget {
  final List<Widget> children;
  const ChipRow(this.children, {super.key});
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 36, child: ListView(scrollDirection: Axis.horizontal, children: children));
}

class SectionTitle extends StatelessWidget {
  final String text;
  final bool live;
  final String? trailing;
  final VoidCallback? onTrailingTap;
  const SectionTitle(this.text, {this.live = false, this.trailing, this.onTrailingTap, super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(children: [
        if (live)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(right: 8),
            decoration: const BoxDecoration(color: C.jd, shape: BoxShape.circle),
          )
        else
          Container(
            width: 3,
            height: 15,
            margin: const EdgeInsets.only(right: 9),
            decoration: BoxDecoration(color: C.pk, borderRadius: BorderRadius.circular(2)),
          ),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: C.tx, letterSpacing: -0.2),
          ),
        ),
        if (trailing != null)
          GestureDetector(
            onTap: onTrailingTap,
            child: Text(
              trailing!,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.pk),
            ),
          ),
      ]),
    );
  }
}

class EmptyBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const EmptyBox(this.icon, this.title, this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: C.s1,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: C.line),
          ),
          child: Icon(icon, size: 28, color: C.pk),
        ),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: C.tx)),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: C.tx2, fontSize: 13, height: 1.4)),
      ]),
    );
  }
}

String _plural(int n, String one, String few, String many) {
  final m100 = n.abs() % 100;
  final m10 = n.abs() % 10;
  if (m100 >= 11 && m100 <= 19) return many;
  if (m10 == 1) return one;
  if (m10 >= 2 && m10 <= 4) return few;
  return many;
}

String fmtCountdownLong(Duration diff, int epNum, {bool isPremiere = false}) {
  if (diff.isNegative) return '';
  final days = diff.inDays;
  final hours = diff.inHours % 24;
  final mins = diff.inMinutes % 60;
  final prefix = isPremiere ? 'До премьеры: ' : 'До $epNum-й серии: ';
  final parts = <String>[];
  if (days > 0) parts.add('$days ${_plural(days, "день", "дня", "дней")}');
  if (hours > 0 || days > 0) parts.add('$hours ${_plural(hours, "час", "часа", "часов")}');
  if (days == 0) parts.add('$mins мин');
  return '$prefix${parts.join(" ")}';
}

String fmtCountdownShort(Duration diff, int epNum, {bool isPremiere = false}) {
  if (diff.isNegative) return '';
  final days = diff.inDays;
  final hours = diff.inHours % 24;
  final mins = diff.inMinutes % 60;
  final label = isPremiere ? 'Премьера' : 'С.$epNum';
  if (days > 0) return '$label · $daysд $hoursч';
  if (hours > 0) return '$label · $hoursч $minsм';
  return '$label · $minsм';
}

class EpisodeCountdownBadge extends StatefulWidget {
  final Drama drama;
  final bool compact;
  final bool banner;
  const EpisodeCountdownBadge(this.drama, {this.compact = false, this.banner = false, super.key});
  @override
  State<EpisodeCountdownBadge> createState() => _EpisodeCountdownBadgeState();
}

class _EpisodeCountdownBadgeState extends State<EpisodeCountdownBadge> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    store.requestEpIfNeeded(widget.drama);
    _t = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant EpisodeCountdownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drama.id != widget.drama.id) {
      store.requestEpIfNeeded(widget.drama);
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = store.nextEpInfo(widget.drama);
    if (info == null) return const SizedBox.shrink();
    final diff = info.target.difference(DateTime.now());
    if (diff.isNegative || diff.inDays > 120) return const SizedBox.shrink();

    if (widget.banner) {
      final txt = fmtCountdownLong(diff, info.number, isPremiere: info.isPremiere);
      if (txt.isEmpty) return const SizedBox.shrink();
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: C.s1,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          const Icon(Icons.schedule_rounded, color: C.jd, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(txt, style: const TextStyle(color: C.tx, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          Text(
            fmtDate(info.airdate),
            style: const TextStyle(color: C.tx2, fontSize: 12),
          ),
        ]),
      );
    }

    final shortTxt = fmtCountdownShort(diff, info.number, isPremiere: info.isPremiere);
    if (shortTxt.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 6.5 : 8, vertical: widget.compact ? 3 : 4),
      decoration: BoxDecoration(
        color: const Color(0xE612151C),
        border: Border.all(color: const Color(0x33FFFFFF), width: 0.7),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.schedule_rounded, size: widget.compact ? 10.5 : 12, color: C.jd),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 110),
          child: Text(
            shortTxt,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: C.tx, fontSize: widget.compact ? 10 : 11, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}

class DubBadge extends StatelessWidget {
  final String dub;
  final bool small;
  const DubBadge(this.dub, {this.small = false, super.key});
  @override
  Widget build(BuildContext context) {
    if (dub.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 7 : 9, vertical: small ? 3 : 4.5),
      decoration: BoxDecoration(
        color: const Color(0xE6151821),
        border: Border.all(color: const Color(0x4DE2B45A), width: 0.8),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.mic_none_rounded, size: small ? 11 : 12.5, color: C.pk),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 140),
          child: Text(
            dub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: C.pk, fontSize: small ? 10.5 : 11.5, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}
