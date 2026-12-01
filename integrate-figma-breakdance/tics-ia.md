# Tics d'IA à éviter

À consulter quand **le Figma est muet** : section à concevoir sans maquette, état responsive non dessiné, contenu de démo à poser. Ces règles servent à trancher, jamais à corriger une maquette : si le Figma montre un de ces motifs, il reste tel quel, sauf le maximum de 3 colonnes (SKILL.md). **Priorité : fiche projet et sections validées par Thomas, puis ce tableau.** Une section validée se reprend telle quelle, même si elle répète un motif listé ici.

Source : section « AI TELLS » de [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill) (MIT), reformulée pour Breakdance.

| Tic | Cible à viser |
|---|---|
| Rangée de trois cartes identiques par défaut | Composer selon le contenu : zigzag texte et image, grille asymétrique avec un bloc en `span 2`, ou carrousel dès 4 éléments |
| Surtitres numérotés (« 01 / Services », « Étape 1, Étape 2 ») | Un surtitre qui nomme le sujet en clair. Pour un processus, le libellé est le verbe de l'étape (« Mesurer », « Poser ») |
| Petite phrase méta sous un titre de section | Surtitre, titre, texte : trois niveaux suffisent |
| Pastilles de couleur devant chaque item de liste ou de menu | Une pastille seulement quand elle porte un état réel (ouvert, complet) |
| Étiquettes posées sur les photos, légendes faussement artistiques | La photo seule, ou une légende fonctionnelle sous l'image |
| Fausse interface montée en Div pour simuler une capture d'écran | Une vraie capture fournie par le client, un visuel demandé, ou pas d'aperçu |
| Indicateur « Scroll » ou souris animée en bas du hero | Le hero s'arrête, le contenu suivant dépasse légèrement pour inviter au défilement |
| Halos néon, texte en dégradé, noir pur `#000` | Fond de surface selon le site (bordure ou ombre seulement si le site en utilise), texte en couleur de palette, noir doux de la palette |
| H1 géant qui crie | Hiérarchie portée par le preset (graisse, couleur) dans l'échelle du design system |
| Filet en haut et en bas de chaque ligne d'une liste | Un seul séparateur entre les lignes, ou aucun si l'espacement suffit |
| Contenu de démo générique (« Jean Dupont », « 99,99 % », « Acme », « révolutionnez ») | Noms belges plausibles et verbes concrets du métier du client. Aucun chiffre inventé : seulement ceux fournis par le client, sinon un emplacement visiblement provisoire. Dès qu'un tiers a accès à l'admin, tout le contenu inventé passe en lorem ipsum |
| Surtitre posé au-dessus de chaque titre de section | En poser seulement là où le Figma ou le site en a déjà ; sinon le titre seul suffit. Au-delà d'un surtitre pour trois sections, le rythme devient un gabarit |
| Plus de deux sections d'affilée en « image d'un côté, texte de l'autre » | Casser la série au troisième coup : section pleine largeur, grille, carrousel ou bloc empilé |
| Deux sections de la même page construites sur le même modèle | Une mise en page par section, **sauf section reprise d'une section validée** |
| Deux bandeaux défilants sur une page | Un seul `LogoList` animé par page, là où il sert vraiment |
| Grille avec une case vide ou une carte de remplissage | Autant de cases que de contenus : 5 éléments, 5 cases (2 + 3, ou 1 grand + 4) |
| Libellé de catégorie sous chaque logo d'une rangée de logos | Les logos seuls, le nom de la marque en `alt` |
| Témoignage de six lignes, signé d'un prénom seul | Trois lignes maximum (couper l'extrait), signé nom, fonction et entreprise |
| Effets répartis partout « pour faire designé » | Une seule audace par page (un visuel, une typo, une forme) ; tout le reste reste calme. Avant de livrer, retirer un accessoire |
| Formules d'IA « jolies » qui ne veulent rien dire (métaphores forcées, fausse modestie, jeux de mots bancals) | Relire chaque texte affiché ; au moindre doute, une phrase simple et fonctionnelle. Un texte banal vaut mieux qu'un texte « mignon » faux |
| Tiret cadratin ou point médian comme séparateur dans les textes affichés | Virgule, deux-points, point, retour à la ligne ou colonnes |
