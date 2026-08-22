/*import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // <--- AJOUT POUR SUPABASE
import '../constants/colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../utils/favoris_manager.dart';
import 'package:cinetpay/cinetpay.dart';
import 'package:shimmer/shimmer.dart';

class AnnonceDetailScreen extends StatefulWidget {
  final Map<String, dynamic> annonce;

  const AnnonceDetailScreen({super.key, required this.annonce});

  @override
  State<AnnonceDetailScreen> createState() => _AnnonceDetailScreenState();
}

class _AnnonceDetailScreenState extends State<AnnonceDetailScreen> {
  // Contrôleur pour suivre la page actuelle du carrousel
  int _pageActuelle = 0;
  bool _isFavori = false;

  // --- NOUVELLES VARIABLES POUR LES DÉTAILS DE TABLES ---
  Map<String, dynamic>? _detailsSpecifiques;
  bool _isLoadingDetails = true;

  @override
  void initState() {
    super.initState();
    _verifierStatutFavori();
    _chargerDetailsSpecifiques(); // <--- Lancement du chargement Supabase
  }

  // Récupère les données de la table de détails correspondante
  Future<void> _chargerDetailsSpecifiques() async {
    debugPrint("=== DEBUG RADAR START ===");
    final String annonceId = widget.annonce['id'].toString();

    // On récupère le categorie_id (on gère au cas où c'est un int ou un String)
    final int categorieId =
        int.tryParse(widget.annonce['categorie_id']?.toString() ?? '') ?? 0;

    // Option de secours : si jamais on veut aussi analyser le titre
    final String titre = (widget.annonce['titre'] ?? '').toLowerCase();

    String tableCible = '';

    // --- CARTOGRAPHIE PAR ID DE CATÉGORIE ---
    // Ajustez les numéros (1, 2, 3, 4) selon vos vrais IDs Supabase !
    if (categorieId == 1 ||
        titre.contains('voiture') ||
        titre.contains('auto')) {
      tableCible = 'details_voitures';
    } else if (categorieId == 2 || titre.contains('terrain')) {
      tableCible = 'details_immobilier';
    } else if (categorieId == 3 ||
        titre.contains('maison') ||
        titre.contains('villa')) {
      tableCible = 'details_immobilier';
    } else if (categorieId == 4 ||
        titre.contains('ordinateur') ||
        titre.contains('pc')) {
      tableCible = 'details_informatique';
    }

    debugPrint(
      "ID Catégorie déduite : $categorieId -> Table ciblée : '$tableCible'",
    );

    if (tableCible.isNotEmpty) {
      try {
        final data = await Supabase.instance.client
            .from(tableCible)
            .select()
            .eq('annonce_id', annonceId)
            .maybeSingle();

        debugPrint("DONNÉES REÇUES DE SUPABASE : $data");

        if (mounted) {
          setState(() {
            _detailsSpecifiques = data;
            _isLoadingDetails = false;
          });
        }
      } catch (e) {
        debugPrint("ERREUR DIRECTE SUPABASE ($tableCible) : $e");
        if (mounted) {
          setState(() {
            _isLoadingDetails = false;
          });
        }
      }
    } else {
      debugPrint(
        "⚠️ ATTENTION : Aucune table ciblée pour la catégorie $categorieId.",
      );
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
        });
      }
    }
    debugPrint("=== DEBUG RADAR END ===");
  }

  // Vérifie au chargement si l'annonce est dans les favoris
  Future<void> _verifierStatutFavori() async {
    final String idAnnonce = widget.annonce['id'].toString();
    final bool favori = await FavorisManager.estFavori(idAnnonce);
    setState(() {
      _isFavori = favori;
    });
  }

  // Nouvelle fonction pour initier le paiement en ligne avec CinetPay
  void _initierPaiementEnLigne(Map<String, dynamic> annonce) {
    final int prix = (annonce['prix'] as num?)?.toInt() ?? 0;
    final String titre = annonce['titre'] ?? 'Article Informatique';
    final String annonceId = annonce['id'].toString();
    final String transactionId = "CW-${DateTime.now().millisecondsSinceEpoch}";

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text("Paiement Sécurisé"),
            backgroundColor: AppColors.bleuNuit,
            foregroundColor: Colors.white,
          ),
          body: CinetPayCheckout(
            // 1. Le titre de la page de paiement
            title: "Connecting World - Paiement",

            // 2. Les configurations d'accès à CinetPay
            configData: {
              'apikey':
                  'sk_test_ylmAk0KoRvGvgqyfSo4uAECJ', // Écrit tout en minuscules 'apikey'
              'site_id': 'VOTRE_SITE_ID', // Écrit 'site_id'
              'notify_url': 'https://mondomaine.com/notify',
            },

            // 3. Les informations financières du produit
            paymentData: {
              'amount': prix,
              'currency': 'XOF',
              'trans_id': transactionId, // Écrit 'trans_id'
              'description': 'Achat de : $titre',
              'channels':
                  'MOBILE_MONEY,CARD,WALLET', // Chaîne de texte séparée par des virgules
            },

            // 4. La fonction de capture de la réponse (exigée sous le nom waitResponse)
            waitResponse: (response) async {
              debugPrint("CinetPay Response: $response");

              // On vérifie le statut du paiement renvoyé par le SDK
              if (response['status'] == 'ACCEPTED' ||
                  response['status'] == 'SUCCESS') {
                // Sécurité Flutter : On vérifie si l'écran est toujours affiché avant d'utiliser 'context'
                if (!context.mounted) return;
                Navigator.pop(context);

                // Mise à jour de Supabase
                try {
                  await Supabase.instance.client
                      .from('annonces')
                      .update({'statut': 'vendu'})
                      .eq('id', annonceId);
                  debugPrint("Annonce marquée comme vendue !");
                } catch (e) {
                  debugPrint("Erreur mise à jour statut Supabase: $e");
                }

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "🎉 Paiement réussi ! Votre commande est validée.",
                    ),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
            },

            // Si le paiement est abandonné en cours de route
            onError: (error) {
              debugPrint("CinetPay Error: $error");
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Le paiement a échoué ou a été annulé."),
                  backgroundColor: Colors.red,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // Fonction déclenchée lors du clic sur le cœur
  Future<void> _actionClicFavori() async {
    final String idAnnonce = widget.annonce['id'].toString();
    final bool nouveauStatut = await FavorisManager.basculerFavori(idAnnonce);
    if (!mounted) return;
    setState(() {
      _isFavori = nouveauStatut;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nouveauStatut ? "Ajouté aux favoris" : "Retiré des favoris",
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String titre = widget.annonce['titre'] ?? 'Sans titre';
    final String description =
        widget.annonce['description'] ?? 'Aucune description fournie.';
    final String categories = widget.annonce['categories'] ?? '';
    final int prixNum = (widget.annonce['prix'] as num?)?.toInt() ?? 0;

    // Formatage du prix propre
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final String prixFormateSansUnite = prixNum.toString().replaceAllMapped(
      reg,
      (Match match) => '${match[1]} ',
    );
    final String prixFormate = "$prixFormateSansUnite FCFA";

    // Récupération sécurisée de la liste d'images depuis Supabase
    final List<dynamic> listeImages =
        widget.annonce['images'] as List<dynamic>? ?? [];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ÉLÉMENT 1 : Contenu défilant
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- ZONE DU CARROUSEL D'IMAGES ---
                Stack(
                  children: [
                    Container(
                      height: 380,
                      width: double.infinity,
                      color: Colors.grey.shade100,
                      child: listeImages.isNotEmpty
                          ? PageView.builder(
                              itemCount: listeImages.length,
                              onPageChanged: (index) {
                                setState(() {
                                  _pageActuelle = index;
                                });
                              },
                              itemBuilder: (context, index) {
                                return CachedNetworkImage(
                                  imageUrl: listeImages[index] as String,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) =>
                                      _buildShimmerTile(),

                                  errorWidget: (context, url, error) =>
                                      Container(
                                        color: Colors.grey.shade200,
                                        child: const Icon(
                                          Icons.broken_image_rounded,
                                          size: 40,
                                          color: AppColors.grisAcier,
                                        ),
                                      ),
                                );
                              },
                            )
                          : const Center(
                              child: Icon(
                                Icons.image_rounded,
                                size: 80,
                                color: AppColors.grisAcier,
                              ),
                            ),
                    ),

                    if (listeImages.length > 1)
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "${_pageActuelle + 1} / ${listeImages.length}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // --- CORPS DES DÉTAILS ---
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (categories.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.orangeEnergie.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            categories.toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.orangeEnergie,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),

                      Text(
                        titre,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.bleuNuit,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Text(
                        prixFormate,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.orangeEnergie,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // --- SECTION CONFIGURATION UNIQUE SYNCED AVEC SUPABASE ---
                      _isLoadingDetails
                          ? _buildShimmerGrid()
                          : _buildDynamicSpecifications(categories),

                      const SizedBox(height: 24),
                      const Divider(color: Colors.grey, thickness: 0.2),
                      const SizedBox(height: 16),

                      // Description
                      const Text(
                        "Description du bien",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.bleuNuit,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ÉLÉMENT 2 : Bouton Retour
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            child: CircleAvatar(
              backgroundColor: Colors.white.withValues(alpha: 0.9),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.bleuNuit,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),

          // ÉLÉMENT 2 BIS : BOUTON FAVORI
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            right: 16,
            child: CircleAvatar(
              backgroundColor: Colors.white.withValues(alpha: 0.9),
              child: IconButton(
                icon: Icon(
                  _isFavori
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: _isFavori ? Colors.red : AppColors.bleuNuit,
                ),
                onPressed: _actionClicFavori,
              ),
            ),
          ),
          // ÉLÉMENT 3 : Barre d'action fixe en bas (Paiement ou WhatsApp)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child:
                  int.tryParse(
                        widget.annonce['categorie_id']?.toString() ?? '',
                      ) ==
                      4
                  ? ElevatedButton.icon(
                      onPressed: () {
                        _initierPaiementEnLigne(widget.annonce);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            AppColors.orangeEnergie, // Couleur d'action d'achat
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.shopping_bag_rounded),
                      label: const Text(
                        "Acheter maintenant",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: () {
                        _ouvrirWhatsApp(titre);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.vertConfiance,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.chat_bubble_rounded),
                      label: const Text(
                        "Contacter Connecting World",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ),
          ),

          // ÉLÉMENT 3 : Barre d'action fixe en bas (Contact WhatsApp)
          // ÉLÉMENT 3 : Barre d'action fixe en bas (Paiement ou WhatsApp)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(
                      15,
                    ), // Version compatible toutes versions Flutter
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Builder(
                builder: (context) {
                  // Sécurité : On extrait proprement l'ID en convertissant en texte puis en entier
                  final String rawId =
                      widget.annonce['categorie_id']?.toString() ?? '';
                  final int idCategorie = int.tryParse(rawId) ?? 0;

                  // SI C'EST DE L'INFORMATIQUE (ID 4) -> BOUTON CINETPAY
                  if (idCategorie == 4) {
                    return ElevatedButton.icon(
                      onPressed: () => _initierPaiementEnLigne(widget.annonce),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.orange, // Couleur CinetPay / Action
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.shopping_bag_rounded),
                      label: const Text(
                        "Acheter maintenant",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }

                  // POUR TOUT LE RESTE -> BOUTON WHATSAPP
                  return ElevatedButton.icon(
                    onPressed: () => _ouvrirWhatsApp(titre),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(
                        0xFF25D366,
                      ), // Vert WhatsApp officiel
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.chat_bubble_rounded),
                    label: const Text(
                      "Contacter Connecting World",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Fonction modifiée pour lire depuis le résultat de la sous-table spécifique
  // Fonction modifiée pour lire depuis le résultat de la sous-table spécifique
  Widget _buildDynamicSpecifications(String categories) {
    // --- LA CLÉ DE LA VICTOIRE : On utilise l'ID de catégorie au lieu de "univers" ---
    final int categorieId =
        int.tryParse(widget.annonce['categorie_id']?.toString() ?? '') ?? 0;

    // Si aucune donnée spécifique n'a été trouvée en BDD pour cet ID
    if (_detailsSpecifiques == null) {
      return _specTile(
        Icons.location_on_rounded,
        "Localisation",
        widget.annonce['ville'] ?? "Non spécifiée",
      );
    }

    // --- ID 1 : UNIVERS VOITURES ---
    if (categorieId == 1) {
      return _buildSpecGrid([
        _specTile(
          Icons.speed_rounded,
          "Kilométrage",
          _detailsSpecifiques!['kilometrage']?.toString() ?? "N/A",
        ),
        _specTile(
          Icons.calendar_today_rounded,
          "Année",
          _detailsSpecifiques!['annee']?.toString() ?? "N/A",
        ),
        _specTile(
          Icons.local_gas_station_rounded,
          "Carburant",
          _detailsSpecifiques!['carburant'] ?? "N/A",
        ),
        _specTile(
          Icons.settings_suggest_rounded,
          "Boîte",
          _detailsSpecifiques!['boite_vitesse'] ??
              _detailsSpecifiques!['boite'] ??
              "N/A",
        ),
      ]);
    }
    // --- ID 2 ou 3 : UNIVERS TERRAINS / MAISONS (details_immobilier) ---
    else if (categorieId == 2 || categorieId == 3) {
      final String typeBien = (_detailsSpecifiques!['type_bien'] ?? '')
          .toString()
          .toLowerCase();
      final bool estTerrain = typeBien.contains('terrain') || categorieId == 2;

      // Récupération propre de la localisation nom de l'annonce

      final String quartier =
          widget.annonce['localisation_nom'] ?? "Quartier non spécifié";
      final String pointsRepere =
          widget.annonce['points_repere'] ?? "Aucun point de repère fourni.";

      // 1. On récupère les coordonnées GPS depuis la BDD (Supabase)
      final double? latitude = double.tryParse(
        widget.annonce['latitude']?.toString() ?? '',
      );
      final double? longitude = double.tryParse(
        widget.annonce['longitude']?.toString() ?? '',
      );
      Future<void> ouvrirIdMaps() async {
        if (latitude != null && longitude != null) {
          // Lien universel qui ouvre Google Maps ou Apple Maps selon le téléphone
          final String googleMapsUrl =
              "https://www.google.com/maps/search/?api=1&query=$latitude,$longitude";
          final Uri url = Uri.parse(googleMapsUrl);

          // Importe 'package:url_launcher/url_launcher.dart'; en haut de ton fichier
          if (await canLaunchUrl(url)) {
            await launchUrl(url, mode: LaunchMode.externalApplication);
          } else {
            // Gestion d'erreur si le lien ne peut pas s'ouvrir
            debugPrint("Impossible d'ouvrir la carte");
          }
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. La grille avec les 4 éléments de base maximum
          _buildSpecGrid([
            _specTile(
              Icons.layers_rounded,
              "Superficie",
              "${_detailsSpecifiques!['superficie'] ?? "N/A"} m²",
            ),
            _specTile(
              Icons.gavel_rounded,
              "Document",
              _detailsSpecifiques!['document_legal'] ?? "N/A",
            ),
            if (!estTerrain) // N'affiche les pièces que si ce n'est pas un terrain
              _specTile(
                Icons.home_rounded,
                "Pièces",
                _detailsSpecifiques!['nb_pieces']?.toString() ?? "N/A",
              ),
            _specTile(
              Icons.business_center_rounded,
              "Type",
              _detailsSpecifiques!['type_bien'] ?? "Immobilier",
            ),
          ]),

          // Conteneur de Localisation Géographique GPS
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 1. On enveloppe la partie texte/icône dans un Expanded pour éviter le débordement à droite
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.orangeEnergie,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            // Un deuxième Expanded ici pour que le texte se coupe proprement si besoin
                            child: Text(
                              "Situation géographique",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.bleuNuit.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow
                                  .ellipsis, // Coupe avec "..." si l'écran est très petit
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    // 👇 S'il y a des coordonnées GPS, on affiche un bouton "Voir sur la carte"
                    if (latitude != null && longitude != null)
                      TextButton.icon(
                        onPressed: ouvrirIdMaps,
                        icon: const Icon(
                          Icons.map_outlined,
                          size: 16,
                          color: AppColors.orangeEnergie,
                        ),
                        label: const Text(
                          "Voir l'itinéraire",
                          style: TextStyle(
                            color: AppColors.orangeEnergie,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  quartier,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.bleuNuit,
                  ),
                ),
                const Divider(height: 20, thickness: 1),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.grey.shade600,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pointsRepere,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }
    // --- ID 4 : UNIVERS INFORMATIQUE (details_informatique) ---
    else if (categorieId == 4) {
      return _buildSpecGrid([
        _specTile(
          Icons.branding_watermark_rounded,
          "Marque",
          _detailsSpecifiques!['marque'] ?? "N/A",
        ),
        _specTile(
          Icons.devices_rounded,
          "Modèle",
          _detailsSpecifiques!['modele'] ?? "N/A",
        ),
        _specTile(
          Icons.info_outline_rounded,
          "État",
          _detailsSpecifiques!['etat'] ?? "N/A",
        ),
        if (_detailsSpecifiques!['processeur'] != null)
          _specTile(
            Icons.memory_rounded,
            "Processeur",
            "${_detailsSpecifiques!['processeur']} GHz",
          ),
      ]);
    }

    // Par défaut si l'ID ne correspond à rien de connu
    return _specTile(
      Icons.location_on_rounded,
      "Localisation",
      widget.annonce['ville'] ?? "Non spécifiée",
    );
  }

  Widget _buildSpecGrid(List<Widget> tiles) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCountValue(tiles.length),
      childAspectRatio: 2.5,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: tiles,
    );
  }

  // Petite fonction de confort si vous avez un nombre impair d'éléments
  int crossAxisCountValue(int length) => length == 1 ? 1 : 2;

  Widget _specTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.bleuNuit, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color.fromARGB(255, 35, 35, 36),
                  ),
                ),
                const SizedBox(height: 2), // Un mini espace pour aérer
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15, // 1. Taille augmentée (était à 13)
                    fontWeight: FontWeight
                        .bold, // 2. Mis en gras (FontWeight.bold ou FontWeight.w800)
                    color: AppColors
                        .orangeEnergie, // 3. Changement de couleur (ex: Orange pour que ça ressorte !)
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2, // Affiche 2 colonnes comme ta vraie grille
      childAspectRatio: 2.5,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        _buildShimmerTile(),
        _buildShimmerTile(),
        _buildShimmerTile(),
        _buildShimmerTile(), // On simule 4 blocs en chargement
      ],
    );
  }

  Widget _buildShimmerTile() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            // Fausse icône (carré)
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Faux label (texte du haut)
                  Container(width: 50, height: 10, color: Colors.white),
                  const SizedBox(height: 6),
                  // Fausse valeur (texte du bas)
                  Container(width: 80, height: 12, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrirWhatsApp(String titreAnnonce) async {
    const String monNumero = '2250707190246';
    final String message =
        "Bonjour Connecting World, je suis intéressé par l'annonce : *$titreAnnonce*";
    final String messageEncode = Uri.encodeComponent(message);
    final Uri whatsappUrl = Uri.parse(
      "https://wa.me/$monNumero?text=$messageEncode",
    );

    try {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint("Erreur lors de l'ouverture de WhatsApp : $e");
    }
  }
}
void _initierPaiementEnLigne(Map<String, dynamic> annonce) {
    final int prix = (annonce['prix'] as num?)?.toInt() ?? 0;
    final String titre = annonce['titre'] ?? 'Article Informatique';
    final String annonceId = annonce['id'].toString();
    final String transactionId = "CW-${DateTime.now().millisecondsSinceEpoch}";

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text("Paiement Sécurisé"),
            backgroundColor: AppColors.bleuNuit,
            foregroundColor: Colors.white,
          ),
          body: CinetPayCheckout(
            title: "Connecting World - Paiement",
            configData: const {
              'apikey': 'sk_test_ylmAk0KoRvGvgqyfSo4uAECJ',
              'site_id': 'VOTRE_SITE_ID',
              'notify_url': 'https://mondomaine.com/notify',
            },
            paymentData: {
              'amount': prix,
              'currency': 'XOF',
              'trans_id': transactionId,
              'description': 'Achat de : $titre',
              'channels': 'MOBILE_MONEY,CARD,WALLET',
            },
            waitResponse: (response) async {
              debugPrint("CinetPay Response: $response");

              if (response['status'] == 'ACCEPTED' ||
                  response['status'] == 'SUCCESS') {
                if (!context.mounted) return;
                Navigator.pop(context);

                try {
                  await Supabase.instance.client
                      .from('annonces')
                      .update({'statut': 'vendu'})
                      .eq('id', annonceId);
                  debugPrint("Annonce marquée comme vendue !");
                } catch (e) {
                  debugPrint("Erreur mise à jour statut Supabase: $e");
                }

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "🎉 Paiement réussi ! Votre commande est validée.",
                    ),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
            },
            onError: (error) {
              debugPrint("CinetPay Error: $error");
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Le paiement a échoué ou a été annulé."),
                  backgroundColor: Colors.red,
                ),
              );
            },
          ),
        ),
      ),
    );
  }*/

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../utils/favoris_manager.dart';
//import 'package:cinetpay/cinetpay.dart';
import 'package:shimmer/shimmer.dart';
import '../lecteur_video.dart';
import '../widgets/comments_section.dart';

class AnnonceDetailScreen extends StatefulWidget {
  final String? annonceId;
  final Map<String, dynamic>? annonce;

  const AnnonceDetailScreen({super.key, this.annonceId, this.annonce});

  @override
  State<AnnonceDetailScreen> createState() => _AnnonceDetailScreenState();
}

class _AnnonceDetailScreenState extends State<AnnonceDetailScreen> {
  int _pageActuelle = 0;
  bool _isFavori = false;
  late PageController _pageController;

  Map<String, dynamic>? _annonceData;
  Map<String, dynamic>? _detailsSpecifiques;
  bool _isLoadingAnnonce = true;
  bool _isLoadingDetails = true;
  // Récupère l'annonce active (soit via widget, soit via le state)
  Map<String, dynamic> get annonce => _annonceData ?? widget.annonce ?? {};
  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _initialiserDonneesAnnonce();
  }

  Future<void> _initialiserDonneesAnnonce() async {
    // 1. Si l'annonce est transmise directement en interne
    if (widget.annonce != null) {
      _annonceData = widget.annonce;
      _isLoadingAnnonce = false;
      _verifierStatutFavori();
      _chargerDetailsSpecifiques();
      return;
    }

    // 2. Si l'utilisateur arrive via une URL directe (ex: Google / Sitemap)
    final String? idACharger = widget.annonceId;
    if (idACharger != null && idACharger.isNotEmpty) {
      try {
        final data = await Supabase.instance.client
            .from('annonces') // Nom de votre table principale d'annonces
            .select()
            .eq('id', idACharger)
            .maybeSingle();

        if (mounted) {
          setState(() {
            _annonceData = data;
            _isLoadingAnnonce = false;
          });
          if (_annonceData != null) {
            _verifierStatutFavori();
            _chargerDetailsSpecifiques();
          }
        }
      } catch (e, stack) {
        debugPrint("Erreur Supabase : $e");
        debugPrint("Stack trace : $stack");
        debugPrint("Erreur de chargement de l'annonce principale : $e");
        if (mounted) {
          setState(() => _isLoadingAnnonce = false);
        }
      }
    } else {
      if (mounted) {
        setState(() => _isLoadingAnnonce = false);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _chargerDetailsSpecifiques() async {
    if (_annonceData == null) return;

    debugPrint("=== DEBUG RADAR START ===");
    final String annonceId = annonce['id'].toString();
    final int categorieId =
        int.tryParse(annonce['categorie_id']?.toString() ?? '') ?? 0;
    final String titre = (annonce['titre'] ?? '').toLowerCase();

    String tableCible = '';

    if (categorieId == 1 ||
        titre.contains('voiture') ||
        titre.contains('auto')) {
      tableCible = 'details_voitures';
    } else if (categorieId == 2 || titre.contains('terrain')) {
      tableCible = 'details_immobilier';
    } else if (categorieId == 3 ||
        titre.contains('maison') ||
        titre.contains('villa')) {
      tableCible = 'details_immobilier';
    } else if (categorieId == 4 ||
        titre.contains('ordinateur') ||
        titre.contains('pc')) {
      tableCible = 'details_informatique';
    }

    if (tableCible.isNotEmpty) {
      try {
        final data = await Supabase.instance.client
            .from(tableCible)
            .select()
            .eq('annonce_id', annonceId)
            .maybeSingle();

        if (mounted) {
          setState(() {
            _detailsSpecifiques = data;
            _isLoadingDetails = false;
          });
        }
      } catch (e) {
        debugPrint("ERREUR DIRECTE SUPABASE ($tableCible) : $e");
        if (mounted) {
          setState(() {
            _isLoadingDetails = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
        });
      }
    }
  }

  Future<void> _verifierStatutFavori() async {
    if (_annonceData == null) return;
    final String idAnnonce = annonce['id'].toString();
    final bool favori = await FavorisManager.estFavori(idAnnonce);
    if (mounted) {
      setState(() {
        _isFavori = favori;
      });
    }
  }

  // Modifiez vos références dans build() : remplacez `widget.annonce` par `annonce`

  Future<void> _ouvrirWhatsApp(String titreAnnonce) async {
    final String telephone = "+2250707190246"; // Ton numéro
    final String message =
        "Bonjour Connecting World, je suis intéressé par l'annonce : '$titreAnnonce'.";
    final Uri whatsappUrl = Uri.parse(
      "https://wa.me/$telephone?text=${Uri.encodeComponent(message)}",
    );

    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    } else {
      debugPrint("Impossible d'ouvrir WhatsApp");
    }
  }

  Future<void> _actionClicFavori() async {
    final String idAnnonce = annonce['id'].toString();
    final bool nouveauStatut = await FavorisManager.basculerFavori(idAnnonce);
    if (!mounted) return;
    setState(() {
      _isFavori = nouveauStatut;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nouveauStatut ? "Ajouté aux favoris" : "Retiré des favoris",
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingAnnonce) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.orangeEnergie),
        ),
      );
    }

    // 2. Gestion de l'annonce introuvable
    if (annonce.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("Annonce introuvable ou supprimée.")),
      );
    }
    final String titre = annonce['titre']?.toString() ?? 'Sans titre';
    final String ville = annonce['localisation_nom'] ?? '';
    // Format du titre : "Vente d'un terrain à Bingerville | Connecting World"
    final String titreComplet = ville.isNotEmpty
        ? "$titre à $ville | Connecting World"
        : "$titre | Connecting World";
    final String description =
        annonce['description']?.toString() ?? 'Aucune description fournie.';

    // 🛠️ CORRECTION : Extraction propre du nom de la catégorie (Map ou String)
    String categories = '';
    if (annonce['categories'] != null) {
      if (annonce['categories'] is Map) {
        categories = annonce['categories']['nom']?.toString() ?? '';
      } else {
        categories = annonce['categories'].toString();
      }
    }

    final int prixNum = (annonce['prix'] as num?)?.toInt() ?? 0;

    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final String prixFormateSansUnite = prixNum.toString().replaceAllMapped(
      reg,
      (Match match) => '${match[1]} ',
    );
    final String prixFormate = "$prixFormateSansUnite FCFA";

    final List<dynamic> listeImages = annonce['images'] as List<dynamic>? ?? [];

    final String? urlVideoAnnonce = annonce['video_url']?.toString();

    final double largeurEcran = MediaQuery.of(context).size.width;
    final bool estGrandEcran = largeurEcran > 900;

    // --- EN-TÊTE RESPONSIVE ---
    Widget buildHeader() {
      const String cheminLogo = 'assets/logo_icon.png'; // Modifie si besoin

      return Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: estGrandEcran
              ? Colors.transparent
              : Colors.white.withValues(alpha: 0.95),
          border: estGrandEcran
              ? null
              : Border(bottom: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.bleuNuit,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 12),
            Image.asset(
              cheminLogo,
              height: 38,
              width: 38,
              errorBuilder: (context, error, stackTrace) => Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.bleuNuit,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.public_rounded,
                  color: AppColors.orangeEnergie,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // "Connecting World" configuré en Orange Énergie
            const Expanded(
              child: Text(
                "Connecting World",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.orangeEnergie,
                  letterSpacing: 0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: Icon(
                  _isFavori
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: _isFavori ? Colors.red : AppColors.bleuNuit,
                ),
                onPressed: _actionClicFavori,
              ),
            ),
          ],
        ),
      );
    }

    // --- COMPOSANT 1 : Carrousel d'Images avec Flèches de Navigation ---
    Widget buildBlocImages() {
      return Container(
        height: estGrandEcran ? 450 : 380,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: estGrandEcran ? BorderRadius.circular(16) : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            listeImages.isNotEmpty
                ? PageView.builder(
                    controller: _pageController,
                    itemCount: listeImages.length,
                    onPageChanged: (index) {
                      setState(() {
                        _pageActuelle = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return CachedNetworkImage(
                        imageUrl: listeImages[index] as String,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => _buildShimmerTile(),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey.shade200,
                          child: const Icon(
                            Icons.broken_image_rounded,
                            size: 40,
                            color: AppColors.grisAcier,
                          ),
                        ),
                      );
                    },
                  )
                : const Center(
                    child: Icon(
                      Icons.image_rounded,
                      size: 80,
                      color: AppColors.grisAcier,
                    ),
                  ),

            // FLÈCHE PRÉCÉDENTE (GAUCHE)
            if (listeImages.length > 1 && _pageActuelle > 0)
              Positioned(
                left: 12,
                top: 0,
                bottom: 0,
                child: Center(
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.black.withValues(alpha: 0.5),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                ),
              ),

            // FLÈCHE SUIVANTE (DROITE)
            if (listeImages.length > 1 &&
                _pageActuelle < listeImages.length - 1)
              Positioned(
                right: 12,
                top: 0,
                bottom: 0,
                child: Center(
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.black.withValues(alpha: 0.5),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: () {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                ),
              ),

            // INDICATEUR DE PAGE EN BAS À DROITE
            if (listeImages.length > 1)
              Positioned(
                bottom: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${_pageActuelle + 1} / ${listeImages.length}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // --- COMPOSANT 2 : Section Vidéo ---
    Widget buildBlocVideo() {
      if (urlVideoAnnonce == null || urlVideoAnnonce.trim().isEmpty) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(
                Icons.play_circle_fill,
                color: AppColors.orangeEnergie,
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                "Visite vidéo",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LecteurVideoWidget(videoUrl: urlVideoAnnonce),
          ),
          const SizedBox(height: 16),
          const Divider(),
        ],
      );
    }

    // --- COMPOSANT 3 : Boutons d'action ---
    Widget buildBoutonAction() {
      //final String rawId = widget.annonce['categorie_id']?.toString() ?? '';
      //final int idCategorie = int.tryParse(rawId) ?? 0;
      //Enlevons acheter pour l'instant, on garde juste le contact WhatsApp
      /*if (idCategorie == 4) {
        return ElevatedButton.icon(
          onPressed: () => _initierPaiementEnLigne(widget.annonce),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.orangeEnergie,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          icon: const Icon(Icons.shopping_bag_rounded),
          label: const Text(
            "Acheter maintenant",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        );
      }*/

      return ElevatedButton.icon(
        onPressed: () => _ouvrirWhatsApp(titre),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF25D366),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.chat_bubble_rounded),
        label: const Text(
          "Contacter Connecting World",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      );
    }

    // --- COMPOSANT 4 : Contenu Informations ---
    Widget buildContenuTextes() {
      // ID de l'annonce à transmettre à CommentSection
      final String annonceId = annonce['id']?.toString() ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categories.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.orangeEnergie.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                categories.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.orangeEnergie,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            titre,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.bleuNuit,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            prixFormate,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.orangeEnergie,
            ),
          ),
          const SizedBox(height: 24),
          _isLoadingDetails
              ? _buildShimmerGrid()
              : _buildDynamicSpecifications(categories),
          const SizedBox(height: 24),
          const Divider(color: Colors.grey, thickness: 0.2),

          if (!estGrandEcran) buildBlocVideo(),

          const Text(
            "Description du bien",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.bleuNuit,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade700,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.grey, thickness: 0.2),
          const SizedBox(height: 16),

          // 🌟 INTEGRATION DE COMMENTSECTION ICI 🌟
          CommentsSection(listingId: annonceId),

          if (estGrandEcran) ...[
            const SizedBox(height: 30),
            buildBoutonAction(),
          ] else ...[
            const SizedBox(height: 100),
          ],
        ],
      );
    }

    return Title(
      title: titreComplet,
      color: const Color(0xFFFF8C00),
      child: Scaffold(
        backgroundColor: estGrandEcran ? Colors.grey.shade50 : Colors.white,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: estGrandEcran ? 1200 : double.infinity,
                  ),
                  child: estGrandEcran
                      ? // 🖥️ VERSION GRAND ÉCRAN
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 16,
                                left: 24,
                                right: 24,
                              ),
                              child: buildHeader(),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // COLONNE GAUCHE (Images avec flèches + Vidéo)
                                    Expanded(
                                      flex: 5,
                                      child: SingleChildScrollView(
                                        child: Column(
                                          children: [
                                            buildBlocImages(),
                                            const SizedBox(height: 20),
                                            buildBlocVideo(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 32),
                                    // COLONNE DROITE
                                    Expanded(
                                      flex: 5,
                                      child: Card(
                                        color: Colors.white,
                                        elevation: 0.5,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          side: BorderSide(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                        child: SingleChildScrollView(
                                          padding: const EdgeInsets.all(24.0),
                                          child: buildContenuTextes(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : // 📱 VERSION MOBILE
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 60),
                              buildBlocImages(),
                              Padding(
                                padding: const EdgeInsets.all(20.0),
                                child: buildContenuTextes(),
                              ),
                            ],
                          ),
                        ),
                ),
              ),

              // EN-TÊTE FIXE MOBILE
              if (!estGrandEcran)
                Positioned(top: 0, left: 0, right: 0, child: buildHeader()),

              // BARRE D'ACTION FIXE MOBILE
              if (!estGrandEcran)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.only(
                      left: 20,
                      right: 20,
                      top: 12,
                      bottom:
                          12 +
                          MediaQuery.of(
                            context,
                          ).padding.bottom, // Protège le bouton sur iPhone
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: buildBoutonAction(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicSpecifications(String categories) {
    final int categorieId =
        int.tryParse(annonce['categorie_id']?.toString() ?? '') ?? 0;

    if (_detailsSpecifiques == null) {
      return _specTile(
        Icons.location_on_rounded,
        "Localisation",
        annonce['ville'] ?? "Non spécifiée",
      );
    }

    if (categorieId == 1) {
      return _buildSpecGrid([
        _specTile(
          Icons.speed_rounded,
          "Kilométrage",
          _detailsSpecifiques!['kilometrage']?.toString() ?? "N/A",
        ),
        _specTile(
          Icons.calendar_today_rounded,
          "Année",
          _detailsSpecifiques!['annee']?.toString() ?? "N/A",
        ),
        _specTile(
          Icons.local_gas_station_rounded,
          "Carburant",
          _detailsSpecifiques!['carburant'] ?? "N/A",
        ),
        _specTile(
          Icons.settings_suggest_rounded,
          "Boîte",
          _detailsSpecifiques!['boite_vitesse'] ??
              _detailsSpecifiques!['boite'] ??
              "N/A",
        ),
      ]);
    } else if (categorieId == 2 || categorieId == 3) {
      final String typeBien = (_detailsSpecifiques!['type_bien'] ?? '')
          .toString()
          .toLowerCase();
      final bool estTerrain = typeBien.contains('terrain') || categorieId == 2;

      final String quartier =
          annonce['localisation_nom'] ?? "Quartier non spécifié";
      final String pointsRepere =
          annonce['points_repere'] ?? "Aucun point de repère fourni.";

      final double? latitude = double.tryParse(
        annonce['latitude']?.toString() ?? '',
      );
      final double? longitude = double.tryParse(
        annonce['longitude']?.toString() ?? '',
      );

      Future<void> ouvrirIdMaps() async {
        if (latitude != null && longitude != null) {
          final String googleMapsUrl =
              "https://www.google.com/maps/search/?api=1&query=$latitude,$longitude";
          final Uri url = Uri.parse(googleMapsUrl);

          if (await canLaunchUrl(url)) {
            await launchUrl(url, mode: LaunchMode.externalApplication);
          } else {
            debugPrint("Impossible d'ouvrir la carte");
          }
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSpecGrid([
            _specTile(
              Icons.layers_rounded,
              "Superficie",
              "${_detailsSpecifiques!['superficie'] ?? "N/A"} m²",
            ),
            _specTile(
              Icons.gavel_rounded,
              "Document",
              _detailsSpecifiques!['document_legal'] ?? "N/A",
            ),
            if (!estTerrain)
              _specTile(
                Icons.home_rounded,
                "Pièces",
                _detailsSpecifiques!['nb_pieces']?.toString() ?? "N/A",
              ),
            _specTile(
              Icons.business_center_rounded,
              "Type",
              _detailsSpecifiques!['type_bien'] ?? "Immobilier",
            ),
          ]),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.orangeEnergie,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Situation géographique",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.bleuNuit.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (latitude != null && longitude != null)
                      TextButton.icon(
                        onPressed: ouvrirIdMaps,
                        icon: const Icon(
                          Icons.map_outlined,
                          size: 16,
                          color: AppColors.orangeEnergie,
                        ),
                        label: const Text(
                          "Voir l'itinéraire",
                          style: TextStyle(
                            color: AppColors.orangeEnergie,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  quartier,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.bleuNuit,
                  ),
                ),
                const Divider(height: 20, thickness: 1),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.grey.shade600,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pointsRepere,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    } else if (categorieId == 4) {
      return _buildSpecGrid([
        _specTile(
          Icons.branding_watermark_rounded,
          "Marque",
          _detailsSpecifiques!['marque'] ?? "N/A",
        ),
        _specTile(
          Icons.devices_rounded,
          "Modèle",
          _detailsSpecifiques!['modele'] ?? "N/A",
        ),
        _specTile(
          Icons.info_outline_rounded,
          "État",
          _detailsSpecifiques!['etat'] ?? "N/A",
        ),
        if (_detailsSpecifiques!['processeur'] != null)
          _specTile(
            Icons.memory_rounded,
            "Processeur",
            "${_detailsSpecifiques!['processeur']} GHz",
          ),
      ]);
    }

    return _specTile(
      Icons.location_on_rounded,
      "Localisation",
      annonce['ville'] ?? "Non spécifiée",
    );
  }

  Widget _buildSpecGrid(List<Widget> tiles) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: tiles.length <= 2 ? tiles.length : 2,
      childAspectRatio: 2.5,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: tiles,
    );
  }

  Widget _specTile(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.bleuNuit, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.bleuNuit,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerTile() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return _buildResponsiveGrid(
      children: List.generate(4, (index) => _buildShimmerTile()),
    );
  }

  Widget _buildResponsiveGrid({required List<Widget> children}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Largeur cible minimale pour chaque tuile de spécification
        const double largeurMinTuile = 160;

        // Calcul dynamique du nombre de colonnes (minimum 2)
        int crossAxisCount = (constraints.maxWidth / largeurMinTuile).floor();
        if (crossAxisCount < 2) crossAxisCount = 2;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          childAspectRatio: 2.5,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: children,
        );
      },
    );
  }
}
