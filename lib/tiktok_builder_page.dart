import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'models.dart';
import 'native.dart';
import 'store.dart';
import 'ui_common.dart';

class _CardTheme {
  final String name;
  final Color bgTop;
  final Color bgBottom;
  final Color cardBg;
  final Color accent;
  final Color border;
  const _CardTheme(this.name, this.bgTop, this.bgBottom, this.cardBg, this.accent, this.border);
}

const List<_CardTheme> _kThemes = [
  _CardTheme('Золотой нуар', Color(0xFF141720), Color(0xFF0A0C10), Color(0xFF1A1E28), Color(0xFFE2B45A), Color(0xFF2E3546)),
  _CardTheme('Ночной сланец', Color(0xFF101824), Color(0xFF090D14), Color(0xFF16202F), Color(0xFF5FA8D3), Color(0xFF27374D)),
  _CardTheme('Киноафиша', Color(0xFF1C1418), Color(0xFF0C0A0C), Color(0xFF241A1F), Color(0xFFE58C7A), Color(0xFF3D2B33)),
];

class TikTokBuilderPage extends StatefulWidget {
  const TikTokBuilderPage({super.key});

  @override
  State<TikTokBuilderPage> createState() => _TikTokBuilderPageState();
}

class _TikTokBuilderPageState extends State<TikTokBuilderPage> {
  final GlobalKey _sheetKey = GlobalKey();
  final GlobalKey _singleExportKey = GlobalKey();
  late final TextEditingController _titleCtl;
  final PageController _pageCtl = PageController();
  int _previewMode = 0; // 0 = Общий лист (1 фото), 1 = По одной (слайды 9:16)
  int _themeIdx = 0;
  int _currentSlide = 0;
  bool _saving = false;
  String _saveProgress = '';
  int _exportSingleIdx = 0;

  @override
  void initState() {
    super.initState();
    _titleCtl = TextEditingController(text: store.tiktokTitle);
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    _pageCtl.dispose();
    super.dispose();
  }

  List<(TikTokPickItem, Drama)> _resolvedPicks() {
    final out = <(TikTokPickItem, Drama)>[];
    for (final p in store.tiktokPicks) {
      final d = store.find(p.dramaId);
      if (d != null) out.add((p, d));
    }
    return out;
  }

  Future<Uint8List?> _captureKey(GlobalKey key, {double pixelRatio = 3.0}) async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 90));
      final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveAllAsOneSheet() async {
    final picks = _resolvedPicks();
    if (picks.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _saveProgress = 'Создаём общий лист...';
      _previewMode = 0;
    });
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final bytes = await _captureKey(_sheetKey, pixelRatio: 3.0);
    var ok = false;
    if (bytes != null && bytes.isNotEmpty) {
      final ts = DateTime.now().millisecondsSinceEpoch;
      ok = await Native.saveImageToGallery(bytes, 'dorama_top10_sheet_$ts.png');
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveProgress = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Общий лист сохранён в Галерею (Pictures/DoramaPulse)'
            : 'Не удалось сохранить фото в Галерею'),
      ),
    );
  }

  Future<void> _saveCurrentSlideOnly() async {
    final picks = _resolvedPicks();
    if (picks.isEmpty || _saving) return;
    final idx = _currentSlide.clamp(0, picks.length - 1);
    setState(() {
      _saving = true;
      _exportSingleIdx = idx;
      _saveProgress = 'Сохраняем карточку #${idx + 1}...';
    });
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final bytes = await _captureKey(_singleExportKey, pixelRatio: 3.0);
    var ok = false;
    if (bytes != null && bytes.isNotEmpty) {
      final ts = DateTime.now().millisecondsSinceEpoch;
      ok = await Native.saveImageToGallery(bytes, 'dorama_card_${idx + 1}_$ts.png');
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveProgress = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Карточка #${idx + 1} сохранена в Галерею (Pictures/DoramaPulse)'
            : 'Не удалось сохранить карточку'),
      ),
    );
  }

  Future<void> _saveEachIndividually() async {
    final picks = _resolvedPicks();
    if (picks.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _saveProgress = 'Сохраняем 1 из ${picks.length}...';
    });
    var savedCount = 0;
    final ts = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < picks.length; i++) {
      if (!mounted) break;
      setState(() {
        _exportSingleIdx = i;
        _saveProgress = 'Сохраняем ${i + 1} из ${picks.length}...';
      });
      await Future<void>.delayed(const Duration(milliseconds: 150));
      final bytes = await _captureKey(_singleExportKey, pixelRatio: 3.0);
      if (bytes != null && bytes.isNotEmpty) {
        final ok = await Native.saveImageToGallery(bytes, 'dorama_top_${i + 1}_$ts.png');
        if (ok) savedCount++;
      }
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveProgress = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(savedCount > 0
            ? 'Сохранено $savedCount из ${picks.length} карточек в Галерею (Pictures/DoramaPulse)'
            : 'Не удалось сохранить карточки в Галерею'),
      ),
    );
  }

  Future<void> _openAddDramaSheet() async {
    if (store.tiktokPicks.length >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Можно выбрать максимум 10 дорам')),
      );
      return;
    }
    final searchCtl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.s1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: C.line),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final q = searchCtl.text.trim();
          final results = store.browse(sort: q.isEmpty ? 'top' : 'new', q: q).take(50).toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.82,
            maxChildSize: 0.94,
            minChildSize: 0.5,
            builder: (_, scrollCtl) => SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(4)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Добавить дораму (${store.tiktokPicks.length}/10)',
                            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: C.tx),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded, color: C.tx2),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      controller: searchCtl,
                      onChanged: (_) => setS(() {}),
                      style: const TextStyle(color: C.tx, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Поиск дорамы по названию...',
                        hintStyle: const TextStyle(color: C.tx2),
                        prefixIcon: const Icon(Icons.search_rounded, color: C.tx2, size: 20),
                        filled: true,
                        fillColor: C.bg,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: C.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: C.line),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtl,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final d = results[i];
                        final selected = store.isInTikTok(d.id);
                        return GestureDetector(
                          onTap: () {
                            if (!selected && store.tiktokPicks.length >= 10) return;
                            store.toggleTikTokPick(d);
                            setS(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: selected ? C.s2 : C.bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: selected ? C.pk : C.line, width: selected ? 1.1 : 0.8),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(7),
                                  child: SizedBox(width: 40, height: 58, child: Poster(d, cacheWidth: 140)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        store.ruTitle(d),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: C.tx, fontWeight: FontWeight.w700, fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${d.year ?? ""}${d.rating != null ? " · ★ ${d.rating!.toStringAsFixed(1)}" : ""}',
                                        style: const TextStyle(color: C.tx2, fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  selected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                                  color: selected ? C.pk : C.tx2,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    searchCtl.dispose();
  }

  Widget _buildOneSheetCanvas(List<(TikTokPickItem, Drama)> picks, _CardTheme th) {
    final compact = picks.length > 6;
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [th.bgTop, th.bgBottom],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(2)),
                ),
                Expanded(
                  child: Text(
                    store.tiktokTitle.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: C.tx,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: th.cardBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: th.accent.withOpacity(0.5)),
                  ),
                  child: Text(
                    'ТОП-${picks.length}',
                    style: TextStyle(color: th.accent, fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < picks.length; i++)
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.only(bottom: i == picks.length - 1 ? 0 : (compact ? 4 : 6)),
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: compact ? 3 : 5),
                        decoration: BoxDecoration(
                          color: th.cardBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: i == 0 ? th.accent.withOpacity(0.65) : th.border, width: 0.8),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                '#${i + 1}',
                                style: TextStyle(
                                  color: i < 3 ? th.accent : C.tx2,
                                  fontSize: compact ? 11 : 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: AspectRatio(
                                aspectRatio: 2 / 3,
                                child: Poster(picks[i].$2, cacheWidth: 180),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    store.ruTitle(picks[i].$2),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: C.tx,
                                      fontSize: compact ? 11 : 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (!compact && picks[i].$1.note.isNotEmpty)
                                    Text(
                                      picks[i].$1.note,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: C.tx2, fontSize: 9.5),
                                    )
                                  else
                                    Text(
                                      '${picks[i].$2.year ?? ""}${picks[i].$2.genres.isNotEmpty ? " · ${ruGenre(picks[i].$2.genres.first)}" : ""}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: C.tx2, fontSize: 9.5),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: th.accent.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: th.accent.withOpacity(0.55), width: 0.7),
                              ),
                              child: Text(
                                '${picks[i].$1.rating.toStringAsFixed(1)}/10',
                                style: TextStyle(
                                  color: th.accent,
                                  fontSize: compact ? 10.5 : 11.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ДОРАМА ПУЛЬС',
                  style: TextStyle(color: C.tx2.withOpacity(0.75), fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                ),
                Text(
                  'МОИ ОЦЕНКИ · 0–10',
                  style: TextStyle(color: th.accent.withOpacity(0.85), fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleSlideCanvas((TikTokPickItem, Drama) item, int rank, int total, _CardTheme th) {
    final pick = item.$1;
    final d = item.$2;
    final genreStr = d.genres.take(3).map(ruGenre).join(' · ');
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [th.bgTop, th.bgBottom],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: th.accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'МЕСТО #$rank ИЗ $total',
                    style: const TextStyle(color: C.onPk, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  ),
                ),
                Text(
                  store.tiktokTitle.toUpperCase(),
                  style: const TextStyle(color: C.tx2, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: th.accent.withOpacity(0.55), width: 1.2),
                  boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 8))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: AspectRatio(aspectRatio: 2 / 3, child: Poster(d, cacheWidth: 720)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              store.ruTitle(d),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: C.tx, fontSize: 20, fontWeight: FontWeight.w900, height: 1.15),
            ),
            const SizedBox(height: 5),
            Text(
              '${d.year ?? ""}${genreStr.isNotEmpty ? " · $genreStr" : ""}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: C.tx2, fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: th.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: th.accent, width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: th.accent, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    '${pick.rating.toStringAsFixed(1)} / 10',
                    style: TextStyle(color: th.accent, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            if (pick.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '«${pick.note}»',
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: C.tx, fontSize: 12.5, fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'ДОРАМА ПУЛЬС',
              style: TextStyle(color: C.tx2.withOpacity(0.7), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final picks = _resolvedPicks();
        final th = _kThemes[_themeIdx];
        if (_currentSlide >= picks.length && picks.isNotEmpty) {
          _currentSlide = picks.length - 1;
        }
        final exportIdx = picks.isEmpty ? 0 : _exportSingleIdx.clamp(0, picks.length - 1);

        return Scaffold(
          backgroundColor: C.bg,
          appBar: AppBar(
            backgroundColor: C.bg,
            elevation: 0,
            title: Text(
              'ТОП-10 для TikTok (${picks.length}/10)',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.tx),
            ),
            actions: [
              if (picks.isNotEmpty)
                IconButton(
                  tooltip: 'Очистить список',
                  onPressed: _saving ? null : store.clearTikTokPicks,
                  icon: const Icon(Icons.delete_outline_rounded, color: C.tx2),
                ),
            ],
          ),
          body: Stack(
            children: [
              if (picks.isNotEmpty)
                Positioned(
                  left: -2000,
                  top: 0,
                  width: 360,
                  child: RepaintBoundary(
                    key: _singleExportKey,
                    child: _buildSingleSlideCanvas(picks[exportIdx], exportIdx + 1, picks.length, th),
                  ),
                ),
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  TextField(
                    controller: _titleCtl,
                    onChanged: (v) {
                      store.setTikTokTitle(v, notify: false);
                      setState(() {});
                    },
                    style: const TextStyle(color: C.tx, fontSize: 14, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      labelText: 'Заголовок на картинке',
                      labelStyle: const TextStyle(color: C.tx2, fontSize: 12.5),
                      filled: true,
                      fillColor: C.s1,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: C.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: C.line),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < _kThemes.length; i++)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _themeIdx = i),
                            child: Container(
                              margin: EdgeInsets.only(right: i == _kThemes.length - 1 ? 0 : 8),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _themeIdx == i ? _kThemes[i].accent.withOpacity(0.16) : C.s1,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _themeIdx == i ? _kThemes[i].accent : C.line,
                                  width: _themeIdx == i ? 1.1 : 0.8,
                                ),
                              ),
                              child: Text(
                                _kThemes[i].name,
                                style: TextStyle(
                                  color: _themeIdx == i ? _kThemes[i].accent : C.tx2,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: picks.length >= 10 ? null : _openAddDramaSheet,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(
                        picks.length >= 10 ? 'Достигнут лимит (10 из 10)' : 'Добавить дораму (${picks.length}/10)',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: C.pk,
                        side: BorderSide(color: picks.length >= 10 ? C.line : C.pk),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (picks.isEmpty)
                    const EmptyBox(
                      Icons.auto_awesome_mosaic_rounded,
                      'Соберите свой ТОП-10',
                      'Выберите до 10 любимых дорам, поставьте им оценки от 0 до 10 и сохраните готовую карточку 9:16 в галерею для TikTok.',
                    )
                  else ...[
                    for (var i = 0; i < picks.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: C.s1,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: C.line),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  '#${i + 1}',
                                  style: const TextStyle(color: C.pk, fontWeight: FontWeight.w900, fontSize: 14),
                                ),
                                const SizedBox(width: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(7),
                                  child: SizedBox(width: 38, height: 54, child: Poster(picks[i].$2, cacheWidth: 140)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        store.ruTitle(picks[i].$2),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: C.tx, fontWeight: FontWeight.w800, fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Ваша оценка: ${picks[i].$1.rating.toStringAsFixed(1)} / 10',
                                        style: const TextStyle(color: C.pk, fontWeight: FontWeight.w700, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                if (i > 0)
                                  IconButton(
                                    onPressed: () => store.reorderTikTokPick(i, i - 1),
                                    icon: const Icon(Icons.keyboard_arrow_up_rounded, color: C.tx2, size: 20),
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    padding: EdgeInsets.zero,
                                  ),
                                if (i < picks.length - 1)
                                  IconButton(
                                    onPressed: () => store.reorderTikTokPick(i, i + 2),
                                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: C.tx2, size: 20),
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    padding: EdgeInsets.zero,
                                  ),
                                IconButton(
                                  onPressed: () => store.toggleTikTokPick(picks[i].$2),
                                  icon: const Icon(Icons.close_rounded, color: C.rd, size: 19),
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: C.pk,
                                inactiveTrackColor: C.s2,
                                thumbColor: C.pk,
                                trackHeight: 3.5,
                              ),
                              child: Slider(
                                value: picks[i].$1.rating,
                                min: 0.0,
                                max: 10.0,
                                divisions: 20,
                                label: '${picks[i].$1.rating.toStringAsFixed(1)} / 10',
                                onChanged: (v) {
                                  store.setTikTokRating(picks[i].$2.id, v, commit: false);
                                  setState(() {});
                                },
                                onChangeEnd: (v) => store.setTikTokRating(picks[i].$2.id, v, commit: true),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: C.s1,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: C.line),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _previewMode = 0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _previewMode == 0 ? C.pk : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Общий лист (1 фото)',
                                  style: TextStyle(
                                    color: _previewMode == 0 ? C.onPk : C.tx2,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _previewMode = 1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _previewMode == 1 ? C.pk : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'По одной (${picks.length} фото)',
                                  style: TextStyle(
                                    color: _previewMode == 1 ? C.onPk : C.tx2,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_previewMode == 0)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: RepaintBoundary(
                          key: _sheetKey,
                          child: _buildOneSheetCanvas(picks, th),
                        ),
                      )
                    else
                      Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 9 / 16,
                            child: PageView.builder(
                              controller: _pageCtl,
                              itemCount: picks.length,
                              onPageChanged: (idx) => setState(() => _currentSlide = idx),
                              itemBuilder: (_, i) => ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: _buildSingleSlideCanvas(picks[i], i + 1, picks.length, th),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Слайд ${_currentSlide + 1} из ${picks.length} · листайте вправо/влево',
                            style: const TextStyle(color: C.tx2, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    if (_saving)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.pk)),
                            const SizedBox(width: 10),
                            Text(_saveProgress, style: const TextStyle(color: C.pk, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveAllAsOneSheet,
                        icon: const Icon(Icons.photo_library_rounded, size: 20),
                        label: const Text(
                          'Сохранить всё одним листом в Галерею',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: C.pk,
                          foregroundColor: C.onPk,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: _saving ? null : _saveEachIndividually,
                              icon: const Icon(Icons.collections_rounded, size: 18),
                              label: Text(
                                'Все по одной (${picks.length})',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: C.tx,
                                side: const BorderSide(color: C.line),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ),
                        if (_previewMode == 1) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: OutlinedButton.icon(
                                onPressed: _saving ? null : _saveCurrentSlideOnly,
                                icon: const Icon(Icons.download_rounded, size: 18),
                                label: Text(
                                  'Только #${_currentSlide + 1}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: C.pk,
                                  side: const BorderSide(color: Color(0x66E2B45A)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
