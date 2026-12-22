import 'package:flutter/material.dart';
import 'actor_page.dart';
import 'detail_page.dart';
import 'models.dart';
import 'store.dart';
import 'ui_common.dart';

class DramaCard extends StatelessWidget {
  final Drama d;
  final String? roleBadge;
  const DramaCard(this.d, {this.roleBadge, super.key});

  void _quickToggleList(BuildContext context) {
    final cur = store.listOf[d.id];
    if (cur == 'done') {
      store.setList(d, 'watch');
    } else if (cur == 'watch') {
      store.setList(d, 'done');
    } else if (cur == 'plan') {
      store.setList(d, 'watch');
    } else {
      store.setList(d, 'done');
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = store.listOf[d.id];
    final r = store.rate[d.id];
    final dispRate = r != null ? '$r' : (d.rating != null ? d.rating!.toStringAsFixed(1) : null);
    final dub = store.dubOf[d.id];
    final soon = d.date.isNotEmpty && d.date.compareTo(todayIso()) > 0;
    final epTot = store.totals[d.id];
    final epPart = (epTot != null && epTot > 0 && epTot <= 120) ? ' · $epTot сер.' : '';
    final baseSub = soon ? 'Премьера: ${fmtDate(d.date)}' : '${d.year ?? 2026} · ${d.network.isNotEmpty ? d.network : "Корея"}$epPart';
    final sub = (roleBadge != null && roleBadge!.trim().isNotEmpty) ? roleBadge!.trim() : baseSub;
    final inList = st != null;
    final seasonCount = store.seasonCountOf(d);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openDrama(context, d),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 2 / 3,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line, width: 0.7),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13.3),
              child: Stack(fit: StackFit.expand, children: [
                Poster(d, cacheWidth: 360),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 76,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, C.bg.withOpacity(0.86)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 7,
                  left: 7,
                  right: 40,
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      if (seasonCount > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: const Color(0xDE161922),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0x88E2B45A), width: 0.7),
                          ),
                          child: Text(
                            '$seasonCount сез.',
                            style: const TextStyle(color: C.pk, fontSize: 10, fontWeight: FontWeight.w800),
                          ),
                        ),
                      EpisodeCountdownBadge(d, compact: true),
                    ],
                  ),
                ),
                Positioned(
                  top: 7,
                  right: 7,
                  child: GestureDetector(
                    onTap: () => _quickToggleList(context),
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: inList ? C.pk : const Color(0xCC12151C),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: inList ? C.pk : const Color(0x38FFFFFF),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        inList ? Icons.check_rounded : Icons.add_rounded,
                        size: 16,
                        color: inList ? C.onPk : C.tx,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 7,
                  right: 7,
                  bottom: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (dispRate != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xE612151C),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: const Color(0x2EFFFFFF), width: 0.6),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.star_rounded, size: 12.5, color: C.gd),
                                const SizedBox(width: 3),
                                Text(
                                  dispRate,
                                  style: const TextStyle(color: C.tx, fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                              ]),
                            ),
                          if (st != null) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xE612151C),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: const Color(0x2EFFFFFF), width: 0.6),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(
                                  st == 'done'
                                      ? Icons.check_circle_rounded
                                      : (st == 'watch'
                                          ? Icons.play_circle_fill_rounded
                                          : (st == 'plan' ? Icons.bookmark_rounded : Icons.block_rounded)),
                                  size: 12.5,
                                  color: st == 'drop' ? C.rd : (st == 'done' ? C.ok : (st == 'plan' ? C.pk : C.jd)),
                                ),
                                if (st == 'watch' && (store.prog[d.id] ?? 0) > 0) ...[
                                  const SizedBox(width: 3),
                                  Text(
                                    '${store.prog[d.id]}',
                                    style: const TextStyle(color: C.jd, fontSize: 10.5, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ]),
                            ),
                          ],
                        ],
                      ),
                      if (dub != null && dub.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        DubBadge(dub, small: true),
                      ],
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          store.ruTitle(d),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.2, color: C.tx, height: 1.22),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: (roleBadge != null && roleBadge!.trim().isNotEmpty) ? C.pk : C.tx2,
            fontWeight: (roleBadge != null && roleBadge!.trim().isNotEmpty) ? FontWeight.w600 : FontWeight.w500,
            fontSize: 11.2,
          ),
        ),
      ]),
    );
  }
}

class ActorGridCard extends StatelessWidget {
  final Actor actor;
  const ActorGridCard(this.actor, {super.key});

  @override
  Widget build(BuildContext context) {
    final photo = store.actorPhotoOf(actor.name, actor.photo);
    if (photo.isEmpty) store.ensureActorPhoto(actor.name);
    final ru = store.ruActor(actor.name);
    final fav = store.isFavActor(actor.name);
    final bio = store.actorBioOf(actor.name);
    final drCount = store.dramasForActorKey(actor.name).length;
    final sub = bio != null
        ? '${bio.roleLabel} · ${bio.totalDramas} проектов'
        : (drCount > 0 ? 'Дорам в базе: $drCount' : (actor.role.isNotEmpty ? actor.role : 'Актёр K-Drama'));
    final ph = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [C.s2, C.s1], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.person_rounded, size: 40, color: C.tx2),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActorPage(actor: actor))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line, width: 0.7),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13.3),
              child: Stack(fit: StackFit.expand, children: [
                photo.isEmpty ? ph : CachedPic(photo, placeholder: ph, fit: BoxFit.cover, alignment: Alignment.topCenter, memCacheWidth: 360),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 52,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, C.bg.withOpacity(0.8)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 7,
                  right: 7,
                  child: GestureDetector(
                    onTap: () => store.toggleFavActor(actor.name),
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xCC12151C),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: fav ? C.pk : const Color(0x38FFFFFF)),
                      ),
                      child: Icon(
                        fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: 15,
                        color: fav ? C.pk : C.tx,
                      ),
                    ),
                  ),
                ),
                if (bio != null && bio.nativeName.isNotEmpty)
                  Positioned(
                    left: 7,
                    bottom: 7,
                    right: 7,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xE612151C),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          bio.nativeName.split('·').first.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: C.gd, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          ru,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: C.tx),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: C.tx2, fontSize: 11.2),
        ),
      ]),
    );
  }
}

class PosterRail extends StatelessWidget {
  final List<Drama> list;
  const PosterRail(this.list, {super.key});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132 * 1.5 + 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => SizedBox(width: 132, child: DramaCard(list[i])),
      ),
    );
  }
}

class LiveCard extends StatelessWidget {
  final LiveItem it;
  final double width;
  const LiveCard(this.it, {this.width = 300, super.key});
  @override
  Widget build(BuildContext context) {
    final d = it.drama;
    final st = store.listOf[d.id];
    final dub = store.dubOf[d.id] ?? 'SoftBox';
    final tot = store.totals[d.id];
    final epNum = it.number ?? 1;
    final isPremiere = epNum == 1;
    final isFinale = tot != null && tot > 1 && epNum == tot;
    final castPreview = store.castOf(d).take(2).map(store.ruActor).join(', ');

    return GestureDetector(
      onTap: () => openDrama(context, d),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: C.s1,
          border: Border.all(
            color: isPremiere ? const Color(0x66E2B45A) : (st == 'watch' ? const Color(0x665FA8D3) : C.line),
            width: 0.9,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Stack(
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(width: 66, height: 96, child: Poster(d, cacheWidth: 180))),
              if (isPremiere || isFinale)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: C.pk,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      isPremiere ? 'ПРЕМЬЕРА' : 'ФИНАЛ',
                      style: const TextStyle(color: C.onPk, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.3),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (d.network.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: C.bg,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: C.line),
                        ),
                        child: Text(
                          d.network,
                          style: const TextStyle(color: C.tx2, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    if (d.rating != null) ...[
                      const Icon(Icons.star_rounded, size: 12.5, color: C.gd),
                      const SizedBox(width: 2),
                      Text(
                        d.rating!.toStringAsFixed(1),
                        style: const TextStyle(color: C.tx, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                    const Spacer(),
                    if (it.time.isNotEmpty)
                      Text(
                        '${it.time} KST',
                        style: const TextStyle(color: C.tx2, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  store.ruTitle(d),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: C.tx),
                ),
                if (castPreview.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    castPreview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: C.tx2, fontSize: 11.5),
                  ),
                ],
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.play_circle_outline_rounded, size: 15, color: C.jd),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Серия $epNum${tot != null && tot > 0 ? " из $tot" : ""} · $dub',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: C.jd, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          if (store.showWatchBtn)
            IconButton(
              tooltip: 'Смотреть серию $epNum',
              onPressed: () => showWatchOptionsSheet(context, d, epNum: epNum),
              icon: const Icon(Icons.play_arrow_rounded, color: C.pk, size: 22),
              style: IconButton.styleFrom(
                backgroundColor: C.bg,
                side: const BorderSide(color: C.line),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ]),
      ),
    );
  }
}

class WatchCard extends StatelessWidget {
  final Drama d;
  const WatchCard(this.d, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = store.prog[d.id] ?? 0;
    final t = store.totals[d.id];
    final fresh = store.newEps(d);
    final dub = store.dubOf[d.id];
    final canAdd = t == null || p < t;
    return GestureDetector(
      onTap: () => openDrama(context, d),
      child: Container(
        width: 296,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: C.s1,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(width: 62, height: 90, child: Poster(d, cacheWidth: 180))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.ruTitle(d),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: C.tx),
                ),
                const SizedBox(height: 4),
                Text(
                  t != null ? 'Серия $p из $t' : 'Серия $p',
                  style: const TextStyle(color: C.jd, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                if (dub != null && dub.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Озвучка: $dub',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: C.pk, fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (fresh > 0)
                  Text('Новых серий: $fresh', style: const TextStyle(color: C.gd, fontSize: 11.5, fontWeight: FontWeight.w700))
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: EpisodeCountdownBadge(d, compact: true),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: canAdd ? () => store.setProg(d, p + 1) : null,
            icon: const Icon(Icons.add_circle_rounded, color: C.pk, size: 28),
          ),
        ]),
      ),
    );
  }
}
