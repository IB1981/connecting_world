import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/colors.dart';

class AjouterAnnonceScreen extends StatefulWidget {
  const AjouterAnnonceScreen({super.key});

  @override
  State<AjouterAnnonceScreen> createState() => _AjouterAnnonceScreenState();
}

class _AjouterAnnonceScreenState extends State<AjouterAnnonceScreen> {
  final _formKey = GlobalKey<FormState>();

  // Contrôleurs de texte pour récupérer ce que l'utilisateur tape
  final TextEditingController _titreController = TextEditingController();
  final TextEditingController _prixController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String? _universSelectionne;
  final List<File> _imagesSelectionnees =
      []; // Liste des fichiers images locaux
  final ImagePicker _picker = ImagePicker();

  // Liste des catégories disponibles
  final List<String> _categories = [
    'Immobilier',
    'Voiture',
    'Terrain',
    'Informatique',
  ];

  // Fonction pour aller chercher des images dans la galerie du téléphone
  Future<void> _choisirImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        // On transforme les XFile en File classiques pour Flutter
        _imagesSelectionnees.addAll(images.map((img) => File(img.path)));
      });
    }
  }

  @override
  void dispose() {
    _titreController.dispose();
    _prixController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Publier une annonce',
          style: TextStyle(
            color: AppColors.bleuNuit,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.bleuNuit),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. CHAMP TITRE
              TextFormField(
                controller: _titreController,
                decoration: InputDecoration(
                  labelText: "Titre de l'annonce",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? "Veuillez entrer un titre"
                    : null,
              ),
              const SizedBox(height: 16),

              // 2. CHAMP PRIX
              TextFormField(
                controller: _prixController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Prix (FCFA)",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? "Veuillez entrer un prix"
                    : null,
              ),
              const SizedBox(height: 16),

              // 3. DROPDOWN UNIVERS
              DropdownButtonFormField<String>(
                initialValue: _universSelectionne,
                hint: const Text("Choisir un univers"),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _categories.map((cat) {
                  return DropdownMenuItem(value: cat, child: Text(cat));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _universSelectionne = value;
                  });
                },
                validator: (value) =>
                    value == null ? "Veuillez choisir un univers" : null,
              ),
              const SizedBox(height: 16),

              // 4. CHAMP DESCRIPTION
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: "Description du bien",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? "Veuillez entrer une description"
                    : null,
              ),
              const SizedBox(height: 24),

              // 5. ZONE DE SÉLECTION DES IMAGES
              const Text(
                "Photos du bien",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.bleuNuit,
                ),
              ),
              const SizedBox(height: 10),

              // Grille pour afficher un aperçu des photos sélectionnées
              Row(
                children: [
                  // Bouton "+" pour ajouter des photos
                  GestureDetector(
                    onTap: _choisirImages,
                    child: Container(
                      height: 80,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(
                        Icons.add_a_photo_rounded,
                        color: AppColors.orangeEnergie,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Aperçu des images sélectionnées
                  Expanded(
                    child: SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _imagesSelectionnees.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    _imagesSelectionnees[index],
                                    height: 80,
                                    width: 80,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _imagesSelectionnees.removeAt(index);
                                      });
                                    },
                                    child: const CircleAvatar(
                                      radius: 10,
                                      backgroundColor: Colors.red,
                                      child: Icon(
                                        Icons.close,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),

              // BOUTON DE VALIDATION FINAL
              // BOUTON DE VALIDATION FINAL CONNECTÉ À SUPABASE
              // BOUTON DE VALIDATION FINAL CORRIGÉ ET 100% SÉCURE
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      if (_imagesSelectionnees.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Veuillez ajouter au moins une photo",
                            ),
                          ),
                        );
                        return;
                      }

                      // --- SÉCURITÉ LINTER : ON CAPTURE LES GESTIONNAIRES ICI ---
                      final navigator = Navigator.of(context);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);

                      // Affichage du cercle de chargement
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.orangeEnergie,
                          ),
                        ),
                      );

                      try {
                        final supabase = Supabase.instance.client;
                        List<String> urlsTelechargees = [];

                        // --- ÉTAPE 1 : ENVOI DES IMAGES ---
                        for (var i = 0; i < _imagesSelectionnees.length; i++) {
                          File fichierImage = _imagesSelectionnees[i];
                          String nomFichier =
                              "${DateTime.now().millisecondsSinceEpoch}_$i.jpg";

                          await supabase.storage
                              .from('image_annonce')
                              .upload(nomFichier, fichierImage);

                          final String urlPublique = supabase.storage
                              .from('image_annonce')
                              .getPublicUrl(nomFichier);
                          urlsTelechargees.add(urlPublique);
                        }
                        // --- ÉTAPE 2 : CONVERSION DE L'UNIVERS EN ENTIER (ID) ---
                        int universId = 1; // Valeur par défaut (ex: Immobilier)

                        if (_universSelectionne == 'Immobilier') {
                          universId = 3;
                        } else if (_universSelectionne == 'Voiture') {
                          universId = 1;
                        } else if (_universSelectionne == 'Terrain') {
                          universId = 2;
                        } else if (_universSelectionne == 'Informatique') {
                          universId = 4;
                        }
                        // --- ÉTAPE 2 : INSERTION DE L'ANNONCE ---
                        await supabase.from('annonces').insert({
                          'titre': _titreController.text.trim(),
                          'prix': int.parse(_prixController.text.trim()),
                          'categorie_id': universId,
                          'description': _descriptionController.text.trim(),
                          'images': urlsTelechargees,
                        });

                        // SÉCURITÉ DU STATE : On vérifie si l'écran est toujours affiché
                        if (!mounted) return;

                        // On ferme le cercle de chargement en utilisant le navigator capturé
                        navigator.pop();

                        // Message de succès et retour à l'accueil
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text("Annonce publiée avec succès ! 🎉"),
                          ),
                        );
                        navigator.pop(); // Retour à l'écran précédent
                      } catch (erreur) {
                        if (!mounted) return;

                        // En cas de pépin, on ferme le chargement et on affiche l'erreur
                        navigator.pop();

                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              "Erreur lors de la publication : $erreur",
                            ),
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orangeEnergie,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Publier l'annonce",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
