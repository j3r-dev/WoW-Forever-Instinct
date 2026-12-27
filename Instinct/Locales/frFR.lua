-- French strings. Same keys as enUS.lua; a missing key stays in English.
local _, ns = ...

if GetLocale() ~= "frFR" then return end

local L = ns.L
for key, text in pairs({
    PREFIX = "|cffff7d0aInstinct|r : ",

    USAGE = "commandes : /inst (options), /inst unlock (déplacer les barres, ou le mode Édition), /inst lock, "
        .. "/inst reset (remettre les barres à leur place), /inst test (simuler les procs d'Idées claires et d'Éclipse), "
        .. "/inst sound (son activé ou non), /inst diag (diagnostic)",
    DRUID_ONLY = "cette commande est réservée aux druides.",
    BLIZZARD_BARS_OFF = "les barres d'Instinct remplacent celles de Blizzard : « %s » a été désactivé (Options > Combat).",
    BLIZZARD_EDIT_MODE_OFF = "le mode Édition ne montre plus que les barres d'Instinct, plus celles de Blizzard (/reload si elles y sont encore).",
    UNLOCKED  = "barres déverrouillées : faites-les glisser avec le clic gauche, puis /inst lock.",
    LOCKED    = "barres verrouillées.",
    RESET     = "barres remises à leur place par défaut.",
    SOUND_ON  = "son activé.",
    SOUND_OFF = "son désactivé.",
    DIAG_ON   = "diagnostic activé (version %s) : événements notés dans le chat jusqu'au prochain /inst diag.",
    DIAG_OFF  = "diagnostic désactivé.",
    OPTIONS_IN_COMBAT = "les options ne s'ouvrent que hors combat.",
    MOVE_IN_COMBAT = "les barres ne se déverrouillent, verrouillent ou replacent que hors combat.",

    SECTION_BARS = "Barres",
    OPTION_WIDTH = "Largeur des barres",
    OPTION_HEIGHT = "Hauteur des barres",
    OPTION_FONT_SIZE = "Taille du texte",
    OPTION_SHOW_PERCENT = "Afficher le pourcentage",
    OPTION_SHOW_VALUE = "Afficher la valeur",
    OPTION_LOW_HEALTH = "Liseré de vie basse sous",
    OPTION_LOW_HEALTH_TOOLTIP = "Un liseré rouge entoure la barre de vie tant que votre vie est sous ce seuil.",
    SECTION_HIDING = "Hors combat",
    OPTION_HIDE = "Cacher les barres pleines hors combat",
    OPTION_HIDE_DELAY = "Délai après le combat",
    SECTION_TARGET = "Cible",
    OPTION_TARGET_WIDTH = "Largeur de la barre de la cible",
    OPTION_TARGET_WIDTH_TOOLTIP = "Par rapport à la largeur de vos barres : plus large, on la distingue d'un coup d'œil.",
    OPTION_ONLY_MY_DEBUFFS = "N'afficher que mes altérations",
    OPTION_ONLY_MY_DEBUFFS_TOOLTIP = "Masque sur la cible les altérations que vous n'avez pas posées. Ses améliorations restent toutes affichées.",
    SECTION_DRUID = "Druide",
    OPTION_SOUND = "Son des procs",
    OPTION_SOUND_TOOLTIP = "Joue un son à chaque nouveau proc d'Idées claires ou d'Éclipse. /inst sound fait de même.",
    OPTION_CLEARCASTING = "Alerte Idées claires",
    OPTION_CLEARCASTING_TOOLTIP = "Tant qu'Idées claires (Augure de clarté) est actif : la barre de ressource devient bleu clair, et son icône s'affiche à gauche des barres.",
    OPTION_ECLIPSE = "Alerte Éclipse",
    OPTION_ECLIPSE_TOOLTIP = "Tant que des charges d'Éclipse d'une Colère sont actives, c'est le moment de Feu stellaire : le mana devient violet, et l'icône de Feu stellaire s'affiche à gauche des barres.",
    OPTION_SPELL_CLICKS = "Écorce et Innervation d'un clic sur les barres",
    OPTION_SPELL_CLICKS_TOOLTIP = "Un clic gauche sur la barre de vie vous lance Écorce, sur la barre de mana Innervation.",
    OPTION_INNERVATE_MANA = "Liseré d'Innervation sous",
    OPTION_INNERVATE_MANA_TOOLTIP = "Un liseré doré entoure la barre de mana tant qu'Innervation est prête et que votre mana est sous ce seuil.",
    SECONDS = "%d s",
    PERCENT = "%d %%",
}) do
    L[key] = text
end
