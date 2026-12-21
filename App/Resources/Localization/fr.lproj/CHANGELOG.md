# Nouveautés

## [2.2.1] — 2026-12-21

- Ajoute une option de déverrouillage automatique après une connexion réussie au premier plan, lorsque la trottinette sélectionnée est à l’arrêt.
- Le code PIN de déverrouillage reste prioritaire. L’option se désactive lorsqu’un PIN ou la demande de verrouillage est activé.

## [2.2.0] — 2026-12-21

- Ajoute une activité en direct personnalisable sur la Dynamic Island et l’écran verrouillé pendant la connexion à la trottinette.
- Choisissez parmi neuf mesures pour les emplacements gauche, droite et agrandi, avec la couleur d’accent de l’app en option. Les mesures trop anciennes sont masquées.

## [2.1.11] — 2026-12-20

- Ajoute une demande de verrouillage à la connexion au premier plan, avec confirmation que la trottinette est à l’arrêt avant de verrouiller le moteur.

## [2.1.10] — 2026-12-11

- Enregistre les dernières pressions mesurées au manomètre à l’avant et à l’arrière, avec la date du contrôle pour chaque trottinette.
- Affiche, configure et relance par Bluetooth le rappel de contrôle des pneus intégré à la 5 Pro.

## [2.1.9] — 2026-12-05

- La barre d’onglets s’actualise immédiatement quand on affiche ou masque ses titres.

## [2.1.8] — 2026-12-05

- Un réglage d’apparence permet d’afficher les titres des onglets ou seulement leurs icônes dans la barre Liquid Glass.

## [2.1.7] — 2026-12-05

- Corrige l’autonomie qui restait vide quand la trottinette publiait son kilométrage par paliers de 100 mètres. Le calcul peut aussi s’appuyer sur ces paliers quand l’état de mouvement est absent.

## [2.1.6] — 2026-12-04

- L’accueil affiche la capacité de batterie restante en mAh, telle que la rapporte le BMS de la trottinette.
- L’accueil estime l’autonomie restante à partir de la consommation et de la distance mesurées pendant le trajet. L’estimation s’affiche après au moins 90 secondes de déplacement et 500 mètres mesurés.
- L’accueil affiche le signal Bluetooth mesuré en dBm et sous forme de barres lorsque la trottinette est connectée.
- Les libellés de puissance, de consommation et de recharge de la batterie s’affichent désormais en français lorsque cette langue est sélectionnée.
- Les textes et les icônes des boutons principaux Liquid Glass restent lisibles avec les accents clairs, y compris le blanc.

## [2.1.4] — 2026-12-03

- **Trajets** utilise le titre de navigation natif et le sélecteur Liquid Glass d’iOS. Le passage entre les deux sections conserve son fondu.
- Les interrupteurs et les fenêtres utilisent les matériaux d’iOS. Les commandes et les indicateurs sélectionnés du tableau de bord utilisent du Liquid Glass teinté.

## [2.1.3] — 2026-12-03

- Le titre **Trajets** reste au-dessus du défilement. Le passage entre **Trajets** et **Performances** utilise un fondu et respecte le réglage **Réduire les animations**.
- La couleur choisie s’applique aux sélections, aux commandes, aux jauges et aux graphiques. Les courbes superposées se distinguent par leur tracé.

## [2.1.2] — 2026-12-03

- La barre passe à quatre onglets. Dans **Trajets**, basculez entre les enregistrements et les **Performances** en direct. L’ordre des autres onglets reste personnalisé.

## [2.1.1] — 2026-12-03

- Ajout des niveaux de lissage Très fort (12 s) et Ultra fort (24 s) pour les courbes des trajets et des performances en direct. Le curseur et les exports gardent les mesures d’origine.

## [2.1.0] — 2026-12-03

### Trajets et réglages

- Solta5 commence à enregistrer dès que la trottinette connectée se déplace et garde aussi quelques secondes avant le départ. Terminez la capture vous-même ou laissez l’app la terminer après un arrêt ou une perte de connexion.
- Dans **Trajets → Trajets récents**, consultez, sauvegardez ou ignorez une capture. Solta5 garde jusqu’à 12 trajets récents sur l’iPhone pendant sept jours maximum. Les trajets sauvegardés ont leur propre rubrique.
- La connexion, la conduite, la gestion des trottinettes et du compte, la sécurité et les diagnostics ont chacun leur écran de réglages. La capture automatique est activée par défaut et peut être désactivée dans les réglages de conduite.

## [2.0.0] — 2026-12-01

### Graphiques et langue

- Zoomez sur les courbes d’un trajet, puis parcourez sa chronologie. Le graphique des performances en direct peut aussi afficher un intervalle plus court.
- Choisissez un lissage désactivé, léger ou fort. Le curseur affiche les valeurs d’origine et les coupures restent visibles.
- Solta5 est disponible en français et en anglais. La langue de l’application se règle dans les réglages iOS.

## [1.10.0] — 2026-12-01

### Analyse des trajets

- Consultez un résumé des mesures disponibles et comparez plusieurs courbes sur la même chronologie.
- Exportez vos mesures horodatées en CSV et JSON Lines dans un ZIP contenant aussi un manifeste et un guide.
- Supprimez un trajet enregistré après confirmation.

### Bluetooth

- La lecture en arrière-plan est activée par défaut pour la trottinette connectée, même hors enregistrement. L’application continue à traiter les événements Bluetooth transmis par iOS, y compris lorsque l’écran est verrouillé.

## [1.9.0] — 2026-12-01

### Apparence

- Choisissez une couleur d’accent sRVB, le style et l’intensité du Liquid Glass et l’ordre des onglets. Les boutons du tableau de bord utilisent les composants natifs et les libellés s’adaptent pour rester lisibles.

### Enregistrement

- Enregistrez un trajet depuis l’onglet **Trajets**. Retrouvez hors ligne les graphiques et toutes les mesures reçues.
- En arrière-plan, les mesures continuent d’être enregistrées lorsque iOS transmet les événements Bluetooth. Une reconnexion à la même trottinette peut reprendre l’enregistrement.
- Les mesures complètes restent consultables après une interruption. Le graphique laisse des coupures là où les données manquent.

## [1.8.0] — 2026-11-29

- L’onglet **Performances** affiche la puissance batterie, la vitesse moyenne et une estimation de l’échauffement moteur. Le graphique couvre les deux dernières minutes et garde les pics de la session après la déconnexion.
- Les notes de version sont consultables hors ligne. Le bouton de déconnexion utilise le rouge pour le texte et l’icône.
- Les lectures Bluetooth prioritaires s’intercalent entre les commandes. Une notification plus ancienne ne remplace plus une mesure récente.

## [1.7.0] — 2026-11-27

- Le tableau de bord affiche le pourcentage de batterie transmis par la trottinette, ainsi que la puissance, la tension et le courant corrigés. Le modèle estime les pertes thermiques et la hausse de température.
- Les principales mesures se mettent à jour indépendamment et signalent les données trop anciennes. Les notifications Bluetooth accélèrent l’actualisation.
- Quatorze réglages d’apparence permettent de personnaliser le tableau de bord et la navigation. L’aperçu reflète les choix immédiatement.

## [1.6.0] — 2026-10-22

- Le mode X réservé est disponible depuis l’accueil et le mode conduite.
- La trottinette détermine si elle accepte les changements de réglage en cours de trajet.

## [1.5.1] — 2026-10-22

- L’authentification Bluetooth retrouve un échange plus fiable. Les étapes sont visibles dans **Réglages → Diagnostics → Activité**.

## [1.5.0] — 2026-10-22

- Ajout des informations de la puce Bluetooth, de la version des micrologiciels, du calcul d’autonomie, de la capacité de la batterie et de la durée totale de charge.
- Les options développeur ajoutent des protocoles de diagnostic et des réglages expérimentaux avec confirmation.

## [1.4.0] — 2026-10-22

- Les interrupteurs utilisent le Liquid Glass. Les outils développeur incluent un explorateur de propriétés.
- L’authentification avance dès que la réponse attendue arrive, ce qui réduit le délai de connexion.

## [1.3.0] — 2026-10-18

- Nouveau tableau de bord et nouvelle barre d’onglets Liquid Glass, avec l’état de la trottinette à portée de main.
- L’onglet **Trottinette** regroupe les réglages, les informations de batterie et les données de l’appareil. L’onglet **Trajets** garde le dernier journal disponible hors ligne.
- L’assistant de première connexion guide l’ajout d’une trottinette. Les vitesses et les distances s’affichent dans l’unité choisie.

## [1.2.0] — 2026-10-18

- Les trottinettes partagées protégées par un code PIN Mi Home peuvent être ajoutées depuis l’application.
- Les réglages sont accessibles depuis la barre d’onglets Liquid Glass.

## [1.1.0] — 2026-10-18

- Amélioration de la connexion Xiaomi par mot de passe, du CAPTCHA et de la vérification d’identité par SMS ou e-mail.
- Ajout de la connexion automatique, du régulateur, du feu arrière et du verrouillage depuis le tableau de bord.
- Le journal de connexion et les délais Bluetooth facilitent le diagnostic.

## [1.0.0] — 2026-10-17

- Première version iOS de Solta5 pour Xiaomi Scooter 5 Pro. Connexion au compte Xiaomi, affichage de la télémétrie Bluetooth, commandes principales et mode conduite plein écran.
