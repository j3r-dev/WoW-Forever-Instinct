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
    SECTION_HIDING = "Hors combat",
    OPTION_HIDE = "Cacher les barres pleines hors combat",
    OPTION_HIDE_DELAY = "Délai après le combat",
    SECTION_TARGET = "Cible",
    OPTION_ONLY_MY_DEBUFFS = "N'afficher que mes altérations",
    OPTION_ONLY_MY_DEBUFFS_TOOLTIP = "Masque sur la cible les altérations que vous n'avez pas posées. Ses améliorations restent toutes affichées.",
    SECONDS = "%d s",
}) do
    L[key] = text
end
