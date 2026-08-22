import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../screens/annonce_detail_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart'; // 👈 1. IMPORT DU SHIMMER

class AnnonceCard extends StatelessWidget {
  final Map<String, dynamic> annonce;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap; // 1. AJOUTE CETTE LIGNE

  const AnnonceCard({
    super.key,
    required this.annonce,
    required this.onTap,
    required this.onFavoriteTap, // 2. AJOUTE CETTE LIGNE
  });

  @override
  Widget build(BuildContext context) {
    // 1. CALCULS ET EXTRACTIONS DE VARIABLES (Tout en haut)
    final String titre = annonce['titre'] ?? 'Sans titre';
    final int prixNum = (annonce['prix'] as num?)?.toInt() ?? 0;
    // 👇 AJOUTE CETTE LIGNE (on passe tout en minuscules pour simplifier les comparaisons)
    final String statut = (annonce['statut'] as String? ?? 'disponible')
        .toLowerCase();

    // Formatage du prix simple et propre avec interpolation pour éviter les warnings
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final String prixFormateSansUnite = prixNum.toString().replaceAllMapped(
      reg,
      (Match match) => '${match[1]} ',
    );
    final String prixFormate = "$prixFormateSansUnite FCFA";

    // Récupération sécurisée du tableau d'images depuis Supabase
    final List<dynamic>? listeImages = annonce['images'] as List<dynamic>?;
    final String? premiereImageUrl =
        (listeImages != null && listeImages.isNotEmpty)
        ? listeImages.first as String?
        : null;

    // 2. CONSTRUCTION DE L'INTERFACE GRAPHIQUE
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: statut == 'vendu'
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AnnonceDetailScreen(annonce: annonce),
                  ),
                );
              },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- ZONE IMAGE ---
            Stack(
              children: [
                Container(
                  height: 220,
                  width: double.infinity,
                  color: Colors.grey.shade100,
                  child: premiereImageUrl != null && premiereImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: premiereImageUrl,
                          fit: BoxFit.cover,
                          fadeInDuration: const Duration(milliseconds: 300),
                          placeholder: (context, url) => Shimmer.fromColors(
                            baseColor: Colors.grey.shade300,
                            highlightColor: Colors.grey.shade100,
                            child: Container(
                              color: Colors.white,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade200,
                            child: const Icon(
                              Icons.broken_image_rounded,
                              size: 40,
                              color: AppColors.grisAcier,
                            ),
                          ),
                        )
                      : const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_rounded,
                                size: 50,
                                color: AppColors.grisAcier,
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Aucune photo",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.grisAcier,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),

                // Badge Certifié Expert
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.vertConfiance,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Certifié Expert',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      constraints:
                          const BoxConstraints(), // Réduit l'espace interne par défaut
                      padding: const EdgeInsets.all(8),
                      icon: Icon(
                        annonce['isFavori'] == true
                            ? Icons
                                  .favorite_rounded // Cœur plein si vrai
                            : Icons
                                  .favorite_border_rounded, // Cœur vide si faux ou null
                        color: annonce['isFavori'] == true
                            ? Colors
                                  .red // Rouge si favori
                            : Colors
                                  .redAccent, // Rouge accent (ou gris) si pas favori
                        size: 20,
                      ),
                      onPressed:
                          (onFavoriteTap), // 3. UTILISE LE CALLBACK PASSÉ EN PARAMÈTRE
                    ),
                  ),
                ),
              ],
            ),

            // --- ZONE TEXTE ---
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.bleuNuit,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    prixFormate,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.orangeEnergie,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildFeatureChip('Vérifié'),
                      const SizedBox(width: 8),
                      // 👇 BLOC MODIFIÉ POUR LE STATUT DYNAMIQUE
                      _buildFeatureChip(
                        statut == 'vendu' ? 'Vendu' : 'Disponible',
                        textColor: statut == 'vendu'
                            ? Colors.white
                            : Colors.black.withValues(alpha: 0.5),
                        backgroundColor: statut == 'vendu'
                            ? Colors.red.shade600
                            : const Color.fromARGB(255, 71, 240, 77),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureChip(
    String label, {
    Color? textColor,
    Color? backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: textColor != null ? FontWeight.bold : FontWeight.normal,
          color: textColor ?? Colors.black.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
