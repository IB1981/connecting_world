import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Connexion officielle Supabase
import 'package:url_launcher/url_launcher.dart';
//import 'package:flutter_svg/flutter_svg.dart';
import '../screens/annonce_detail_screen.dart'; // Import de la page de détails des annonces
import 'supabase_service.dart'; // Import du service Supabase pour la recherche

class WebLandingPage extends StatefulWidget {
  const WebLandingPage({super.key});

  @override
  State<WebLandingPage> createState() => _WebLandingPageState();
}

class AppColors {
  static const Color bleuNuit = Color(0xFF1A237E);
  static const Color orangeEnergie = Color(0xFFFF8C00);
}

class _WebLandingPageState extends State<WebLandingPage> {
  // Variables pour stocker le nombre réel d'annonces
  int autoCount = 0;
  int terrainCount = 0;
  int immoCount = 0;
  int infoCount = 0;
  bool isLoading = true;

  // 🎯 Variable pour mémoriser la catégorie sélectionnée (0 = aucune, 1 = Auto, 2 = Terrains, etc.)
  int selectedCategoryId = 0;
  String selectedCategoryName = "";
  List<dynamic> selectedCategoryAnnonces = [];
  bool isLoadingAnnonces = false;

  @override
  void initState() {
    super.initState();
    _fetchSupabaseStats();
    _fetchToutesLesAnnonces(); // 👈 Charger tout au démarrage
  }

  // 🌍 Requête dynamique sur ta table "annonces"
  // 🌍 Requête dynamique corrigée pour le Web
  // 🌍 Requête dynamique simplifiée (Compatible avec toutes les versions)
  Future<void> _fetchSupabaseStats() async {
    try {
      final supabase = Supabase.instance.client;

      // On récupère simplement la liste des annonces filtrées par catégorie
      // de façon standard (Requête GET)
      final resultats = await Future.wait([
        supabase
            .from('annonces')
            .select('id')
            .eq(
              'categorie_id',
              1,
            ), // On ne demande que l'id pour que ce soit ultra léger
        supabase.from('annonces').select('id').eq('categorie_id', 2),
        supabase.from('annonces').select('id').eq('categorie_id', 3),
        supabase.from('annonces').select('id').eq('categorie_id', 4),
      ]);

      setState(() {
        // resultats[0] est une PostgrestList (une List de Maps). .length fonctionne à 100%
        autoCount = resultats[0].length;
        terrainCount = resultats[1].length;
        immoCount = resultats[2].length;
        infoCount = resultats[3].length;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      debugPrint('Erreur Supabase de Connecting World : $e');
    }
  }

  Future<void> _fetchToutesLesAnnonces() async {
    setState(() => isLoadingAnnonces = true);
    try {
      final supabase = Supabase.instance.client;
      final data = await supabase
          .from('annonces')
          .select(
            'id, titre, description, prix, localisation_nom, images, categorie_id, video_url,statut',
          )
          .order('date_creation', ascending: false);

      setState(() {
        selectedCategoryAnnonces = data;
        selectedCategoryName = "Toutes les annonces récentes";
        isLoadingAnnonces = false;
      });
    } catch (e) {
      setState(() => isLoadingAnnonces = false);
      debugPrint('Erreur de chargement initial des annonces : $e');
    }
  }

  // --- Logique finale à connecter à Supabase ---
  List<Map<String, dynamic>> _resultatsRecherche = [];
  //ignore: unused_field
  bool _estEnTrainDeRechercher = false;
  String _dernierMotCle = "";

  void _executerRecherche(String requete, BuildContext context) async {
    if (requete.trim().isEmpty) return;

    // --- 1. FERMER LA POPUP IMMÉDIATEMENT ---
    // Cela enlève la boîte de dialogue grise du premier plan
    Navigator.of(context).pop();

    setState(() {
      _estEnTrainDeRechercher = true;
      _dernierMotCle = requete;
    });

    // Appel de ton nouveau fichier de service
    SupabaseService service = SupabaseService();
    List<Map<String, dynamic>> resultats = await service.rechercherAnnonces(
      requete,
    );

    setState(() {
      _resultatsRecherche = resultats;
      _estEnTrainDeRechercher = false;
    });

    // Optionnel : Si tu veux voir dans ta console web ce que Supabase a renvoyé
    debugPrint(
      "Nombre d'articles trouvés pour '$_dernierMotCle' : ${_resultatsRecherche.length}",
    );
  }

  // --- Aide : Obtenir la couleur associée à une catégorie ---
  Color _obtenirCouleurCategorie(String? nomCategorie) {
    switch (nomCategorie?.toLowerCase()) {
      case 'voiture':
      case 'voitures':
        return const Color(0xFFFF8C00); // Orange CW
      case 'terrain':
      case 'terrains':
        return const Color(0xFF2E7D32); // Vert CW
      case 'immobilier':
        return Colors.blueGrey;
      case 'informatique':
      case 'it':
        return Colors.blue;
      default:
        return const Color(0xFF1A237E); // Bleu Nuit par défaut
    }
  }

  // --- Aide : Extraire la première image d'une annonce ---
  String _obtenirImagePrincipale(dynamic images) {
    if (images == null) return '';
    if (images is List && images.isNotEmpty) {
      return images[0].toString();
    }
    if (images is String && images.isNotEmpty) {
      // Si c'est stocké sous forme de chaîne simple ou d'URL directe
      return images;
    }
    return '';
  }

  // Permet d'utiliser ce widget directement comme une AppBar standard si besoin

  // 🌍 2. Récupération dynamique des annonces de la catégorie sélectionnée
  Future<void> _fetchAnnoncesByCategorie(int categorieId) async {
    setState(() {
      isLoadingAnnonces = true;
      selectedCategoryAnnonces = [];
    });

    try {
      final supabase = Supabase.instance.client;

      // On récupère les colonnes nécessaires de ta table 'annonces'
      final data = await supabase
          .from('annonces')
          .select(
            'id, titre, description, prix, localisation_nom, images, categorie_id,video_url',
          )
          .eq(
            'categorie_id',
            categorieId,
          ); // Optionnel : si tu as un statut pour filtrer les annonces visibles

      setState(() {
        selectedCategoryAnnonces = data;
        isLoadingAnnonces = false;
      });
    } catch (e) {
      setState(() => isLoadingAnnonces = false);
      debugPrint('Erreur de chargement des annonces : $e');
    }
  }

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

  // Permet d'ouvrir les liens externes au clic sur les boutons de contact

  // --- Fenêtre de recherche moderne (Popup) ---
  void _afficherDialogueRecherche(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final TextEditingController searchController = TextEditingController();

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 500,
            ), // Largeur max élégante sur le Web
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Que recherchez-vous ?",
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.bleuNuit,
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: searchController,
                    autofocus: true, // Ouvre le clavier directement
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Ex: Toyota, Terrain à Abidjan, PC Portable...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.orangeEnergie,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.orangeEnergie,
                          width: 2,
                        ),
                      ),
                    ),
                    onSubmitted: (valeur) {
                      _executerRecherche(valeur, context);
                    },
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Annuler",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orangeEnergie,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          _executerRecherche(searchController.text, context);
                        },
                        child: const Text("Rechercher"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color orangeCW = const Color(0xFFFF8C00);

    // 👈 AJOUTE CES 2 LIGNES ICI :
    final double width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 768;
    return Title(
      // Ce titre s'affichera dans l'onglet du navigateur
      title:
          "Connecting World | Immobilier, Véhicules & Informatique en Côte d'Ivoire",
      color: const Color(0xFFFF8C00), // Votre couleur orange de marque
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: 75, // 👈 LA CLÉ : On agrandit la hauteur de la barre !
          title: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 55, // 👈 Hauteur forcée pour le SVG
                width: 55, // 👈 Largeur explicite pour garder le ratio
                child: Image.asset('assets/logo_icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(width: 12),
              Text(
                'Connecting World',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                  color: orangeCW,
                  fontSize: 24,
                ),
              ),
            ],
          ),
          centerTitle: false,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: IconButton(
                icon: const Icon(
                  Icons.search,
                  color: AppColors.orangeEnergie,
                  size: 28,
                ),
                tooltip: 'Rechercher un article',
                onPressed: () {
                  _afficherDialogueRecherche(context);
                },
              ),
            ),
          ],
        ),

        body: SingleChildScrollView(
          child: Column(
            children: [
              // AFFICHAGE CONDITIONNEL
              if (_dernierMotCle.isNotEmpty)
                // 1. Si une recherche est active, on affiche uniquement la grille de résultats
                _buildResultatsRecherche()
              else ...[
                // ---- DEBUT DE LA SECTION A PROPOS ----
                // 🚀 1. NOUVELLE SECTION HERO RESPONSIVE SANS CRASH
                _buildHeroSection(isMobile),

                //    2. À Propos
                _buildAboutSection(),

                // 3. Filtres par secteurs / catégories
                _buildCategoriesSection(),

                // 4. Grille des annonces (Mobile ou Desktop selon la largeur)
                isMobile
                    ? _buildMobileAnnoncesGrid()
                    : _buildDesktopAnnoncesGrid(
                        isTablet: width < 1100,
                        primaryColor: const Color(0xFFFF8C00),
                      ),

                // 5. Contact
                _buildContactSection(),

                // 6. Footer
                _buildFooterSection(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ✅ SOLUTION : Utilise des contraintes explicites au lieu de Expanded
  Widget _buildHeroSection(bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 40 : 60,
        horizontal: isMobile ? 20 : 50,
      ),
      color: const Color(0xFFFAFAFA),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isMobile) {
            return Column(
              mainAxisSize: MainAxisSize.min, // 👈 Sécurité anti-expansion
              children: [
                _buildHeroText(isMobile),
                const SizedBox(height: 30),
                _buildHeroLogo(isMobile),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _buildHeroText(isMobile)),
              const SizedBox(width: 40),
              Expanded(child: _buildHeroLogo(isMobile)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroText(bool isMobile) {
    return Column(
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          'Votre marché haut de gamme en Côte d’Ivoire',
          textAlign: isMobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.bold,
            fontSize: isMobile ? 28 : 40,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 15),
        Text(
          'La plateforme d’intermédiation exclusive et sécurisée pour vos transactions d\'exception.',
          textAlign: isMobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: isMobile ? 14 : 16,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 30),
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E7D32),
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: const Text(
            'Bientôt disponible sur Google Play',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroLogo(bool isMobile) {
    return Container(
      height: isMobile ? 240 : 300,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFFF8C00).withValues(alpha: 0.3),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(child: Image.asset('assets/logo.png', fit: BoxFit.contain)),
    );
  }

  /// 🗂️ 1. SECTION CATÉGORIES (Filtres interactifs)
  Widget _buildCategoriesSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        mainAxisSize:
            MainAxisSize.min, // 👈 Bloque l'expansion verticale infinie
        children: [
          const Text(
            "Consultez notre univers d'annonces",
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 25),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Wrap(
              spacing: 20,
              runSpacing: 20,
              alignment: WrapAlignment.center,
              children: [
                _buildCategoryCard(
                  'Automobiles',
                  Icons.directions_car,
                  const Color(0xFFFF8C00),
                  autoCount,
                  1,
                ),
                _buildCategoryCard(
                  'Terrains',
                  Icons.landscape,
                  const Color(0xFF2E7D32),
                  terrainCount,
                  2,
                ),
                _buildCategoryCard(
                  'Immobilier',
                  Icons.home_work,
                  const Color(0xFFFF8C00),
                  immoCount,
                  3,
                ),
                _buildCategoryCard(
                  'Informatique',
                  Icons.computer,
                  const Color(0xFF2E7D32),
                  infoCount,
                  4,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ℹ️ 2. SECTION À PROPOS
  Widget _buildAboutSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      color: Colors.white,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'À Propos de Connecting World',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                  fontSize: 32,
                  color: Color(0xFFFF8C00),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Connecting World est votre plateforme moderne de référence conçue pour simplifier, '
                'sécuriser et dynamiser les échanges en Côte d’Ivoire. Notre mission est de connecter les '
                'opportunités avec les bonnes personnes à travers un catalogue rigoureusement sélectionné.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 16,
                  color: Colors.grey,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 50),
              Wrap(
                spacing: 30,
                runSpacing: 30,
                alignment: WrapAlignment.center,
                children: [
                  _buildAboutFeature(
                    Icons.directions_car,
                    'Véhicules',
                    'Une sélection de voitures et engins adaptés à vos besoins.',
                  ),
                  _buildAboutFeature(
                    Icons.landscape,
                    'Terrains',
                    'Des parcelles et lots sécurisés pour concrétiser vos projets.',
                  ),
                  _buildAboutFeature(
                    Icons.home,
                    'Immobilier',
                    'Des espaces de vie et professionnels prêts à vous accueillir.',
                  ),
                  _buildAboutFeature(
                    Icons.computer,
                    'Informatique',
                    'Du matériel IT et des équipements technologiques de pointe.',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAboutFeature(IconData icon, String title, String description) {
    return Container(
      width: 240, // Largeur bien définie pour le Wrap
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize
            .min, // 👈 LE FIX : Empeche l'extension verticale infinie
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 30, color: const Color(0xFF2E7D32)),
          ),
          const SizedBox(height: 15),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Montserrat', // Garde la cohérence graphique
              fontSize: 14,
              color: Colors.grey,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// 📞 3. SECTION CONTACT (3 Cartes)
  Widget _buildContactSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      color: Colors.grey[50],
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Contactez-nous',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                  fontSize: 32,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Une question ou un besoin d\'accompagnement ? Notre équipe est disponible.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 50),
              Wrap(
                spacing: 30,
                runSpacing: 30,
                alignment: WrapAlignment.center,
                children: [
                  _buildContactCard(
                    icon: Icons.phone_android,
                    title: 'Téléphone',
                    subtitle: '+225 07 07 19 02 46',
                    buttonText: 'Nous appeler',
                    onTap: () async {
                      final Uri url = Uri.parse('tel:+2250707190246');
                      if (await canLaunchUrl(url)) await launchUrl(url);
                    },
                  ),
                  _buildContactCard(
                    icon: Icons.chat_bubble_outline,
                    title: 'WhatsApp',
                    subtitle: 'Discutez en direct',
                    buttonText: 'Ouvrir WhatsApp',
                    onTap: () async {
                      final Uri url = Uri.parse('https://wa.me/2250707190246');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(
                          url,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                  ),
                  _buildContactCard(
                    icon: Icons.email_outlined,
                    title: 'Email',
                    subtitle: 'contacts@connectingworld.ci',
                    buttonText: 'Nous écrire',
                    onTap: () async {
                      final Uri url = Uri.parse(
                        'mailto:contacts@connectingworld.ci',
                      );
                      if (await canLaunchUrl(url)) await launchUrl(url);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 📞 Widget Carte de Contact
  Widget _buildContactCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 280, // Largeur fixe déjà propre pour le Wrap
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: const Color(0xFFFF8C00)),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF8C00),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              buttonText,
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 🦶 4. FOOTER D'ORIGINE
  Widget _buildFooterSection() {
    return Container(
      color: const Color(0xFF111827),
      padding: const EdgeInsets.all(40),
      width: double.infinity,
      child: const Column(
        children: [
          Text(
            'CONNECTING WORLD',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: 18,
            ),
          ),
          SizedBox(height: 10),
          Text(
            '© 2026 Connecting World - Côte d’Ivoire. Tous droits réservés.',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildResultatsRecherche() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- HEADER DE RECHERCHE ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "${_resultatsRecherche.length} ${_resultatsRecherche.length > 1 ? 'résultats' : 'résultat'} pour '$_dernierMotCle'",
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A237E),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _resultatsRecherche = [];
                    _dernierMotCle = "";
                  });
                },
                icon: const Icon(Icons.arrow_back, color: Color(0xFFFF8C00)),
                label: const Text(
                  "Retour à l'accueil",
                  style: TextStyle(
                    color: Color(0xFFFF8C00),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // --- GRILLE RESPONSIVE ---
          _resultatsRecherche.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 60.0),
                    child: Column(
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          "Désolé, aucun article ne correspond à votre recherche.",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    // Calcul dynamique du nombre de colonnes selon la largeur de la fenêtre web
                    int crossAxisCount = 4;
                    if (constraints.maxWidth < 600) {
                      crossAxisCount = 1; // Mobile
                    } else if (constraints.maxWidth < 900) {
                      crossAxisCount = 2; // Tablette
                    } else if (constraints.maxWidth < 1200) {
                      crossAxisCount = 3; // Petit écran PC
                    }

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio:
                            0.8, // Ratio hauteur/largeur de la carte
                      ),
                      itemCount: _resultatsRecherche.length,
                      itemBuilder: (context, index) {
                        final annonce = _resultatsRecherche[index];
                        final String? categorieNom =
                            annonce['categories']?['nom'];
                        final String imageUrl = _obtenirImagePrincipale(
                          annonce['images'],
                        );
                        final Color badgeColor = _obtenirCouleurCategorie(
                          categorieNom,
                        );

                        return Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              // REDIRECTION VERS DÉTAILS ANNONCE
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      AnnonceDetailScreen(annonce: annonce),
                                ),
                              );
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 1. Image de l'annonce avec badge catégorie
                                Stack(
                                  children: [
                                    Container(
                                      height: 160,
                                      width: double.infinity,
                                      color: Colors.grey.shade100,
                                      child: imageUrl.isNotEmpty
                                          ? Image.network(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                    return const Icon(
                                                      Icons.broken_image,
                                                      size: 50,
                                                      color: Colors.grey,
                                                    );
                                                  },
                                            )
                                          : const Icon(
                                              Icons.image,
                                              size: 50,
                                              color: Colors.grey,
                                            ),
                                    ),
                                    if (categorieNom != null)
                                      Positioned(
                                        top: 10,
                                        left: 10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: badgeColor,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            categorieNom,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),

                                // 2. Infos textuelles & bouton WhatsApp
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Titre + Localisation
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              annonce['titre'] ?? 'Sans titre',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.location_on,
                                                  size: 14,
                                                  color: Colors.grey,
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    annonce['ville'] ??
                                                        'Non spécifiée',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.grey,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),

                                        // Prix + Bouton WhatsApp rapide
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                "${annonce['prix'] ?? 'N/A'} FCFA",
                                                style: const TextStyle(
                                                  color: Color(0xFFFF8C00),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Material(
                                              color: const Color(0xFF25D366),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                onTap: () {
                                                  _ouvrirWhatsApp(
                                                    annonce['titre'] ?? '',
                                                  );
                                                },
                                                child: const Padding(
                                                  padding: EdgeInsets.all(6.0),
                                                  child: Icon(
                                                    Icons.chat_bubble_rounded,
                                                    color: Colors.white,
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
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
                ),
        ],
      ),
    );
  }

  // Widget de carte mis à jour pour détecter le clic et changer de style si sélectionné
  /// 💳 Widget Carte de Catégorie (Correction taille infinie + MouseRegion)
  Widget _buildCategoryCard(
    String title,
    IconData icon,
    Color accentColor,
    int count,
    int id,
  ) {
    final bool isSelected = selectedCategoryId == id;

    return SizedBox(
      width: 230, // 👈 FIX OBLIGATOIRE POUR LE WRAP : Définit la largeur fixe
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                selectedCategoryId = 0;
                selectedCategoryName = "Toutes les annonces récentes";
                _fetchToutesLesAnnonces();
              } else {
                selectedCategoryId = id;
                selectedCategoryName = title;
                _fetchAnnoncesByCategorie(id);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? accentColor : Colors.grey.shade200,
                width: isSelected ? 2.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? accentColor.withValues(alpha: 0.15)
                      : Colors.black.withValues(alpha: 0.04),
                  blurRadius: isSelected ? 12 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min, // Évite la hauteur infinie
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accentColor, size: 28),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isSelected ? accentColor : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count annonces',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageAvecBadge({
    required String imageUrl,
    required bool estDisponible,
    required bool estLocation,
  }) {
    return SizedBox(
      height: 160,
      width: double.infinity,
      child: Stack(
        children: [
          // Image en arrière-plan
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFFF3F4F6),
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: imageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(11),
                    ),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.image_not_supported,
                        size: 40,
                        color: Colors.black26,
                      ),
                    ),
                  )
                : const Center(
                    child: Icon(Icons.image, size: 50, color: Colors.black26),
                  ),
          ),

          // 🏷️ Badge dynamique d'état (Vendu / Indisponible)
          if (!estDisponible)
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: estLocation
                      ? Colors.orange.shade800
                      : Colors.red.shade700,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  estLocation ? 'INDISPONIBLE' : 'VENDU',
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 🌟 3. Nouveau design de carte pour les vraies annonces
  // 🌟 3. Design de carte mis à jour avec un bouton d'action "Contacter"
  Widget _buildAnnonceCard(dynamic annonce, Color accentColor) {
    final dynamic rawCategorie = annonce['categorie_id'];
    final String catString = rawCategorie != null
        ? rawCategorie.toString().trim()
        : '';
    final bool estInformatique = rawCategorie == 4 || catString == '4';

    final String titre = annonce['titre'] ?? 'Sans titre';
    final double prixDouble =
        double.tryParse(annonce['prix']?.toString() ?? '0') ?? 0.0;
    final int prixInt = prixDouble.toInt();

    final String prixAffichage = annonce['prix'] != null
        ? '$prixInt FCFA'
        : 'Prix sur demande';
    final String localisation = annonce['localisation_nom'] ?? 'Côte d’Ivoire';
    final String telephone = annonce['telephone'] ?? '2250707190246';

    // 🛠️ 1️⃣ DÉTECTION DU STATUT AMÉLIORÉE
    // On récupère la valeur brute du statut (vérifiez bien le nom de la colonne Supabase)
    final String statutRaw = (annonce['statut'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    // Liste des termes qui marquent un bien comme NON DISPONIBLE
    final bool estMarqueIndisponible =
        statutRaw == 'vendu' ||
        statutRaw == 'indisponible' ||
        statutRaw == 'indispo' ||
        statutRaw == 'loué' ||
        statutRaw == 'loue' ||
        statutRaw == 'inactif' ||
        statutRaw == 'occupe' ||
        statutRaw == 'occupé';

    // Si explicitement marqué indisponible -> estDisponible = false, sinon true
    final bool estDisponible = !estMarqueIndisponible;

    // 2️⃣ DÉTECTION LOCATION VS VENTE
    final String description = (annonce['description'] ?? '')
        .toString()
        .toLowerCase();
    final String titreLower = titre.toLowerCase();

    final bool estLocation =
        titreLower.contains('louer') ||
        titreLower.contains('location') ||
        description.contains('louer') ||
        description.contains('location');

    // Images
    String imageUrl = '';
    if (annonce['images'] != null) {
      if (annonce['images'] is List && (annonce['images'] as List).isNotEmpty) {
        imageUrl = annonce['images'][0].toString();
      } else if (annonce['images'] is String &&
          (annonce['images'] as String).isNotEmpty) {
        imageUrl = annonce['images'].toString();
      }
    }

    Future<void> ouvrirWhatsApp() async {
      final String message = Uri.encodeComponent(
        "Bonjour, je suis intéressé par votre annonce : '$titre' sur Connecting World.",
      );
      final String numeroPropre = telephone.replaceAll(RegExp(r'[\s+]'), '');
      final Uri whatsappUri = Uri.parse(
        "https://wa.me/$numeroPropre?text=$message",
      );

      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      }
    }

    /*
    // 💳 NOUVELLE FONCTION : Tunnel de paiement CinetPay
    Future<void> _initierPaiementCinetPay() async {
      if (prixInt <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Le prix de cet article est invalide.')),
        );
        return;
      }

      // 1. Afficher un indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              Color(0xFFFF8C00),
            ), // Orange CW
          ),
        ),
      );

      try {
        // 2. Appel de la Edge Function Supabase nommée 'initier-paiement'
        // C'est elle qui parlera à CinetPay à l'abri des erreurs CORS
        final response = await Supabase.instance.client.functions.invoke(
          'initier-paiement',
          body: {
            'annonce_id': annonce['id'],
            'amount': prixInt,
            'title': titre,
            'phone': telephone,
            'location': localisation,
          },
        );

        // Fermer l'indicateur de chargement
        if (mounted) Navigator.pop(context);

        // 3. Traitement de la réponse du serveur
        if (response.status == 200 && response.data != null) {
          final String paymentUrl = response.data['payment_url'];
          final Uri paymentUri = Uri.parse(paymentUrl);

          // 4. Redirection de l'acheteur vers le guichet sécurisé
          if (await canLaunchUrl(paymentUri)) {
            await launchUrl(paymentUri, mode: LaunchMode.externalApplication);
          } else {
            throw 'Impossible d\'ouvrir l\'onglet de paiement.';
          }
        } else {
          throw 'Erreur du serveur d\'achat (${response.status})';
        }
      } catch (e) {
        // Fermer le chargement en cas d'échec
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur lors de la préparation de l\'achat : $e'),
            ),
          );
        }
      }
    }
*/

    return InkWell(
      onTap: estDisponible
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AnnonceDetailScreen(annonce: annonce),
                ),
              );
            }
          : null,
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: estDisponible ? 1.0 : 0.85,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🖼️ IMAGE + BADGE "VENDU" OU "INDISPONIBLE"
              _buildImageAvecBadge(
                imageUrl: imageUrl,
                estDisponible: estDisponible,
                estLocation: estLocation,
              ),

              // Zone Textes et Infos
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 12,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            localisation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.lightBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      prixAffichage,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFFFF8C00),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: estInformatique
                          ? ElevatedButton.icon(
                              onPressed: estDisponible ? ouvrirWhatsApp : null,
                              icon: const Icon(Icons.chat, size: 16),
                              label: Text(
                                estDisponible
                                    ? 'Discuter sur WhatsApp'
                                    : 'Indisponible',
                                style: const TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF2E7D32),
                                side: const BorderSide(
                                  color: Color(0xFF2E7D32),
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            )
                          : OutlinedButton.icon(
                              onPressed: estDisponible ? ouvrirWhatsApp : null,
                              icon: const Icon(Icons.chat, size: 16),
                              label: Text(
                                estDisponible
                                    ? 'Discuter sur WhatsApp'
                                    : 'Indisponible',
                                style: const TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF2E7D32),
                                side: const BorderSide(
                                  color: Color(0xFF2E7D32),
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileAnnoncesGrid() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(
            'Annonces disponibles : $selectedCategoryName',
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          isLoadingAnnonces
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30.0),
                    child: CircularProgressIndicator(
                      color: const Color(0xFFFF8C00),
                    ),
                  ),
                )
              : selectedCategoryAnnonces.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text(
                      'Aucune annonce disponible.',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 1, // 📱 1 seule carte par ligne sur mobile
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    mainAxisExtent: 380,
                  ),
                  itemCount: selectedCategoryAnnonces.length,
                  itemBuilder: (context, index) {
                    final annonce = selectedCategoryAnnonces[index];
                    return _buildAnnonceCard(annonce, const Color(0xFFFF8C00));
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildDesktopAnnoncesGrid({
    required bool isTablet,
    required Color primaryColor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: 20,
        horizontal: isTablet ? 30 : 50,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Annonces disponibles : $selectedCategoryName',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.bold,
              fontSize: isTablet ? 22 : 24,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 30),
          isLoadingAnnonces
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(color: primaryColor),
                  ),
                )
              : selectedCategoryAnnonces.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text(
                      'Aucune annonce active dans cette catégorie pour le moment.',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isTablet ? 2 : 4,
                    crossAxisSpacing: 25,
                    mainAxisSpacing: 25,
                    mainAxisExtent: 380,
                  ),
                  itemCount: selectedCategoryAnnonces.length,
                  itemBuilder: (context, index) {
                    final annonce = selectedCategoryAnnonces[index];
                    return _buildAnnonceCard(annonce, primaryColor);
                  },
                ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}
