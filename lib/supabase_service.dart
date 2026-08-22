import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fonction de recherche multi-secteurs robuste et stable
  Future<List<Map<String, dynamic>>> rechercherAnnonces(String motCle) async {
    if (motCle.trim().isEmpty) return [];

    final String query = '%$motCle%';

    try {
      // 1. On lance la recherche standard sur le titre (très stable)
      final response = await _supabase
          .from('annonces')
          .select('''
            *,
            categories(nom), 
            details_voitures(*),
            details_immobilier(*),
            details_informatique(*)
          ''')
          .ilike('titre', query);

      final rawResults = List<Map<String, dynamic>>.from(response);
      List<Map<String, dynamic>> resultatsNettoyes = [];

      // 2. Traitement et nettoyage des résultats
      for (var item in rawResults) {
        Map<String, dynamic> cleanItem = Map<String, dynamic>.from(item);

        Map<String, dynamic>? specs;

        Map<String, dynamic>? extraireSpecs(dynamic details) {
          if (details == null) return null;
          if (details is List && details.isNotEmpty) {
            return Map<String, dynamic>.from(details[0]);
          } else if (details is Map) {
            return Map<String, dynamic>.from(details);
          }
          return null;
        }

        specs =
            extraireSpecs(cleanItem['details_voitures']) ??
            extraireSpecs(cleanItem['details_immobilier']) ??
            extraireSpecs(cleanItem['details_informatique']);

        cleanItem['details_specifiques'] = specs;

        // Nettoyage des clés brutes
        cleanItem.remove('details_voitures');
        cleanItem.remove('details_immobilier');
        cleanItem.remove('details_informatique');

        resultatsNettoyes.add(cleanItem);
      }

      return resultatsNettoyes;
    } catch (e) {
      // ignore: avoid_print
      print("Erreur lors de la recherche Supabase : $e");
      return [];
    }
  }
}
