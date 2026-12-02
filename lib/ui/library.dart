import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/repo.dart';
import 'player.dart';
import 'widgets.dart';

void openMedia(BuildContext context, Media m) {
  if (m.kind == 'series') {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => SeriesPage(series: m)));
    return;
  }
  final u = m.url;
  if (u == null) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد رابط بث لهذا العنصر')));
    return;
  }
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => PlayerPage(title: m.title, url: u)));
}

SliverGridDelegate gridFor(String kind) {
  switch (kind) {
    case 'channel':
      return const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 140,
          childAspectRatio: 0.95,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10);
    case 'show':
      return const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          childAspectRatio: 1.15,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10);
    default:
      return const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 150,
          childAspectRatio: 0.62,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10);
  }
}

Widget mediaGrid(BuildContext context, List<Media> items) => GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      gridDelegate: gridFor('movie'),
      itemCount: items.length,
      itemBuilder: (c, i) => MediaCard(
          m: items[i],
          logo: items[i].kind == 'channel',
          onTap: () => openMedia(c, items[i])),
    );

class ChannelsPage extends StatelessWidget {
  const ChannelsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('القنوات المباشرة')),
        body: const Browse(kind: 'channel'),
      );
}

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('المكتبة'),
            bottom: const TabBar(tabs: [
              Tab(text: 'أفلام'),
              Tab(text: 'مسلسلات'),
              Tab(text: 'ترفيه'),
            ]),
          ),
          body: const TabBarView(children: [
            Browse(kind: 'movie'),
            Browse(kind: 'series'),
            Browse(kind: 'show'),
          ]),
        ),
      );
}

class Browse extends StatelessWidget {
  final String kind;
  const Browse({super.key, required this.kind});
  @override
  Widget build(BuildContext context) => FutureView<List<Media>>(
        load: () => Repo.media(kind),
        builder: (c, list) => list.isEmpty
            ? const EmptyBox('لا يوجد محتوى بعد. أضفه من لوحة التحكم.')
            : _BrowseBody(kind: kind, list: list),
      );
}

class _BrowseBody extends StatefulWidget {
  final String kind;
  final List<Media> list;
  const _BrowseBody({required this.kind, required this.list});
  @override
  State<_BrowseBody> createState() => _BrowseBodyState();
}

class _BrowseBodyState extends State<_BrowseBody> {
  String q = '';
  String? cat, country;

  Widget _chips(List<String> values, String? sel, ValueChanged<String?> on) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
            child: ChoiceChip(
                label: const Text('الكل'),
                selected: sel == null,
                onSelected: (_) => on(null)),
          ),
          for (final v in values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
              child: ChoiceChip(
                  label: Text(v),
                  selected: sel == v,
                  onSelected: (_) => on(sel == v ? null : v)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    final cats = list.map((e) => e.category).whereType<String>().toSet().toList()
      ..sort();
    final countries = list.map((e) => e.country).whereType<String>().toSet().toList()
      ..sort();
    final items = list
        .where((m) =>
            (cat == null || m.category == cat) &&
            (country == null || m.country == country) &&
            (q.isEmpty || m.title.toLowerCase().contains(q.toLowerCase())))
        .toList();
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              onChanged: (v) => setState(() => q = v.trim()),
              decoration: InputDecoration(
                hintText: 'بحث سريع...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
        ),
        if (cats.isNotEmpty)
          SliverToBoxAdapter(
              child: _chips(cats, cat, (v) => setState(() => cat = v))),
        if (widget.kind == 'channel' && countries.isNotEmpty)
          SliverToBoxAdapter(
              child:
                  _chips(countries, country, (v) => setState(() => country = v))),
        if (items.isEmpty)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('لا توجد نتائج')))
        else
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: gridFor(widget.kind),
              delegate: SliverChildBuilderDelegate(
                (c, i) => MediaCard(
                    m: items[i],
                    logo: widget.kind == 'channel',
                    onTap: () => openMedia(c, items[i])),
                childCount: items.length,
              ),
            ),
          ),
      ],
    );
  }
}

class SeriesPage extends StatefulWidget {
  final Media series;
  const SeriesPage({super.key, required this.series});
  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  int? season;

  @override
  Widget build(BuildContext context) {
    final s = widget.series;
    return Scaffold(
      appBar: AppBar(title: Text(s.title), actions: [
        ListenableBuilder(
          listenable: Favs.i,
          builder: (_, __) => IconButton(
            onPressed: () => Favs.i.toggle(s.id),
            icon: Icon(Favs.i.has(s.id) ? Icons.favorite : Icons.favorite_border,
                color: Favs.i.has(s.id) ? Colors.redAccent : null),
          ),
        ),
      ]),
      body: FutureView<List<Episode>>(
        load: () => Repo.episodes(s.id),
        builder: (c, eps) {
          final seasons = eps.map((e) => e.season).toSet().toList()..sort();
          final cur = season ?? (seasons.isEmpty ? 1 : seasons.first);
          final list = eps.where((e) => e.season == cur).toList();
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                        width: 90, height: 130, child: netImage(s.image)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                          [s.category, s.year?.toString()]
                              .whereType<String>()
                              .join(' • '),
                          style: const TextStyle(color: Colors.white60)),
                      const SizedBox(height: 6),
                      Text(s.description ?? '',
                          maxLines: 6, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                ]),
              ),
              if (seasons.length > 1)
                SizedBox(
                  height: 46,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      for (final n in seasons)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                          child: ChoiceChip(
                              label: Text('الموسم $n'),
                              selected: n == cur,
                              onSelected: (_) => setState(() => season = n)),
                        ),
                    ],
                  ),
                ),
              if (eps.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: Text('لا توجد حلقات بعد'))),
              for (final e in list)
                ListTile(
                  leading: CircleAvatar(child: Text('${e.episode}')),
                  title: Text(e.title ?? 'الحلقة ${e.episode}'),
                  trailing: const Icon(Icons.play_arrow),
                  onTap: () {
                    final u = e.url;
                    if (u == null) return;
                    Navigator.push(
                        c,
                        MaterialPageRoute(
                            builder: (_) => PlayerPage(
                                title: '${s.title} - الحلقة ${e.episode}',
                                url: u)));
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
