import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'models.dart';

SupabaseClient get db => Supabase.instance.client;

class Repo {
  static Future<List<Media>> media(String kind,
      {int limit = 500, bool newest = false}) async {
    final q = db.from('media').select().eq('kind', kind);
    final r = newest
        ? await q.order('created_at', ascending: false).limit(limit)
        : await q.order('sort').order('title').limit(limit);
    return r.map((e) => Media.fromJson(e)).toList();
  }

  static Future<List<Media>> search(String text) async {
    final s = text.replaceAll(RegExp(r'[%,()]'), ' ').trim();
    final r = await db.from('media').select().ilike('title', '%$s%').limit(80);
    return r.map((e) => Media.fromJson(e)).toList();
  }

  static Future<List<Media>> byIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final r = await db.from('media').select().inFilter('id', ids);
    return r.map((e) => Media.fromJson(e)).toList();
  }

  static Future<List<Episode>> episodes(String seriesId) async {
    final r = await db
        .from('episodes')
        .select()
        .eq('series_id', seriesId)
        .order('season')
        .order('episode');
    return r.map((e) => Episode.fromJson(e)).toList();
  }

  static Future<List<Game>> games(
      {DateTime? from, DateTime? to, String? status}) async {
    var q = db.from('matches').select();
    if (status != null) q = q.eq('status', status);
    if (from != null) q = q.gte('kickoff', from.toUtc().toIso8601String());
    if (to != null) q = q.lt('kickoff', to.toUtc().toIso8601String());
    final r = await q.order('kickoff').limit(300);
    return r.map((e) => Game.fromJson(e)).toList();
  }
}

class Favs extends ChangeNotifier {
  static final Favs i = Favs();
  final Set<String> ids = {};

  Future<void> load() async {
    ids
      ..clear()
      ..addAll(Cfg.prefs.getStringList('favs') ?? const []);
  }

  bool has(String id) => ids.contains(id);

  Future<void> toggle(String id) async {
    if (!ids.remove(id)) ids.add(id);
    notifyListeners();
    await Cfg.prefs.setStringList('favs', ids.toList());
  }
}
