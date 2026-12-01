# Recette avant mise en ligne

À dérouler sur la **page servie**, dans le navigateur, une fois `audit.sh` et `contrast.sh` passés. Chaque point se constate au clavier, à la souris, dans le DOM rendu ou en émulation : aucun ne demande de lire le code source.

Le Figma reste la source de vérité. Si un point entre en conflit avec la maquette, la maquette gagne et le point devient une remarque à soumettre à Thomas, jamais une correction appliquée d'office.

Terminé quand chaque point est coché ou noté « sans objet » dans le rapport, à chaque largeur où il s'applique.

Source : règles adaptées de [vercel-labs/web-interface-guidelines](https://github.com/vercel-labs/web-interface-guidelines) (MIT).

## Accessibilité et structure

1. **Un seul `h1`**, puis des niveaux qui se suivent sans saut (`h2` puis `h3`). Le tag suit la sémantique, le visuel vient du preset.
2. **Lien d'évitement** présent en tête de page, libellé en français, et qui mène bien au contenu.
3. **Bouton icône seule** : il porte un nom accessible (`aria-label`), en français.
4. **Images** : `alt` descriptif sur les images porteuses de sens, `alt=""` sur les décoratives.
5. **Action = `<button>`, navigation = `<a href>`**. Un lien s'ouvre au Ctrl+clic et au clic molette.
6. **Zoom autorisé** : la balise viewport accepte le pincement (pas de `user-scalable=no` ni de `maximum-scale=1`).
7. **Cartes côte à côte alignées** : titres, prix et boutons d'une même rangée démarrent à la même hauteur ; le bouton de chaque carte est calé en bas.
8. **Menu desktop sur une ligne** à 1280 et 1119, hauteur de header de 80 px maximum.
9. **Hero** : à 1440 et 1280, le bouton principal est visible sans défiler.

## Clavier et focus

10. **Parcours Tab complet** : chaque lien, bouton, champ, onglet et accordéon s'atteint au clavier, dans l'ordre de lecture.
11. **Focus visible** sur chaque élément interactif, avec un contraste suffisant sur son fond réel.
12. **Header collant** : il laisse visible l'élément qui a le focus et la cible d'une ancre.
13. **Menu mobile, modale, popup** : ils s'ouvrent et se ferment au clavier (Entrée, Échap).

## Formulaires

14. **Chaque champ a un libellé** cliquable qui donne le focus au champ. Le placeholder montre un exemple, il ne remplace pas le libellé.
15. **Bon type de champ** : `email`, `tel`, `url`, ce qui ouvre le bon clavier sur mobile, et `autocomplete` renseigné (nom, email, téléphone).
16. **Le collage fonctionne** dans tous les champs.
17. **Erreurs** affichées à côté du champ concerné, en français, avec la façon de corriger. Soumission testée à vide puis avec un email invalide.
18. **Case à cocher et radio** : le libellé et la case forment une seule zone cliquable, sans zone morte.
18 bis. **Pas de case RGPD obligatoire** sur un formulaire de contact, devis ou réservation : une phrase d'information près du bouton, avec lien vers la politique de confidentialité, suffit (art. 6.1.b). Seule la case newsletter reste, décochée. Sur un site client, une case requise a fait refuser plus d'un tiers des envois.

## Tactile, contraste et survol

19. **Cibles tactiles** d'au moins 44 px en mobile (`audit.sh` ne remonte que sous 32 px : vérifier à l'œil les liens du footer et les icônes sociales).
20. **Contraste** : texte courant 4,5:1 et gros texte 3:1, y compris sur photo et sur les slides de carrousel listées par `contrast.sh`.
21. **Survol et focus** : chaque bouton et lien a un état de survol visible, au moins aussi contrasté que l'état au repos.
22. **Une seule couleur d'action sur toute la page** : la même du hero au footer. Aucune couleur hors palette apparue en cours de page (badge, pastille, lien).
23. **Une seule échelle de rayons** : chaque arrondi vient des tokens `--radius-*` du site ; pas de bouton pilule à côté de cartes à angles vifs sans règle écrite.

## Typographie et contenu

24. **Points de suspension** en `…`, guillemets français `« »` avec espaces insécables, espace insécable avant `: ; ! ?` et entre un nombre et son unité.
25. **Texte long** : un mot long, un titre traduit ou un email ne déborde pas de sa colonne en 390 px.
26. **Titres** sans mot orphelin sur la dernière ligne (`text-wrap: balance` dans `customTypography.advanced`).
27. **Une intention, un libellé** : tous les boutons qui mènent au même endroit portent le même texte (menu, hero, footer). « Contact », « Parlons-en » et « Demander un devis » vers la même page = choisir un seul libellé. Une action garde son nom jusqu'au message de confirmation (« Envoyer » puis « Message envoyé »).
28. **Libellé de bouton sur une ligne** en desktop (1440 et 1280) : s'il passe à la ligne, raccourcir le libellé (3 mots maximum) plutôt que rétrécir la police.
29. **Italique avec jambage** (g, j, p, q, y) dans un grand titre : interligne d'au moins 1,1, sinon le jambage est coupé.

## Images et mouvement

30. **Images avec `width` et `height`** : la page ne saute pas pendant le chargement. Les images sous la ligne de flottaison sont en `loading="lazy"`.
31. **Mouvement réduit** : avec `prefers-reduced-motion: reduce` émulé, les animations d'entrée, les marquees et les autoplays s'arrêtent ou s'adoucissent.
32. **Défilement automatique de plus de 5 s** (carrousel, `LogoList`) : il s'arrête au survol ou propose une pause.
