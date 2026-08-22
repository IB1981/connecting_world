import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/annonce_card.dart';
import '../constants/colors.dart';
import 'ajouter_annonce_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shimmer/shimmer.dart'; //

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Garde en mémoire l'ID de la catégorie Supabase sélectionnée (null = 'Tout')
  int? _selectedCategoryId;

  // Stockage des données dynamiques des catégories
  List<Map<String, dynamic>> _supabaseCategories = [];
  bool _isLoadingCategories = true;

  // Stockage unique et stable du Future des annonces
  late Future<List<Map<String, dynamic>>> _annoncesFuture;

  // État de la connexion admin invisible
  bool _isAdminConnected = false;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    // Initialisation par défaut : charge toutes les annonces sans filtre
    _annoncesFuture = _fetchAnnoncesGlobal(categoryFilterId: null);
  }

  Future<void> _handleRefresh() async {
    debugPrint("🔄 LE RAFRAÎCHISSEMENT A COMMENCÉ !");
    // 1. On lance la récupération des catégories ET on attend qu'elle se termine
    await _fetchCategories();

    // 2. On met à jour le Future des annonces dans le setState
    // pour que le FutureBuilder (ou le widget qui l'écoute) sache qu'il doit se relancer
    setState(() {
      _annoncesFuture = _fetchAnnoncesGlobal(
        categoryFilterId: _selectedCategoryId,
      );
    });

    // 3. On attend ENFIN que la récupération des annonces soit complètement finie
    // C'est ça qui indique au RefreshIndicator que le "tourbillon" de chargement peut s'arrêter
    await _annoncesFuture;
    debugPrint("✅ LE RAFRAÎCHISSEMENT EST TERMINÉ !");
  }

  // --- L'ACTION SECRÈTE : CONNEXION INVISIBLE ---
  Future<void> _connecterAdminInvisible() async {
    if (_isConnecting) return;

    setState(() {
      _isConnecting = true;
    });

    try {
      await Supabase.instance.client.auth.signOut();

      final String adminEmail = dotenv.env['ADMIN_EMAIL'] ?? '';
      final String adminPassword = dotenv.env['ADMIN_PASSWORD'] ?? '';

      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: adminEmail,
        password: adminPassword,
      );

      if (response.user != null) {
        setState(() {
          _isAdminConnected = true;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Mode Éditeur activé avec succès. 🤫"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Une erreur est survenue lors de la vérification."),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isConnecting = false;
      });
    }
  }

  // Fonction pour lancer l'application d'email
  Future<void> _sendEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'madjabasylla48@yahoo.fr',
      queryParameters: {
        'subject': 'Contact depuis l\'application Connecting World',
      },
    );

    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    } else {
      throw 'Impossible d\'ouvrir l\'application email';
    }
  }

  // Fonction pour lancer l'appel téléphonique
  Future<void> _makeCall() async {
    final Uri phoneLaunchUri = Uri(
      scheme: 'tel',
      path: '+2250707190246', // Votre numéro au format international
    );

    if (await canLaunchUrl(phoneLaunchUri)) {
      await launchUrl(phoneLaunchUri);
    } else {
      throw 'Impossible de passer l\'appel';
    }
  }

  void _afficherAPropos(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min, // Le panneau s'adapte à la taille du texte
              children: [
                // La petite barre grise en haut pour inviter à glisser vers le bas
                Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 25),

                // Titre de votre application avec Montserrat Bold
                const Text(
                  'CONNECTING WORLD',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 15),

                // Texte explicatif de votre concept de curation
                Text(
                  'Votre plateforme exclusive et sécurisée de mise en relation pour l\'acquisition ou location de véhicules, de terrains, de logements et d\'équipements informatique.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 30),

                // Section des canaux de contact pro (Email ou Téléphone direct)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildContactIconButton(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      onTap: () {
                        // Logique pour ouvrir l'application d'email
                        Navigator.pop(context); // Ferme le panneau
                        _sendEmail();
                      },
                    ),
                    _buildContactIconButton(
                      icon: Icons.phone_android_outlined,
                      label: 'Appeler',
                      onTap: () {
                        // Logique pour lancer un appel téléphonique direct
                        Navigator.pop(context); // Ferme le panneau
                        _makeCall();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 15),
              ],
            ),
          ),
        );
      },
    );
  }

  // Un petit widget d'aide pour faire de jolis boutons ronds aux couleurs de votre app
  Widget _buildContactIconButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Color(0xFFFF8C00), // Votre couleur orange premium
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // Fonction pour récupérer les catégories depuis Supabase
  Future<void> _fetchCategories() async {
    try {
      final data = await Supabase.instance.client
          .from('categories')
          .select('id, nom, icone_url')
          .order('nom', ascending: true);

      if (!mounted) return;
      setState(() {
        _supabaseCategories = List<Map<String, dynamic>>.from(data);

        // Insertion de l'option globale "Tout" au début
        _supabaseCategories.insert(0, {
          'id': null,
          'nom': 'Tout',
          'icone_url': 'grid_view_rounded',
        });

        _isLoadingCategories = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingCategories = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur de chargement des categories : $error")),
      );
    }
  }

  // --- REQUÊTE SUPABASE CENTRALISÉE ET SÉCURISÉE ---
  Future<List<Map<String, dynamic>>> _fetchAnnoncesGlobal({
    int? categoryFilterId,
    double? prixMax,
    String? marque,
  }) async {
    try {
      // Si on filtre par marque, on fait une jointure interne, sinon requête simple standard
      var query = (marque != null && marque.trim().isNotEmpty)
          ? Supabase.instance.client
                .from('annonces')
                .select('*, details_voitures!inner(*)')
          : Supabase.instance.client.from('annonces').select('*');

      // Filtre de catégorie (si non nul)
      if (categoryFilterId != null) {
        query = query.eq('categorie_id', categoryFilterId);
      }

      // Filtre Budget maximum
      if (prixMax != null && prixMax > 0) {
        query = query.lte('prix', prixMax);
      }

      // Filtre Marque (spécifique aux voitures)
      if (marque != null && marque.trim().isNotEmpty) {
        query = query.ilike('details_voitures.marque', '%${marque.trim()}%');
      }

      // Tri par date de création décroissante
      final response = await query.order('date_creation', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (error) {
      debugPrint('Erreur lors de la récupération des annonces : $error');
      return [];
    }
  }

  // Changement de catégorie via le bandeau horizontal de l'écran principal
  void _onCategorySelected(int? catId) {
    if (_selectedCategoryId == catId) return;

    setState(() {
      _selectedCategoryId = catId;
      // On recharge proprement le flux global pour cette catégorie seule
      _annoncesFuture = _fetchAnnoncesGlobal(categoryFilterId: catId);
    });
  }

  // Ouverture du volet de recherche avancée
  void _ouvrirFiltresRecherche(BuildContext context) {
    String categorieSelectionnee = 'Voitures';
    final TextEditingController prixMaxController = TextEditingController();
    final TextEditingController critereSpecifiqueController =
        TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Recherche Avancée',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 1. Choix de la catégorie
                    const Text(
                      'Que recherchez-vous ?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: categorieSelectionnee,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                      ),
                      items:
                          ['Voitures', 'Terrains', 'Immobilier', 'Informatique']
                              .map(
                                (cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(cat),
                                ),
                              )
                              .toList(),
                      onChanged: (nouvelleValeur) {
                        setModalState(() {
                          categorieSelectionnee = nouvelleValeur!;
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // 2. Filtre budget max
                    const Text(
                      'Budget Maximum (FCFA)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: prixMaxController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Ex: 5000000',
                        prefixIcon: const Icon(
                          Icons.money,
                          color: Color(0xFFFF8C00),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 3. Champ dynamique en fonction du type d'univers choisi
                    Text(
                      categorieSelectionnee == 'Voitures' ||
                              categorieSelectionnee == 'Informatique'
                          ? 'Marque spécifique'
                          : 'Localisation / Ville',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: critereSpecifiqueController,
                      decoration: InputDecoration(
                        hintText: categorieSelectionnee == 'Voitures'
                            ? 'Ex: Toyota'
                            : 'Ex: Abidjan',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),

                    // 4. Bouton d'application des filtres
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8C00),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          final double? prixMax = double.tryParse(
                            prixMaxController.text,
                          );
                          final String critere =
                              critereSpecifiqueController.text;

                          // Correspondance entre le nom textuel et les IDs de ta table categories
                          int? targetId;
                          if (categorieSelectionnee == 'Voitures') {
                            targetId = 1;
                          }
                          if (categorieSelectionnee == 'Terrains') {
                            targetId = 2;
                          }
                          if (categorieSelectionnee == 'Immobilier') {
                            targetId = 3;
                          }

                          if (categorieSelectionnee == 'Informatique') {
                            targetId = 4;
                          }

                          Navigator.pop(context);

                          // LA BLOC DE SYNCHRONISATION MIS À JOUR
                          setState(() {
                            _selectedCategoryId = targetId;

                            _annoncesFuture = _fetchAnnoncesGlobal(
                              categoryFilterId: targetId,
                              prixMax: prixMax,
                              marque: targetId == 1 ? critere : null,
                            );
                          });
                        },
                        child: const Text(
                          'Appliquer les filtres',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Image.asset(
            'assets/logo.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              "CONNECTING WORLD",
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                letterSpacing: 1.2,
                color: AppColors.orangeEnergie,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "Un monde d'opportunités, une seule signature",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.bleuNuit,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Color(0xFFFF8C00)),
            onPressed: () => _ouvrirFiltresRecherche(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _handleRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // 👇 L'indicateur de rafraîchissement natif parfaitement intégré pour les Slivers
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(
                                    text: "Connecting World ",
                                    style: TextStyle(
                                      fontFamily: 'Montserrat',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.orangeEnergie,
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        "n'est pas qu'une simple plateforme de petites annonces ; c'est un écosystème de confiance conçu pour simplifier vos investissements et vos besoins technologiques. Dans un marché souvent saturé d'offres incertaines, nous nous positionnons comme votre curateur unique et expert.",
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.bleuNuit,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12.0),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(186, 237, 233, 233),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade100),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "🌟 Notre Vision",
                                    style: TextStyle(
                                      fontFamily: 'Montserrat',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "L'idée est simple : réunir sous une même bannière le meilleur du monde matériel et numérique. Que vous cherchiez à vous déplacer, à bâtir, à vous loger ou à vous équiper, Connecting World connecte vos ambitions aux opportunités les plus sûres du marché.",
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.bleuNuit,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 16.0,
                          top: 24.0,
                          bottom: 10.0,
                        ),
                        child: Text(
                          "FILTRER PAR UNIVERS",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.grisAcier,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      _isLoadingCategories
                          ? const SizedBox(
                              height: 50,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.orangeEnergie,
                                ),
                              ),
                            )
                          : SizedBox(
                              height: 50,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _supabaseCategories.length,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                itemBuilder: (context, index) {
                                  final category = _supabaseCategories[index];
                                  final int? catId = category['id'];
                                  final String catName = category['nom'] ?? '';
                                  bool isSelected =
                                      _selectedCategoryId == catId;

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.0,
                                      vertical: 4.0,
                                    ),
                                    child: ChoiceChip(
                                      label: Text(catName),
                                      selected: isSelected,
                                      selectedColor: AppColors.orangeEnergie,
                                      backgroundColor: Colors.white,
                                      labelStyle: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.bleuNuit,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight
                                                  .normal, // Fallback safe si normal absent
                                      ),
                                      avatar: Icon(
                                        _getIconFromString(
                                          category['icone_url'],
                                        ),
                                        size: 18,
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.grisAcier,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        side: BorderSide(
                                          color: isSelected
                                              ? AppColors.orangeEnergie
                                              : Colors.grey.shade300,
                                        ),
                                      ),
                                      onSelected: (bool selected) =>
                                          _onCategorySelected(catId),
                                    ),
                                  );
                                },
                              ),
                            ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _annoncesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 16.0,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            // L'effet Shimmer qui fait briller nos faux blocs
                            return Shimmer.fromColors(
                              baseColor: Colors.grey[300]!,
                              highlightColor: Colors.grey[100]!,
                              child:
                                  _buildShimmerCard(), // Notre fausse carte créée à l'étape 2
                            );
                          },
                          childCount:
                              5, // On affiche 5 fausses cartes pendant le chargement
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError ||
                      !snapshot.hasData ||
                      snapshot.data!.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40.0),
                        child: Center(
                          child: Text(
                            "Aucune annonce disponible dans cet univers pour le moment.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.grisAcier,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  final annonces = snapshot.data!;

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final annonce = annonces[index];
                        return AnnonceCard(
                          annonce: annonce,
                          onTap: () {
                            debugPrint(
                              "Clic sur l'annonce : ${annonce['titre']}",
                            );
                          },
                          // 👇 ON AJOUTE LE COMPORTEMENT DU BOUTON FAVORI ICI
                          onFavoriteTap: () {
                            setState(() {
                              // 1. On inverse l'état du favori directement dans la liste locale du snapshot
                              if (annonce['isFavori'] == null) {
                                annonce['isFavori'] = true;
                              } else {
                                annonce['isFavori'] = !annonce['isFavori'];
                              }
                            });
                          },
                        );
                      }, childCount: annonces.length),
                    ),
                  );
                },
              ),
              SliverToBoxAdapter(child: _buildFooter()),
            ],
          ),
        ),
      ),
      floatingActionButton: _isAdminConnected
          ? FloatingActionButton(
              backgroundColor: AppColors.orangeEnergie,
              child: _isConnecting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.add, color: Colors.white, size: 28),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AjouterAnnonceScreen(),
                  ),
                );
              },
            )
          : null,
    );
  }

  IconData _getIconFromString(String? iconName) {
    switch (iconName) {
      case 'directions_car_rounded':
      case 'automobile':
        return Icons.directions_car_rounded;
      case 'landscape_rounded':
      case 'terrains':
        return Icons.landscape_rounded;
      case 'home_rounded':
      case 'immobilier':
        return Icons.home_rounded;
      case 'devices_rounded':
      case 'informatique':
      case 'high-tech':
        return Icons.devices_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
      margin: const EdgeInsets.only(top: 16.0),
      child: Column(
        children: [
          Divider(color: Colors.grey.shade200, thickness: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildFooterFeature(Icons.shield_outlined, "Garantie Confiance"),
              _buildFooterFeature(Icons.gavel_rounded, "Annonces Vérifiées"),
              _buildFooterFeature(
                Icons.headset_mic_outlined,
                "Support Premium",
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Insertion propre du lien cliquable "À propos" au sein du footer
          GestureDetector(
            onTap: () => _afficherAPropos(context),
            child: Text(
              'À propos de Connecting World',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
                decoration: TextDecoration.underline,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "CONNECTING WORLD",
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.5,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Un monde d'opportunités, une seule signature",
            style: TextStyle(
              fontSize: 10,
              color: AppColors.bleuNuit,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onLongPress: _connecterAdminInvisible,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                "© 2026 Connecting World. Tous droits réservés.\nPlateforme multi-sectorielle haut de gamme.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.black.withValues(alpha: 0.7),

                  // Remplacement de withValues pour compatibilité globale
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterFeature(IconData icon, String title) {
    return Column(
      children: [
        Icon(icon, color: AppColors.orangeEnergie, size: 20),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.bleuNuit,
          ),
        ),
      ],
    );
  }
}

Widget _buildShimmerCard() {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Fausse image de l'annonce
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 16),
        // Faux textes (Titre, Description, Prix)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 16,
                color: Colors.white,
              ),
              const SizedBox(height: 8),
              Container(width: 150, height: 12, color: Colors.white),
              const SizedBox(height: 16),
              Container(width: 60, height: 14, color: Colors.white),
            ],
          ),
        ),
      ],
    ),
  );
}
