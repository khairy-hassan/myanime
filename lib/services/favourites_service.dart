import '../core/local_storage.dart';
import 'auth_service.dart';

/// The favourite anime IDs of the logged-in user.
///
/// We save the ID, not the name: the ID is unique and never changes, and it
/// is exactly what GET /anime?filter[id]=1,5,11 needs. Titles can repeat,
/// change, or be translated.
class FavouritesService {
  FavouritesService._();

  static String? get _key {
    final user = AuthService.currentUser;
    return user == null ? null : 'favourites_$user';
  }

  static List<String> getIds() {
    final key = _key;
    if (key == null) return [];
    return LocalStorage.prefs.getStringList(key) ?? [];
  }

  static bool isFavourite(String id) => getIds().contains(id);

  static Future<void> add(String id) async {
    final key = _key;
    if (key == null) return;
    final ids = getIds();
    if (ids.contains(id)) return;
    ids.insert(0, id); // newest first
    await LocalStorage.prefs.setStringList(key, ids);
  }

  static Future<void> remove(String id) async {
    final key = _key;
    if (key == null) return;
    final ids = getIds()..remove(id);
    await LocalStorage.prefs.setStringList(key, ids);
  }

  /// Returns true if the anime is a favourite after the toggle.
  static Future<bool> toggle(String id) async {
    if (isFavourite(id)) {
      await remove(id);
      return false;
    }
    await add(id);
    return true;
  }
}
