# Instinct

Addon WoW Forever (client `Interface: 16001`) pour aider en combat, avec des
fonctionnalités par classe : pour l'instant, le druide.
Ses réglages sont propres à chaque personnage.

## Barres de vie et de ressource

Deux barres sous le personnage remplacent l'affichage des ressources personnelles
de Blizzard : des barres plates à fine bordure noire, qui glissent vers leur
nouvelle valeur, avec le pourcentage à gauche et la valeur à droite, en
Liberation Sans en gras (taille 13 par défaut), avec une fine ombre portée pour
rester lisibles sur les couleurs claires.
La barre de ressource suit la forme : mana, énergie (chat, en jaune doré, plus
sombre que celui de Blizzard) ou rage (ours).

Au-dessus, à l'écart, une barre montre la vie de la cible tant qu'il y en a une,
avec son portrait à gauche pour savoir ce qui est ciblé, et sa couleur selon sa
réaction : rouge (hostile), doré (neutre), vert (amical), gris
si elle est morte ou déjà prise par un autre joueur (ni butin ni expérience).
Elle ne se cache pas hors combat.

En forme de chat ou d'ours, une barre de mana s'ajoute en dessous (druides).
En forme de chat, les points de combo s'affichent dans la barre de la cible :
des segments rouges bordés de noir le long de son bord inférieur, seulement
ceux qu'elle porte (rien sans point de combo).

Hors combat depuis 30 secondes (délai réglable, et masquage désactivable dans
les options), chaque barre disparaît dès qu'elle est au
repos : vie, mana et énergie pleines, rage vide. Une barre revient dès qu'elle
bouge (dégâts, sort lancé), et toutes reviennent en combat, pendant Idées claires
et quand elles sont déverrouillées (mode Édition ou `/inst unlock`). Chaque barre se cache seule :
le jeu ne laisse pas les addons comparer ces valeurs, même hors combat (voir
plus bas), donc il ne peut pas les cacher toutes ensemble.

## Réglages et déplacement

Les réglages sont dans **Options > AddOns > Instinct**, ou avec `/inst` (hors
combat) : largeur et hauteur des barres, taille du texte, affichage du
pourcentage et de la valeur, masquage des barres pleines hors combat et son
délai (de 5 à 120 s). Ils s'appliquent tout de suite et sont propres à
chaque personnage. Si un réglage a changé, les barres se réaffichent à la
fermeture des options, le temps du délai choisi, pour voir le résultat.

Pour déplacer les barres, ouvrez le **mode Édition** de Blizzard (Échap > Mode
Édition) : elles se teintent en bleu et se déplacent au clic gauche maintenu sur
la vie ou la ressource, comme le reste de l'interface. La barre de la cible et
celle de mana suivent. `/inst unlock` fait de même sans le mode Édition, puis
`/inst lock` les fige ; `/inst reset` les remet à leur place d'origine. La position
est gardée pour chaque personnage.

Au chargement, Instinct désactive l'option de Blizzard
« Afficher les ressources personnelles » (Options > Combat), ainsi que la case
du même nom dans la fenêtre du mode Édition : sans cela, le mode Édition
montrerait encore le bloc de Blizzard à côté de celui d'Instinct. Si ce bloc y est
encore la première fois, tapez `/reload`.
Si vous désactivez Instinct, réactivez l'option dans Options > Combat, puis la
case dans le mode Édition, pour retrouver les barres de Blizzard.

## Idées claires (Augure de clarté), druides

Tant que le buff **Idées claires** est actif :

- la barre de ressource passe en bleu clair ;
- une icône à gauche des barres montre le temps restant (15 s).

À chaque nouveau proc, l'icône pulse et un son est joué.

## Écorce et Innervation, druides

À droite des barres, deux icônes lancent un sort sur vous d'un clic gauche (le
jeu quitte lui-même la forme de chat ou d'ours si le sort le demande) :

- **Écorce**, à côté de la barre de vie ;
- **Innervation**, à côté de la barre de ressource : pâle tant que le mana est
  à 15 % ou plus, bien visible en dessous.

Une icône est grise pendant le temps de recharge de son sort, et n'apparaît
qu'une fois le sort appris chez le maître des druides (Innervation au niveau 40,
Écorce au niveau 44).

En combat, le jeu ne laisse un addon ni afficher, ni cacher, ni déplacer un
bouton qui lance un sort : les icônes restent donc toujours à leur place, et
seule l'opacité d'Innervation suit le mana. Pour la même raison, `/inst unlock`,
`/inst lock` et `/inst reset` ne marchent que hors combat.

## Installation

```sh
./install.sh
```

Le script copie le dossier `Instinct/` dans
`C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`.
Ensuite, tapez `/reload` en jeu. Si un fichier a été ajouté (dans `Instinct.toc`
ou la police), relancez le jeu : il ne voit les nouveaux fichiers qu'au
démarrage. D'ici là, les barres gardent la police du jeu.

## Commandes

`/instinct` fonctionne aussi à la place de `/inst`.

| Commande       | Effet |
|----------------|-------|
| `/inst`        | ouvre les réglages d'Instinct (hors combat) |
| `/inst help`   | liste les commandes |
| `/inst unlock` | permet de déplacer les barres au clic gauche (hors combat) |
| `/inst lock`   | verrouille les barres à leur place (hors combat) |
| `/inst reset`  | remet les barres à leur place par défaut (hors combat) |
| `/inst test`   | simule un proc d'Idées claires pendant 15 s |
| `/inst sound`  | active ou coupe le son des procs |
| `/inst debug`  | diagnostic (Augure de clarté, Écorce, Innervation, valeurs cachées, masquage des barres), puis note les procs dans le chat |

## Le combat et les « valeurs secrètes »

WoW Forever tourne sur le client Midnight. Le jeu cache certaines valeurs aux
addons (« valeurs secrètes »).

- **Vie et ressource** : elles sont cachées en permanence, même hors combat.
  Elles sont passées telles quelles aux barres et au texte, qui les acceptent :
  les barres fonctionnent donc aussi en combat. Pour cacher une barre pleine,
  le jeu transforme lui-même sa valeur en opacité, à travers une courbe.
- **Mana pour Innervation** : comme pour les barres, le jeu transforme lui-même
  le mana en opacité de l'icône.
- **Points de combo** : ils peuvent être cachés aussi. Chaque segment est une
  petite barre que le jeu remplit lui-même selon leur nombre, sans que l'addon
  ait à le lire.
- **Idées claires** : en combat, le jeu cache les auras aux addons. Mais le coût
  des sorts reste visible, et Idées claires rend le prochain sort gratuit.
  L'addon considère donc le buff actif tant que Toucher guérisseur ne coûte rien.
  Le temps restant affiché part de 15 s au moment du proc.

## Licences

Le code d'Instinct est sous licence MIT : voir `LICENSE`.

Les textes des barres utilisent Liberation Sans Bold (`Instinct/Fonts/`), de Red Hat,
sous licence SIL Open Font License 1.1 : voir
`Instinct/Fonts/LiberationSans-LICENSE.txt`.
