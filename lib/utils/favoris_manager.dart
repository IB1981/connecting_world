import 'package:shared_preferences/shared_preferences.dart';

class FavorisManager {
  static const String _keyFavoris = 'annonces_favorites';

  // 1. Récupérer la liste des IDs favoris depuis le téléphone
  static Future<List<String>> getFavoris() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    // Renvoie la liste stockée, ou une liste vide si rien n'existe encore
    return prefs.getStringList(_keyFavoris) ?? [];
  }

  // 2. Vérifier si une annonce spécifique est dans les favoris
  static Future<bool> estFavori(String idAnnonce) async {
    final List<String> favoris = await getFavoris();
    return favoris.contains(idAnnonce);
  }

  // 3. Ajouter ou Supprimer une annonce des favoris (Bascule)
  static Future<bool> basculerFavori(String idAnnonce) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> favoris = prefs.getStringList(_keyFavoris) ?? [];

    bool estMaintenantFavori;

    if (favoris.contains(idAnnonce)) {
      favoris.remove(idAnnonce); // Si elle y était, on la retire
      estMaintenantFavori = false;
    } else {
      favoris.add(idAnnonce); // Si elle n'y était pas, on l'ajoute
      estMaintenantFavori = true;
    }

    // On sauvegarde la nouvelle liste dans la mémoire du téléphone
    await prefs.setStringList(_keyFavoris, favoris);
    return estMaintenantFavori;
  }
}
