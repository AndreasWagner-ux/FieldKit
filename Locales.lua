-- Fieldkit [Forever] - texts for the gathering list, settings and minimap button (0.4.0)
-- English is the default; German for deDE clients.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local L = {
    -- gathering list
    LIST_TITLE = "Gathering list",
    SRC_GATHER = "Gather",
    SRC_VENDOR = "Vendor",
    SRC_AH = "AH",
    SRC_MAKE = "Make",
    ALL_THERE = "all there",
    SKILL_TAG = "(skill)",
    NO_TARGETS = "Nothing to gather yet. Star a recipe in the recipe list, or tick \"Track recipe\" in the profession window.",
    ALL_OFF = "All professions are switched off. Switch them on in the settings (/fk config).",
    SKILL_OK = "%s ok",
    SKILL_LOW = "%s %d/%d",
    NO_SKILL = "no %s",
    TARGET_TIP_AUTO = "Best recipe for this character right now (chosen by Fieldkit).",
    TARGET_TIP_PIN = "Pinned by you in \"Useful now\" (shift + right-click).",
    TARGET_TIP_TRACK = "Ticked with \"Track recipe\" in the profession window. Fieldkit lists what you still need for it.",
    TARGET_TIP_REMOVE = "Click: take it off the list (also unticks \"Track recipe\" and the star in Fieldkit).",
    SUGGEST = "Suggestion: %s",
    CAN_MAKE = "now %d",
    TARGET_TIP_CAN = "From your bags you can make %d right now. The number on the right is the amount you plan for.",
    SUGGEST_TIP = "Click: put it on the list (ticks \"Track recipe\"). You can also tick any recipe yourself in the profession window.",
    OPT_SUGGEST = "Suggest a recipe when none is chosen",
    TIP_SUGGEST = "For a profession without a chosen recipe the list shows one grey line with the best recipe for your character. A click puts it on the list.",
    TARGET_TIP_SKILL = "Nothing here makes your character stronger right now, so this is a recipe that still gives skill points.",
    TARGET_TIP_WHEEL = "Mouse wheel: change the amount.",
    HEADER_TIP = "Click: fold in or out. The box on the left takes this profession off the list (switch it on again in the settings).",
    MAT_TIP_FOR = "Needed for:",
    MAT_TIP_TOTAL = "Total needed:",
    MAT_TIP_HAVE = "In your bags: %d",
    MAT_TIP_BANK = "In bags and bank: %d",
    MAT_TIP_GATHER = "You can gather this yourself with %s.",
    MAT_TIP_GATHER_LOW = "Needs %s %d. You have %d.",
    MAT_TIP_GATHER_NONE = "Gathered with %s, which you do not have.",
    MAT_TIP_VENDOR = "Sold by vendors.",
    MAT_TIP_PRICE = "Price seen at a vendor: %s",
    MAT_TIP_NEAREST = "Nearest vendor: %s, %s (%.0f, %.0f)",
    MAT_TIP_ARROW = "Click: arrow to this vendor.",
    MAT_TIP_NO_VENDOR = "No vendor known yet. Fieldkit remembers every vendor you open.",
    NOT_CONFIRMED = "(not confirmed)",
    VENDOR_TITLE = "Vendor",
    MAT_TIP_AH = "Buy it at the auction house, or get it as loot.",
    MAT_TIP_MAKE = "You make this yourself (%s). Its materials are listed too.",
    RESIZE_TIP = "Drag to make the list bigger or smaller.",
    PIN_HINT = "Shift + right-click: put on the gathering list or take it off.",
    ITEM_TIP = "Fieldkit: gathering list needs %d (you have %d)",

    -- chat
    CAP_REACHED = "%s: skill cap %d reached, visit your trainer.",

    -- FK button and minimap button
    FK_LEFT = "Left-click: show or hide the Fieldkit window",
    FK_RIGHT = "Right-click: settings",
    MM_LEFT = "Left-click: show or hide the Fieldkit window",
    MM_RIGHT = "Right-click: show or hide the gathering list",
    MM_SHIFT = "Shift + click: settings",
    MM_CTRL = "Ctrl + click: professions of all characters",
    MM_DRAG = "Drag: move the button",

    -- settings window
    SETTINGS = "Settings",
    SEC_WINDOW = "General",
    SEC_LIST = "Gathering list",
    SEC_GUIDE = "Guide",
    SEC_LEARN = "Learning",
    TAB_PRICES = "Prices",
    TAB_PROFS = "Professions",
    OPT_METERS = "Distance in metres, not yards",
    TIP_UNITS = "The unit of all distances. Yards are the game's own unit.",
    OPT_ARROWSIZE = "Arrow size",
    TIP_ARROWSIZE = "Size of the Fieldkit arrow.",
    OPT_AUTO = "Open with the profession window",
    TIP_AUTO = "The Fieldkit window opens by itself next to the profession window and closes with it.",
    OPT_FK = "FieldKit button at the profession window",
    TIP_FK = "The small FieldKit button above the profession window.\n\nLeft-click shows or hides Fieldkit, right-click opens these settings.",
    OPT_MM = "Minimap button",
    TIP_MM = "The round button at the minimap.\n\nLeft-click shows or hides the Fieldkit window, right-click the gathering list, shift + click opens these settings, drag moves it.",
    OPT_LIST = "Show the gathering list",
    TIP_LIST = "A small list that stays on screen and shows what you still need for your target recipes: what you can gather yourself, what a vendor sells and what you have to buy at the auction house.",
    OPT_COMBAT = "Also in combat",
    TIP_COMBAT = "Off: the gathering list hides while you fight and comes back afterwards.",
    OPT_BANK = "Count the bank",
    TIP_BANK = "Items in your bank count as well. The game only knows your bank after you opened it once.",
    OPT_RESOLVE = "Make intermediate items",
    TIP_RESOLVE = "If you can make a material yourself (for example bars with Smelting), the list also shows what you need for it, for example the ore.",
    OPT_STACK = "Amount to make",
    TIP_STACK = "How many food, potions, bandages or stones the list plans for. Gear is always 1. Change single recipes with the mouse wheel in the list.",
    TIP_PROF = "The gathering list shows the recipes of this profession that you put on it, with the materials you still need for them.\n\nWithout a recipe on the list there is nothing to show.",
    OPT_TRAINER = "Trainer reminder at the skill cap",
    TIP_TRAINER = "One line in the chat when a profession reaches its skill cap, so you know it is time for the trainer.",
    OPT_MATTIP = "Note in item tooltips",
    OPT_TOMTOM = "TomTom waypoints",
    OPT_ARROW = "Fieldkit arrow",
    TIP_ARROW = "A click on a trainer or vendor shows Fieldkit's own arrow: the icon of the target with an arrow around it, the yards and the name. Drag it while this window is open.\n\nRight-click on it removes it.",
    OPT_ARROWSOUND = "Sounds on the way",
    TIP_ARROWSOUND = "A short sound when you turn away from the target (higher: turn right, lower: turn left), a click when you are back on course, a chime on arrival.",
    ARROW_DRAG = "Drag to move",
    ARROW_TIP = "Right-click: remove.",
    ARROW_FAR = "other region",
    ARROW_PREVIEW = "Fieldkit arrow",
    ARROW_THERE = "Arrived: %s",
    ARROW_TIP_HERB = "Right-click: skip this one.",
    ARROW_ZONE = "Zone: %s",
    GOLD_OWN = "own",
    GOLD_VENDOR = "vendor",
    GOLD_FREE = "free",
    GOLD_UNKNOWN = "Some materials have no price, so the profit is too high.",
    GOLD_AGE = "Price: %d days old", PRICE_HEAD = "Price:",
    GOLD_NO_AH = "no AH price",
    OPT_TRACK = "Show on the minimap",
    TIP_TRACK = "Switches on the search in the minimap tracking menu by itself (Find Herbs or Find Minerals), so the nodes show as dots on the minimap.\n\nOff: Fieldkit switches it off and leaves it alone.",
    TRACK_ONE = "The game shows only one search on the minimap at a time (herbs or minerals). Change it in the tracking menu at the minimap.",
    OPT_HERBARROW = "Herb arrow",
    OPT_OREARROW = "Ore arrow",
    OPT_CITIES = "Herb and ore arrow also in cities",
    TIP_CITIES = "On: in the capitals and wherever your zone has no herbs or ore, the arrow points to the nearest one in another zone of the continent.\n\nOff: in the six capitals gathering pauses; a trainer, vendor or forge you set still shows. It comes back when you leave the city.",
    AUTO_ARROW_ON = "%s learned: the arrow to the nearest spot is on (settings or /fk %s).",
    AUTO_ARROW_NOGM = "%s learned: for the arrow to the nearest spot, please update NexusDB.",
    TIP_OREARROW = "The Fieldkit arrow points to the nearest ore vein you can mine with your skill. With the herb arrow on as well, it takes whichever is nearer. A trainer or vendor you click comes first.\n\nSpots from NexusDB and your own finds; with GatherMate2 and GatherMate2_Data from there. In the new zones of Forever NexusDB knows none yet.\n\nRight-click on the arrow skips a vein. Also: /fk erz",
    GM_MISSING = "needs a newer NexusDB",
    TIP_HERBARROW = "The Fieldkit arrow points to the nearest herb you can gather with your skill. A trainer or vendor you click comes first.\n\nSpots from NexusDB and your own finds; with GatherMate2 and GatherMate2_Data from there. In the new zones of Forever NexusDB knows none yet.\n\nRight-click on the arrow skips a herb. Also: /fk kraut",
    TIP_TOMTOM = "A click on a trainer or vendor also sets a TomTom waypoint with name and title, for TomTom's pins on the world map and minimap. With the Fieldkit arrow on, TomTom shows no second arrow; with it off, TomTom's arrow points the way. Only works when the TomTom addon is installed.",
    TOMTOM_MISSING = "TomTom not installed",
    TIP_MATTIP = "Item tooltips show how many of that item the gathering list still needs.",
    OPT_SOON = "\"Soon\" looks ahead",
    TIP_SOON = "How many skill points ahead the \"Soon\" part in \"Learn next\" looks.",
    SKILL_POINTS = "%d skill",
    BTN_LIST = "Gathering list",
    TIP_BTN_LIST = "Show or hide the gathering list.",
    BTN_INFO = "Info",
    TIP_BTN_INFO = "Explains the Fieldkit window, the gathering list and the buttons.",
    BTN_RESET = "Reset windows",
    TIP_BTN_RESET = "Puts every Fieldkit window back in the middle of the screen, the closed ones too, and the gathering list to its normal size.\n\nThe Arrow and the loot text stay where they are.",
    CREDIT = "Recipe, trainer and vendor data from ForeverDB.net (https://foreverdb.net), Classic data from CMaNGOS",
    PANEL_TEXT = "Fieldkit has its own settings window.",
    PANEL_BUTTON = "Open settings",

    -- info window
    INFO_TITLE = "Fieldkit: Info",
    INFO = {
        "|cff80c0ffThe Fieldkit window|r",
        "Opens beside the profession window. Clicking a profession shows \"Useful\" for it, the \"Professions\" tab at the top shows the overview.",
        "|cffffd100Overview|r: your professions and skill.  |cffffd100Useful|r: your recipes, best first; a click opens the materials.",
        "|cffffd100Learn|r: what to learn next and where; the chips (Trainer, Vendor, Drop, Quest, Chest) start the arrow.",
        "|cffffd100Skill up|r: what to make now for skill points, cheapest point first, with what you still have to buy.",
        "|cffffd100Gold|r: profit at the auction house, or (filter, view) the cheapest way to skill.",
        "Search and filter sit below the tabs. A material marked \"your recipe >\" jumps to the recipe that makes it, \"Back\" returns.",
        "Click a profession heading to fold it. The star puts a recipe on the gathering list.",
        " ",
        "|cff80c0ffGathering list|r",
        "One block per profession: the target recipe with its amount, below the materials you still need.",
        "|cff40ff40Gather|r yourself, |cffffd100Vendor|r, |cff80c0ffMake|r yourself (its materials are listed too), |cffff8040AH|r or loot.",
        "Recipes come from the star in Fieldkit or \"Track recipe\" in the profession window. Click a recipe line to take it off.",
        "- and + (or the mouse wheel) change the amount, with shift 5 at a time.",
        "Without a chosen recipe a profession shows a grey suggestion; a click puts it on the list.",
        "Drag the title bar to move the list, the corner bottom right to resize it. The box before a profession takes it off the list.",
        " ",
        "|cff80c0ffPrices|r",
        "Open the auction house with any character and click \"Fieldkit: scan prices\". All your characters see the prices.",
        " ",
        "|cff80c0ffButtons|r",
        "Minimap button: left-click Fieldkit window, right-click gathering list, shift + click settings.",
        "FieldKit button at the profession window: left-click Fieldkit window, right-click settings. \"?\": the welcome page.",
        "/fk config settings, /fk list gathering list.",
    },
}

if GetLocale() == "deDE" then
    L.LIST_TITLE = "Sammelliste"
    L.SRC_GATHER = "Sammeln"
    L.SRC_VENDOR = "Händler"
    L.SRC_AH = "AH"
    L.SRC_MAKE = "Herstellen"
    L.ALL_THERE = "alles da"
    L.SKILL_TAG = "(Skill)"
    L.NO_TARGETS = "Noch nichts zu sammeln. Setz in der Rezeptliste einen Stern vor ein Rezept oder hak im Berufefenster \"Rezept listen\" an."
    L.ALL_OFF = "Alle Berufe sind abgeschaltet. In den Einstellungen (/fk config) kannst du sie wieder einschalten."
    L.SKILL_OK = "%s ok"
    L.SKILL_LOW = "%s %d/%d"
    L.NO_SKILL = "kein %s"
    L.TARGET_TIP_AUTO = "Bestes Rezept für diesen Charakter im Moment (von Fieldkit gewählt)."
    L.TARGET_TIP_PIN = "Von dir in \"Useful now\" angepinnt (Umschalt + Rechtsklick)."
    L.TARGET_TIP_TRACK = "Im Berufsfenster mit \"Rezept listen\" markiert. Fieldkit zeigt, was dir dafür noch fehlt."
    L.TARGET_TIP_REMOVE = "Klick: von der Liste nehmen (nimmt auch den Haken bei \"Rezept verfolgen\" und den Stern in Fieldkit weg)."
    L.SUGGEST = "Vorschlag: %s"
    L.CAN_MAKE = "jetzt %d"
    L.TARGET_TIP_CAN = "Mit dem, was in deinen Taschen ist, kannst du jetzt %d herstellen. Die Zahl rechts ist die Menge, für die du sammelst."
    L.SUGGEST_TIP = "Klick: auf die Liste nehmen (setzt den Haken \"Rezept listen\"). Du kannst auch selbst im Berufsfenster jedes Rezept markieren."
    L.OPT_SUGGEST = "Rezept vorschlagen, wenn keins gewählt ist"
    L.TIP_SUGGEST = "Für einen Beruf ohne gewähltes Rezept zeigt die Liste eine graue Zeile mit dem besten Rezept für deinen Charakter. Ein Klick nimmt es auf."
    L.TARGET_TIP_SKILL = "Gerade macht dich hier nichts stärker, deshalb ein Rezept, das noch Skillpunkte bringt."
    L.TARGET_TIP_WHEEL = "Mausrad: Menge ändern."
    L.HEADER_TIP = "Klick: auf- oder zuklappen. Das Kästchen links nimmt den Beruf aus der Liste (in den Einstellungen wieder einschalten)."
    L.MAT_TIP_FOR = "Gebraucht für:"
    L.MAT_TIP_TOTAL = "Zusammen gebraucht:"
    L.MAT_TIP_HAVE = "In den Taschen: %d"
    L.MAT_TIP_BANK = "In Taschen und Bank: %d"
    L.MAT_TIP_GATHER = "Kannst du selbst sammeln, mit %s."
    L.MAT_TIP_GATHER_LOW = "Braucht %s %d. Du hast %d."
    L.MAT_TIP_GATHER_NONE = "Wird mit %s gesammelt, das hast du nicht."
    L.MAT_TIP_VENDOR = "Gibt es beim Händler."
    L.MAT_TIP_PRICE = "Preis beim Händler gesehen: %s"
    L.MAT_TIP_NEAREST = "Nächster Händler: %s, %s (%.0f, %.0f)"
    L.MAT_TIP_ARROW = "Klick: Richtungspfeil zu diesem Händler."
    L.MAT_TIP_NO_VENDOR = "Noch kein Händler bekannt. Fieldkit merkt sich jeden Händler, den du öffnest."
    L.NOT_CONFIRMED = "(nicht bestätigt)"
    L.VENDOR_TITLE = "Händler"
    L.MAT_TIP_AH = "Im Auktionshaus kaufen oder als Beute holen."
    L.MAT_TIP_MAKE = "Stellst du selbst her (%s). Die Materialien dafür stehen auch in der Liste."
    L.RESIZE_TIP = "Ziehen macht die Liste größer oder kleiner."
    L.PIN_HINT = "Umschalt + Rechtsklick: auf die Sammelliste setzen oder wieder abnehmen."
    L.ITEM_TIP = "Fieldkit: Sammelliste braucht %d (du hast %d)"
    L.CAP_REACHED = "%s: Skill-Grenze %d erreicht, geh zum Lehrer."
    L.FK_LEFT = "Linksklick: Fieldkit-Fenster zeigen oder verstecken"
    L.FK_RIGHT = "Rechtsklick: Einstellungen"
    L.MM_LEFT = "Linksklick: Fieldkit-Fenster zeigen oder verstecken"
    L.MM_RIGHT = "Rechtsklick: Sammelliste zeigen oder verstecken"
    L.MM_SHIFT = "Umschalt + Klick: Einstellungen"
    L.MM_CTRL = "Strg + Klick: Berufe aller Charaktere"
    L.MM_DRAG = "Ziehen: Button verschieben"
    L.SETTINGS = "Einstellungen"
    L.SEC_WINDOW = "Allgemein"
    L.SEC_LIST = "Sammelliste"
    L.SEC_GUIDE = "Wegweiser"
    L.SEC_LEARN = "Lernen"
    L.TAB_PRICES = "Preise"
    L.TAB_PROFS = "Berufe"
    L.OPT_METERS = "Entfernung in Metern statt Yards"
    L.TIP_UNITS = "Die Einheit aller Entfernungen. Yards sind die Einheit des Spiels."
    L.OPT_ARROWSIZE = "Größe des Richtungspfeils"
    L.TIP_ARROWSIZE = "Größe des Fieldkit-Richtungspfeils."
    L.OPT_AUTO = "Mit dem Berufsfenster öffnen"
    L.TIP_AUTO = "Das Fieldkit-Fenster geht von selbst neben dem Berufsfenster auf und mit ihm wieder zu."
    L.OPT_FK = "FieldKit-Button am Berufsfenster"
    L.TIP_FK = "Der kleine FieldKit-Button über dem Berufsfenster.\n\nLinksklick zeigt oder versteckt Fieldkit, Rechtsklick öffnet diese Einstellungen."
    L.OPT_MM = "Minimap-Button"
    L.TIP_MM = "Der runde Button an der Minimap.\n\nLinksklick zeigt oder versteckt das Fieldkit-Fenster, Rechtsklick die Sammelliste, Umschalt + Klick öffnet diese Einstellungen, Ziehen verschiebt ihn."
    L.OPT_LIST = "Sammelliste zeigen"
    L.TIP_LIST = "Eine kleine Liste, die am Bildschirm bleibt und zeigt, was dir für deine Ziel-Rezepte noch fehlt: was du selbst sammeln kannst, was es beim Händler gibt und was du im Auktionshaus kaufen musst."
    L.OPT_COMBAT = "Auch im Kampf"
    L.TIP_COMBAT = "Aus: Die Sammelliste verschwindet während des Kampfs und kommt danach wieder."
    L.OPT_BANK = "Bank mitzählen"
    L.TIP_BANK = "Was in deiner Bank liegt, zählt auch. Das Spiel kennt deine Bank erst, wenn du sie einmal geöffnet hast."
    L.OPT_RESOLVE = "Zwischenprodukte herstellen"
    L.TIP_RESOLVE = "Wenn du ein Material selbst herstellen kannst (zum Beispiel Barren durch Verhütten), zeigt die Liste auch, was du dafür brauchst, zum Beispiel das Erz."
    L.OPT_STACK = "Anzahl herstellen"
    L.TIP_STACK = "Für wie viel Essen, Tränke, Verbände oder Steine die Liste plant. Ausrüstung ist immer 1. Einzelne Rezepte änderst du mit dem Mausrad in der Liste."
    L.TIP_PROF = "Die Sammelliste zeigt die Rezepte dieses Berufs, die du darauf gesetzt hast, mit den Materialien, die dir dafür noch fehlen.\n\nOhne Rezept auf der Liste steht dort nichts."
    L.OPT_TRAINER = "Lehrer-Erinnerung an der Skill-Grenze"
    L.TIP_TRAINER = "Eine Zeile im Chat, wenn ein Beruf seine Skill-Grenze erreicht, damit du weißt, dass es Zeit für den Lehrer ist."
    L.OPT_MATTIP = "Hinweis im Gegenstands-Tooltip"
    L.TIP_MATTIP = "Gegenstands-Tooltips zeigen, wie viel davon die Sammelliste noch braucht."
    L.OPT_TOMTOM = "TomTom-Wegpunkte"
    L.OPT_ARROW = "Fieldkit-Richtungspfeil"
    L.TIP_ARROW = "Ein Klick auf einen Lehrer oder Händler zeigt Fieldkits eigenen Richtungspfeil: das Icon des Ziels mit einem Zeiger darum, die Entfernung und den Namen. Verschieben, solange dieses Fenster offen ist.\n\nRechtsklick darauf entfernt ihn."
    L.OPT_ARROWSOUND = "Töne unterwegs"
    L.TIP_ARROWSOUND = "Ein kurzer Ton, wenn du vom Ziel wegdrehst (höher: nach rechts drehen, tiefer: nach links drehen), ein Klick, wenn du wieder richtig gehst, ein Klang bei der Ankunft."
    L.ARROW_DRAG = "Zum Verschieben ziehen"
    L.ARROW_TIP = "Rechtsklick: entfernen."
    L.ARROW_FAR = "andere Region"
    L.ARROW_PREVIEW = "Fieldkit-Richtungspfeil"
    L.ARROW_THERE = "Angekommen: %s"
    L.ARROW_TIP_HERB = "Rechtsklick: diese überspringen."
    L.ARROW_ZONE = "Zone: %s"
    L.GOLD_OWN = "selbst"
    L.GOLD_VENDOR = "Händler"
    L.GOLD_FREE = "kostenlos"
    L.GOLD_UNKNOWN = "Für manche Materialien gibt es keinen Preis, der Gewinn ist also zu hoch."
    L.GOLD_AGE = "Preis: %d Tage alt"
    L.PRICE_HEAD = "Preis:"
    L.GOLD_NO_AH = "kein AH-Preis"
    L.OPT_TRACK = "Auf der Minimap zeigen"
    L.TIP_TRACK = "Schaltet die Suche im Tracking-Menü der Minimap von selbst ein (Kräutersuche oder Mineraliensuche), damit die Vorkommen als Punkte auf der Minimap erscheinen.\n\nAus: Fieldkit schaltet sie aus und lässt sie dann in Ruhe."
    L.TRACK_ONE = "Das Spiel zeigt immer nur eine Suche auf der Minimap (Kräuter oder Mineralien). Umschalten kannst du im Tracking-Menü an der Minimap."
    L.OPT_HERBARROW = "Kräuter-Richtungspfeil"
    L.OPT_OREARROW = "Erz-Richtungspfeil"
    L.OPT_CITIES = "Kräuter- und Erz-Richtungspfeil auch in Städten"
    L.TIP_CITIES = "An: in den Hauptstädten und wo deine Zone keine Kräuter oder Erze hat, zeigt der Richtungspfeil zum nächsten Fundort in einer anderen Zone des Kontinents.\n\nAus: in den sechs Hauptstädten pausiert das Sammeln; ein Lehrer, Händler oder eine Schmiede, die du setzt, wird trotzdem angezeigt. Beim Verlassen der Stadt geht es weiter."
    L.AUTO_ARROW_ON = "%s gelernt: Der Richtungspfeil zum nächsten Fundort ist an (Einstellungen oder /fk %s)."
    L.AUTO_ARROW_NOGM = "%s gelernt: Für den Richtungspfeil zum nächsten Fundort aktualisiere bitte NexusDB."
    L.TIP_OREARROW = "Der Fieldkit-Richtungspfeil zeigt zum nächsten Erzvorkommen, das du mit deinem Skill abbauen kannst. Ist auch der Kräuter-Richtungspfeil an, nimmt er das, was näher ist. Ein angeklickter Lehrer oder Händler hat Vorrang.\n\nFundorte aus NexusDB und deinen eigenen Funden, mit GatherMate2 und GatherMate2_Data von dort. In den neuen Gebieten von Forever kennt NexusDB noch keine.\n\nRechtsklick auf den Richtungspfeil überspringt ein Vorkommen. Auch: /fk erz"
    L.GM_MISSING = "braucht eine neuere NexusDB"
    L.TIP_HERBARROW = "Der Fieldkit-Richtungspfeil zeigt zum nächsten Kraut, das du mit deinem Skill sammeln kannst. Ein angeklickter Lehrer oder Händler hat Vorrang.\n\nFundorte aus NexusDB und deinen eigenen Funden, mit GatherMate2 und GatherMate2_Data von dort. In den neuen Gebieten von Forever kennt NexusDB noch keine.\n\nRechtsklick auf den Richtungspfeil überspringt ein Kraut. Auch: /fk kraut"
    L.TIP_TOMTOM = "Ein Klick auf einen Lehrer oder Händler setzt zusätzlich einen TomTom-Wegpunkt mit Name und Titel, für TomToms Markierungen auf Weltkarte und Minimap. Mit eingeschaltetem Fieldkit-Richtungspfeil zeigt TomTom keinen zweiten Richtungspfeil; ist er aus, zeigt TomToms Richtungspfeil den Weg. Geht nur, wenn das Addon TomTom installiert ist."
    L.TOMTOM_MISSING = "TomTom nicht installiert"
    L.OPT_SOON = "\"Bald\" schaut voraus"
    L.TIP_SOON = "Wie viele Skillpunkte der Teil \"Soon\" in \"Learn next\" vorausschaut."
    L.SKILL_POINTS = "%d Skill"
    L.BTN_LIST = "Sammelliste"
    L.TIP_BTN_LIST = "Sammelliste zeigen oder verstecken."
    L.BTN_INFO = "Info"
    L.TIP_BTN_INFO = "Erklärt das Fieldkit-Fenster, die Sammelliste und die Buttons."
    L.BTN_RESET = "Fenster zurücksetzen"
    L.TIP_BTN_RESET = "Setzt alle Fieldkit-Fenster zurück in die Bildschirmmitte, auch die geschlossenen, und die Sammelliste auf ihre normale Größe.\n\nRichtungspfeil und Beute-Text bleiben, wo sie sind."
    L.CREDIT = "Rezept-, Lehrer- und Händlerdaten von ForeverDB.net (https://foreverdb.net), Classic-Daten von CMaNGOS"
    L.PANEL_TEXT = "Fieldkit hat ein eigenes Einstellungsfenster."
    L.PANEL_BUTTON = "Einstellungen öffnen"
    L.INFO_TITLE = "Fieldkit: Info"
    L.INFO = {
        "|cff80c0ffDas Fieldkit-Fenster|r",
        "Öffnet sich neben dem Berufefenster. Klick auf einen Beruf zeigt \"Nützlich\" dafür, der Berufe-Tab oben die Übersicht.",
        "|cffffd100Übersicht|r: deine Berufe und dein Skill.  |cffffd100Nützlich|r: deine Rezepte, das Beste oben; ein Klick klappt die Materialien auf.",
        "|cffffd100Lernen|r: was du als Nächstes lernst und wo; die Chips (Lehrer, Händler, Drop, Quest, Truhe) starten den Richtungspfeil.",
        "|cffffd100Skillen|r: was du jetzt für Skill-Punkte herstellst, der billigste Punkt zuerst, mit dem, was du noch kaufen musst.",
        "|cffffd100Gold|r: Gewinn im Auktionshaus, oder (Filter, Ansicht) der billigste Weg zum Skillen.",
        "Suche und Filter sitzen unter den Reitern. Ein Material mit \"dein Rezept >\" springt zum Rezept, das es herstellt, \"Zurück\" wieder zurück.",
        "Klick auf eine Berufs-Überschrift klappt sie zu. Der Stern setzt ein Rezept auf die Sammelliste.",
        " ",
        "|cff80c0ffSammelliste|r",
        "Ein Block pro Beruf: oben das Ziel-Rezept mit der Menge, darunter die Materialien, die dir noch fehlen.",
        "|cff40ff40Sammeln|r selbst, |cffffd100Händler|r, |cff80c0ffHerstellen|r selbst (die Materialien dafür stehen auch da), |cffff8040AH|r oder Beute.",
        "Rezepte kommen vom Stern in Fieldkit oder von \"Rezept verfolgen\" im Berufefenster. Klick auf eine Rezeptzeile nimmt es wieder ab.",
        "- und + (oder das Mausrad) ändern die Menge, mit Umschalt 5 auf einmal.",
        "Ohne gewähltes Rezept zeigt ein Beruf einen grauen Vorschlag; ein Klick nimmt ihn auf.",
        "Titelleiste ziehen verschiebt die Liste, die Ecke rechts unten ändert die Größe. Das Kästchen vor einem Beruf nimmt ihn aus der Liste.",
        " ",
        "|cff80c0ffPreise|r",
        "Öffne mit einem beliebigen Charakter das Auktionshaus und klick auf \"Fieldkit: Preise scannen\". Alle deine Charaktere sehen die Preise.",
        " ",
        "|cff80c0ffButtons|r",
        "Minimap-Button: Linksklick Fieldkit-Fenster, Rechtsklick Sammelliste, Umschalt + Klick Einstellungen.",
        "FieldKit-Button am Berufefenster: Linksklick Fieldkit-Fenster, Rechtsklick Einstellungen. \"?\": die Willkommensseite.",
        "/fk config Einstellungen, /fk list Sammelliste.",
    }
end

ns.L = L

-- 0.6.0: texts of the Fieldkit window (tabs, overview, "Useful now", "Learn next", source chips)
local W = {
    -- prices and scan (0.6.0)
    SEC_PRICES = "Prices (auction house)",
    OPT_SRC_AUTO = "Automatic (the newer price)", OPT_SRC_FK = "Fieldkit scan", OPT_SRC_AUX = "Auctionator",
    TIP_SRC = "Where Fieldkit takes auction house prices from. Automatic: Fieldkit's own scan or Auctionator, whichever price is newer.",
    AUX_MISSING = "not installed",
    OPT_AUTOSCAN = "Scan when the auction house opens",
    TIP_AUTOSCAN = "When you open the auction house, Fieldkit scans by itself (at most every 2 hours; the game allows a full scan every 15 minutes). Handy for a bank character. The scan button at the auction house is locked while this is on.",
    SCAN_STATUS = "Last scan: %s, %d prices (all your characters on this realm and faction)",
    SCAN_NONE = "No Fieldkit scan yet: at the auction house click \"Fieldkit: scan prices\" at the top right.",
    SCAN_BUTTON = "Fieldkit: scan prices", SCAN_RUNNING = "Scanning",
    SCAN_DONE = "%d prices saved (all your characters see them).",
    SCAN_WAIT_ALL = "A full scan is possible again in %d minutes.",
    SCAN_NOT_NOW = "The game does not allow a full scan right now (once every 15 minutes).",
    SCAN_NO_ANSWER = "The auction house did not answer. A full scan works once every 15 minutes; try again later.",
    SCAN_TIP = "Reads every auction once and keeps the cheapest price per piece, for all your characters on this realm and faction.",
    SCAN_LAST = "Last scan: %s, %d prices",
    SCAN_WAIT_SEC = "Waiting for the AH, %d s", SCAN_AGAIN = "Fieldkit: next scan in %d min",
    SCAN_AUTO_ON = "Auto scan is on", SCAN_AUTO_NEXT = "Auto scan is on, next in %d min",
    SCAN_AUTO_WAIT = "Auto scan: waiting for the AH, %d s", SCAN_AUTO_RUNNING = "Auto scan:",
    SCAN_TIP_AUTO = "The automatic scan is on: Fieldkit scans by itself, there is nothing to click. You can switch it off in the setup under \"Prices\".",
    SCAN_TIP_SLOW = "The game allows a full scan once every 15 minutes. How long the auction house takes to answer is up to the server.",
    SCAN_NO_ANSWER_AUTO = "The auction house did not answer. Fieldkit tries again by itself in about 15 minutes, or the next time you open it after that.",
    TIP_AH = "Fieldkit: auction",
    BADGE_ON = "Active", BADGE_OFF = "Off", BADGE_AUTO = "Automatic",
    OPT_LIST_RECIPES = "Gathering list shows what is missing", OPT_LIST_GATHERED = "Gathering list shows what you have",
    TIP_SHOWINLIST_GATHER = "The gathering list shows what you already have of this profession (herbs, leather, ore ...), with what it is worth at the auction house. You need no recipe for it.\n\nWith \"Count the bank\" on, your bank counts too.",
    IN_BAGS = "in your bags", BAG_EMPTY = "nothing in your bags yet",
    BAG_TIP = "What you carry of this gathering profession. Switch the block off in the settings, or with the box here.",
    BAG_WORTH = "%d in your bags, after AH cut",
    NO_PROFS_FOUND = "No professions found. Learn one at a trainer.",
    LEARN_AT = "Learn at skill", LEARN_ABOUT = "about %d", LEARN_SEEN = "%d (seen at a trainer)",
    LEARN_COST = "Cost", FREE = "free",
    LEARN_EST = "Estimated: ForeverDB has no exact value yet. Visit a trainer and Fieldkit takes the real one.",
    LEARN_NEXTRANK = "Needs the next rank first (your cap is %d).",
    SKILLUP = "Skill-up",
    TRAINERS = "Trainers:", MORE = "and %d more", NO_TRAINER = "No trainer known for your faction.",
    CLICK_ARROW_TRAINER = "Click: arrow to this trainer. Right-click: remove it.",
    NOT_CONFIRMED_SHORT = "(not confirmed)", TRAINER_FROM = "(only from skill %d)",
    RANK_NEXT = "Next rank: %s (cap %d)", RANK_READY = ", ready to train",
    RANK_NEEDS = "Needs skill %d", RANK_LEVEL = "level %d", RANK_YOU = "(you: %d)", OK = "ok",
    RANK_BOOK = "Expert comes from a book, not a trainer.", RANK_QUEST = "Artisan comes from a quest, not a trainer.",
    -- source chips
    CHIP_TRAINER = "Trainer", CHIP_VENDOR = "Vendor", CHIP_DROP = "Drop", CHIP_QUEST = "Quest", CHIP_OBJECT = "Chest",
    SRC_VENDORS = "Sold by:", SRC_LIMITED = "limited stock", SRC_UNCONF = "not seen in Forever yet",
    SRC_DROPS = "Dropped by:", SRC_WORLD = "World drop: creatures of level %d to %d",
    SRC_CHANCE_UNKNOWN = "chance unknown", SRC_LEVEL = "level %s",
    SRC_OBJECTS = "Found in:", SRC_QUESTS = "Quest reward:", SRC_NOPOS = "no position known",
    SRC_BIND_BOP = "Recipe binds when picked up (only you can learn it).",
    SRC_BIND_BOE = "Recipe is tradeable: also at the auction house.",
    SRC_REP = "Needs reputation: %s",
    SRC_NEEDQUEST = "Needs the completed quest: %s",
    REP_RANK = { [4] = "Friendly", [5] = "Honored", [6] = "Revered", [7] = "Exalted" },
    FACTION_A = "Alliance only", FACTION_H = "Horde only",
    NEW_IN_FOREVER = "new in Forever",
    -- tooltip rows
    TT_SELLS = "Sells for", TT_AFTERCUT = "after 5 % AH cut", TT_STACK = "Stack of %d", TT_PROFIT = "Profit",
    TT_PROFIT_AH = "With AH prices for all materials", TT_MATS = "Materials",
    -- star
    STAR_TIP_ON = "On the gathering list. Click: take it off.",
    OPT_PROFITBOX = "Fieldkit block on the recipe page",
    BOX_SELL = "Sells", BOX_MATS = "Materials", BOX_NOPRICE = "No auction house price for this yet.",
    TIP_PROFITBOX = "A block on the recipe page of the profession window, above \"Track recipe\", for the selected recipe: the skill bar, what it sells for after the AH cut, what the materials cost (what you gather yourself is free), the profit and the price of a stack. Point at it for the materials.\n\nProfit and prices need a scan (Fieldkit or Auctionator).",
    STAR_TIP_OFF = "Click: put it on the gathering list.",
}
local WDE = {
    SEC_PRICES = "Preise (Auktionshaus)",
    OPT_SRC_AUTO = "Automatisch (der neuere Preis)", OPT_SRC_FK = "Fieldkit-Scan", OPT_SRC_AUX = "Auctionator",
    TIP_SRC = "Woher Fieldkit die Auktionshaus-Preise nimmt. Automatisch: Fieldkits eigener Scan oder Auctionator, je nachdem welcher Preis neuer ist.",
    AUX_MISSING = "nicht installiert",
    OPT_AUTOSCAN = "Scannen, wenn das Auktionshaus aufgeht",
    TIP_AUTOSCAN = "Öffnest du das Auktionshaus, scannt Fieldkit von selbst (höchstens alle 2 Stunden; das Spiel erlaubt einen Komplett-Scan alle 15 Minuten). Praktisch für einen Bankcharakter. Der Scan-Button im Auktionshaus ist dann gesperrt.",
    SCAN_STATUS = "Letzter Scan: %s, %d Preise (für alle deine Charaktere auf diesem Realm und dieser Fraktion)",
    SCAN_NONE = "Noch kein Fieldkit-Scan: im Auktionshaus oben rechts auf \"Fieldkit: Preise scannen\" klicken.",
    SCAN_BUTTON = "Fieldkit: Preise scannen", SCAN_RUNNING = "Scanne",
    SCAN_DONE = "%d Preise gespeichert (alle deine Charaktere sehen sie).",
    SCAN_WAIT_ALL = "Ein Komplett-Scan geht wieder in %d Minuten.",
    SCAN_NOT_NOW = "Das Spiel erlaubt gerade keinen Komplett-Scan (einmal alle 15 Minuten).",
    SCAN_NO_ANSWER = "Das Auktionshaus hat nicht geantwortet. Ein Komplett-Scan geht nur alle 15 Minuten, versuch es später noch einmal.",
    SCAN_TIP = "Liest jede Auktion einmal und merkt sich den billigsten Stückpreis, für alle deine Charaktere auf diesem Realm und dieser Fraktion.",
    SCAN_LAST = "Letzter Scan: %s, %d Preise",
    SCAN_WAIT_SEC = "Warte auf das AH, %d s", SCAN_AGAIN = "Fieldkit: Scan wieder in %d min",
    SCAN_AUTO_ON = "Autoscan ist an", SCAN_AUTO_NEXT = "Autoscan ist an, nächster in %d min",
    SCAN_AUTO_WAIT = "Autoscan: warte auf das AH, %d s", SCAN_AUTO_RUNNING = "Autoscan:",
    SCAN_TIP_AUTO = "Der Autoscan ist eingeschaltet: Fieldkit scannt von selbst, du musst nichts drücken. Ausschalten kannst du ihn im Setup unter \"Preise\".",
    SCAN_TIP_SLOW = "Das Spiel erlaubt einen Komplett-Scan alle 15 Minuten. Wie lange das Auktionshaus für die Antwort braucht, bestimmt der Server.",
    SCAN_NO_ANSWER_AUTO = "Das Auktionshaus hat nicht geantwortet. Fieldkit versucht es in etwa 15 Minuten von selbst wieder, oder wenn du es danach das nächste Mal öffnest.",
    TIP_AH = "Fieldkit: Auktion",
    BADGE_ON = "Aktiv", BADGE_OFF = "Aus", BADGE_AUTO = "Automatisch",
    OPT_LIST_RECIPES = "Sammelliste zeigt, was noch fehlt", OPT_LIST_GATHERED = "Sammelliste zeigt, was du schon hast",
    TIP_SHOWINLIST_GATHER = "Die Sammelliste zeigt, was du von diesem Beruf schon hast (Kräuter, Leder, Erz ...), mit dem Wert im Auktionshaus. Dafür brauchst du kein Rezept.\n\nIst \"Bank mitzählen\" an, zählt auch deine Bank.",
    IN_BAGS = "in deinen Taschen", BAG_EMPTY = "noch nichts in den Taschen",
    BAG_TIP = "Was du von diesem Sammelberuf dabeihast. Abschalten in den Einstellungen oder mit dem Kästchen hier.",
    BAG_WORTH = "%d in deinen Taschen, nach AH-Gebühr",
    NO_PROFS_FOUND = "Keine Berufe gefunden. Lern einen bei einem Lehrer.",
    LEARN_AT = "Lernbar ab Skill", LEARN_ABOUT = "etwa %d", LEARN_SEEN = "%d (beim Lehrer gesehen)",
    LEARN_COST = "Kosten", FREE = "kostenlos",
    LEARN_EST = "Geschätzt: ForeverDB hat noch keinen genauen Wert. Besuch einen Lehrer, dann nimmt Fieldkit den echten.",
    LEARN_NEXTRANK = "Braucht zuerst den nächsten Rang (deine Grenze ist %d).",
    SKILLUP = "Skill-Punkte",
    TRAINERS = "Lehrer:", MORE = "und %d weitere", NO_TRAINER = "Kein Lehrer für deine Fraktion bekannt.",
    CLICK_ARROW_TRAINER = "Klick: Richtungspfeil zu diesem Lehrer. Rechtsklick: entfernen.",
    NOT_CONFIRMED_SHORT = "(nicht bestätigt)", TRAINER_FROM = "(erst ab Skill %d)",
    RANK_NEXT = "Nächster Rang: %s (Grenze %d)", RANK_READY = ", bereit zum Lernen",
    RANK_NEEDS = "Braucht Skill %d", RANK_LEVEL = "Stufe %d", RANK_YOU = "(du: %d)", OK = "ok",
    RANK_BOOK = "Experte kommt aus einem Buch, nicht vom Lehrer.", RANK_QUEST = "Fachmann kommt aus einer Quest, nicht vom Lehrer.",
    CHIP_TRAINER = "Lehrer", CHIP_VENDOR = "Händler", CHIP_DROP = "Drop", CHIP_QUEST = "Quest", CHIP_OBJECT = "Truhe",
    SRC_VENDORS = "Verkauft von:", SRC_LIMITED = "begrenzter Vorrat", SRC_UNCONF = "in Forever noch nicht gesehen",
    SRC_DROPS = "Droppt bei:", SRC_WORLD = "Weltdrop: Gegner von Stufe %d bis %d",
    SRC_CHANCE_UNKNOWN = "Chance unbekannt", SRC_LEVEL = "Stufe %s",
    SRC_OBJECTS = "Zu finden in:", SRC_QUESTS = "Questbelohnung:", SRC_NOPOS = "keine Position bekannt",
    SRC_BIND_BOP = "Rezept wird beim Aufheben gebunden (nur du kannst es lernen).",
    SRC_BIND_BOE = "Rezept ist handelbar: auch im Auktionshaus.",
    SRC_REP = "Braucht Ruf: %s",
    SRC_NEEDQUEST = "Braucht die abgeschlossene Quest: %s",
    REP_RANK = { [4] = "Freundlich", [5] = "Wohlwollend", [6] = "Respektvoll", [7] = "Ehrfürchtig" },
    FACTION_A = "Nur Allianz", FACTION_H = "Nur Horde",
    RANKS = { Apprentice = "Lehrling", Journeyman = "Geselle", Expert = "Experte", Artisan = "Fachmann" },
    NEW_IN_FOREVER = "neu in Forever",
    TT_SELLS = "Verkauf", TT_AFTERCUT = "nach 5 % AH-Gebühr", TT_STACK = "%der-Stapel", TT_PROFIT = "Gewinn",
    TT_PROFIT_AH = "Mit AH-Preisen für alle Materialien", TT_MATS = "Materialien",
    STAR_TIP_ON = "Auf der Sammelliste. Klick: herunternehmen.",
    OPT_PROFITBOX = "Fieldkit-Block auf der Rezeptseite",
    BOX_SELL = "Verkauf", BOX_MATS = "Material", BOX_NOPRICE = "Noch kein Auktionshaus-Preis dafür.",
    TIP_PROFITBOX = "Ein Block auf der Rezeptseite des Berufsfensters, über \"Rezept listen\", für das ausgewählte Rezept: der Skillbalken, Verkauf nach AH-Gebühr, Materialkosten (selbst Gesammeltes kostet nichts), Gewinn und Stapelpreis. Maus drauf zeigt die Materialien.\n\nGewinn und Preise brauchen einen Scan (Fieldkit oder Auctionator).",
    STAR_TIP_OFF = "Klick: auf die Sammelliste setzen.",
}
for k, v in pairs(W) do L[k] = v end
if GetLocale() == "deDE" then
    for k, v in pairs(WDE) do L[k] = v end
end

-- search and filters (8 Dec 2026)
local FW = {
    LEG_LIST = "number = still missing",
    AMOUNT_TIP = "Amount to make. Shift + click: 5 at a time.",
    OPT_CLASSTRAINER = "Class trainer on the minimap",
    OPT_JUNK = "Sell junk at vendors", OPT_REPAIR = "Repair at vendors",
    OPT_MAILBAGS = "Open bags at the mailbox",
    TIP_MAILBAGS = "Opens your bags when you open a mailbox, and closes them again when you leave it.",
    BOOK_TITLE = "Fieldkit: recipe book", BOOK_SEARCH = "Search all recipes and materials", BOOK_CLEAR = "Clear list",
    TIP_BOOK = "Every recipe of every profession with materials and prices, also without the profession. Tick recipes for one shopping list. Also /fk book.",
    BOOK_TIP_ROW = "Click: materials and where to learn it. +: on the shopping list.",
    BOOK_ADD = "Put on the shopping list", BOOK_REMOVE = "Take off the shopping list", BOOK_KNOWN = "learned", BOOK_SKILL = "Skill",
    BOOK_MAKES = "makes %d", BOOK_SELLS = "sells for", BOOK_CART = "Shopping list",
    BOOK_CART_EMPTY = "Empty. Click + in front of a recipe on the left.", BOOK_TOBUY = "Materials", BOOK_HAVE_NEED = "have / need",
    BOOK_COST = "to buy", BOOK_TOTAL = "Total to buy:", BOOK_ALL = "All", BOOK_ALL_TIP = "Every profession",
    BOOK_SHARE = "Post in chat:", BOOK_CH_GENERAL = "General chat", BOOK_CH_PARTY = "Party", BOOK_CH_GUILD = "Guild", BOOK_TIP_SHARE = "Shift + click: post it in the chat.",
    BOOK_QTY = "Make", BOOK_ONLIST = "on the shopping list", BOOK_QTY_HINT = "+ puts it on the shopping list", BOOK_BUY_N = "buy %d", BOOK_TOBUY_SUM = "To buy",
    TIP_JUNK = "Sells every grey item in your bags by itself when you open a vendor.\n\nA line in the chat says what it brought.",
    TIP_REPAIR = "Repairs all your gear by itself at a vendor who can repair, if you have the gold.\n\nA line in the chat says what it cost.",
    VEND_REPAIRED = "Gear repaired for %s.", VEND_NOGOLD = "Not enough gold to repair (%s).", VEND_SOLD = "Junk sold for %s.",
    OPT_PROFTRAINER = "Profession trainers on the minimap",
    TIP_PROFTRAINER = "Ticks \"Profession Trainer\" in the minimap tracking menu by itself, at login and after death.\n\nOff: Fieldkit unticks it and then leaves it alone.",
    TIP_CLASSTRAINER = "Ticks \"Class Trainer\" in the minimap tracking menu by itself, at login and after death.\n\nOff: Fieldkit unticks it and then leaves it alone.",
    SK_FREE = "free",
    SK_HAVE = "in your bags", SK_NOPRICE = "no price",
    BOX_NOSKILL = "No more skill points", BOX_SKILL = "Skill point",
    BOX_PERPOINT = "Per point", BOX_FROMBAGS = "From bags", BOX_BTN_V = "Vendor", BOX_BTN_T = "Trainer",
    BOX_BTN_TIP_V = "Vendors that sell this recipe, nearest first. Click one for the Arrow.",
    BOX_BTN_TIP_T = "Trainers that teach this recipe, nearest first. Click one for the Arrow.",
    BOX_BTN_NONE_V = "No vendor sells this recipe.", BOX_BTN_NONE_T = "No trainer teaches this recipe.",
    SRC_OTHER_CONT = "other continent",
    SEC_SKY = "Skyborne", OPT_LEY = "Leyline / convergence arrow",
    TIP_LEY = "Round arrow with your racial's icon to the nearest leyline (High Order) or elemental convergence (Windshaper), recently seen ones first.\n\nNeeds the addon Skyborne Leyline & Convergence Marker, enabled for this character.\n\nIt stays on while your long buff runs: you can charge it again at any time.\n\nLeft-click casts your racial. Shift + drag moves it.\n\nWhile it is on in Squared Away it stays off here.",
    LEY_MISSING = "leyline addon missing", IN_SA = "on in Squared Away",
    MSG_IN_SA = "This is on in Squared Away. Switch it off there to use it in Fieldkit.",
}
local FWDE = {
    LEG_LIST = "Zahl = fehlt noch",
    AMOUNT_TIP = "Menge zum Herstellen. Umschalt + Klick: 5 auf einmal.",
    OPT_CLASSTRAINER = "Klassenlehrer auf der Minimap",
    OPT_JUNK = "Plunder beim Händler verkaufen", OPT_REPAIR = "Beim Händler reparieren",
    OPT_MAILBAGS = "Taschen am Briefkasten öffnen",
    TIP_MAILBAGS = "Öffnet deine Taschen, wenn du einen Briefkasten öffnest, und schließt sie wieder, wenn du ihn verlässt.",
    BOOK_TITLE = "Fieldkit: Rezeptbuch", BOOK_SEARCH = "Alle Rezepte und Materialien suchen", BOOK_CLEAR = "Liste leeren",
    TIP_BOOK = "Alle Rezepte aller Berufe mit Material und Preisen, auch ohne den Beruf. Rezepte ankreuzen ergibt eine Einkaufsliste. Auch /fk buch.",
    BOOK_TIP_ROW = "Klick: Material und wo man es lernt. +: auf die Einkaufsliste.",
    BOOK_ADD = "Auf die Einkaufsliste", BOOK_REMOVE = "Von der Einkaufsliste nehmen", BOOK_KNOWN = "gelernt", BOOK_SKILL = "Skill",
    BOOK_MAKES = "ergibt %d", BOOK_SELLS = "Verkauf", BOOK_CART = "Einkaufsliste",
    BOOK_CART_EMPTY = "Leer. Klick links auf + vor einem Rezept.", BOOK_TOBUY = "Material", BOOK_HAVE_NEED = "hast / brauchst",
    BOOK_COST = "zu kaufen", BOOK_TOTAL = "Gesamt zu kaufen:", BOOK_ALL = "Alle", BOOK_ALL_TIP = "Alle Berufe",
    BOOK_SHARE = "Im Chat posten:", BOOK_CH_GENERAL = "Allgemeiner Chat", BOOK_CH_PARTY = "Gruppe", BOOK_CH_GUILD = "Gilde", BOOK_TIP_SHARE = "Umschalt + Klick: im Chat posten.",
    BOOK_QTY = "Herstellen", BOOK_ONLIST = "auf der Einkaufsliste", BOOK_QTY_HINT = "+ setzt es auf die Einkaufsliste", BOOK_BUY_N = "%d kaufen", BOOK_TOBUY_SUM = "Zu kaufen",
    TIP_JUNK = "Verkauft beim Händler von selbst alle grauen Gegenstände aus deinen Taschen.\n\nEine Zeile im Chat sagt, was es gebracht hat.",
    TIP_REPAIR = "Repariert bei einem Händler, der reparieren kann, von selbst deine ganze Ausrüstung, wenn du das Gold hast.\n\nEine Zeile im Chat sagt, was es gekostet hat.",
    VEND_REPAIRED = "Ausrüstung repariert für %s.", VEND_NOGOLD = "Zu wenig Gold zum Reparieren (%s).", VEND_SOLD = "Plunder verkauft für %s.",
    OPT_PROFTRAINER = "Berufsausbilder auf der Minimap",
    TIP_PROFTRAINER = "Hakt \"Berufsausbilder\" im Tracking-Menü der Minimap von selbst an, beim Einloggen und nach dem Tod.\n\nAus: Fieldkit nimmt den Haken weg und lässt ihn dann in Ruhe.",
    TIP_CLASSTRAINER = "Hakt \"Klassenlehrer\" im Tracking-Menü der Minimap von selbst an, beim Einloggen und nach dem Tod.\n\nAus: Fieldkit nimmt den Haken weg und lässt ihn dann in Ruhe.",
    SK_FREE = "gratis",
    SK_HAVE = "in den Taschen", SK_NOPRICE = "kein Preis",
    BOX_NOSKILL = "Keine Skill-Punkte mehr", BOX_SKILL = "Skill-Punkt",
    BOX_PERPOINT = "Pro Punkt", BOX_FROMBAGS = "Aus Taschen", BOX_BTN_V = "Händler", BOX_BTN_T = "Lehrer",
    BOX_BTN_TIP_V = "Händler, die dieses Rezept verkaufen, der nächste zuerst. Klick auf einen setzt den Richtungspfeil.",
    BOX_BTN_TIP_T = "Lehrer, die dieses Rezept lehren, der nächste zuerst. Klick auf einen setzt den Richtungspfeil.",
    BOX_BTN_NONE_V = "Kein Händler verkauft dieses Rezept.", BOX_BTN_NONE_T = "Kein Lehrer lehrt dieses Rezept.",
    SRC_OTHER_CONT = "anderer Kontinent",
    SEC_SKY = "Skyborne", OPT_LEY = "Leylinien-/Konvergenz-Richtungspfeil",
    TIP_LEY = "Runder Richtungspfeil mit dem Icon deiner Volksfähigkeit zur nächsten Leylinie (Hohe Ordnung) oder Elementar-Konvergenz (Windshaper), kürzlich gesehene zuerst.\n\nBraucht das Addon Skyborne Leyline & Convergence Marker, für diesen Charakter aktiv.\n\nEr bleibt an, auch während dein langer Buff noch läuft: Du kannst ihn jederzeit wieder aufladen.\n\nLinksklick wirkt deine Volksfähigkeit. Umschalt + Ziehen verschiebt ihn.\n\nIst er in Squared Away eingeschaltet, bleibt er hier aus.",
    LEY_MISSING = "Leyline-Addon fehlt", IN_SA = "in Squared Away an",
    MSG_IN_SA = "Das ist in Squared Away eingeschaltet. Schalte es dort aus, um es in Fieldkit zu nutzen.",
}
for k, v in pairs(FW) do L[k] = v end
if GetLocale() == "deDE" then
    for k, v in pairs(FWDE) do L[k] = v end
end

-- sources row in the drawer and the list windows (10 Dec 2026)
local SW = {
    SRC_WIN_T = "Trainers", SRC_WIN_Q = "Quests", SRC_WIN_V = "Vendors", SRC_WIN_D = "Drops",
    SRC_LEARNAT = "Learn at skill %d",
    SRC_Q_DONE = "done", SRC_Q_LOG = "in your log", SRC_Q_OPEN = "open", SRC_Q_SUB = "Quest reward",
    SRC_Q_ID = "Quest ID %d", SRC_Q_GIVER = "Quest giver not in Fieldkit's data yet.",
    SRC_WORLDHEAD = "World drop", SRC_ROW_HINT = "Click: Arrow to this one. Right-click: remove the Arrow.",
    SRC_CHIP_HINT = "Click: open the list.", SRC_BTN_HINT2 = "Right-click: Arrow to the nearest one.",
}
local SWDE = {
    SRC_WIN_T = "Lehrer", SRC_WIN_Q = "Quests", SRC_WIN_V = "Händler", SRC_WIN_D = "Drops",
    SRC_LEARNAT = "Lernbar ab Skill %d",
    SRC_Q_DONE = "erledigt", SRC_Q_LOG = "im Questlog", SRC_Q_OPEN = "offen", SRC_Q_SUB = "Questbelohnung",
    SRC_Q_ID = "Quest-ID %d", SRC_Q_GIVER = "Questgeber noch nicht in Fieldkits Daten.",
    SRC_WORLDHEAD = "Weltdrop", SRC_ROW_HINT = "Klick: Richtungspfeil hierher. Rechtsklick: Richtungspfeil entfernen.",
    SRC_CHIP_HINT = "Klick: Liste öffnen.", SRC_BTN_HINT2 = "Rechtsklick: Richtungspfeil zum nächsten.",
}
for k, v in pairs(SW) do L[k] = v end
if GetLocale() == "deDE" then
    for k, v in pairs(SWDE) do L[k] = v end
end

-- Fieldkit lines in Blizzard's tooltips on the recipe page: product and materials (11 Dec 2026)
local RT = {
    RT_SELL = "Sells (after 5 % AH cut)", RT_MATS = "Materials", RT_PROFIT = "Profit", RT_NOAH = "No auction price yet.",
    RT_EACH = "Price each", RT_RECIPE = "For this recipe (%dx)", RT_OWN = "You gather it yourself: counts as free.",
    RT_BAGS = "In your bags", RT_NOPRICE = "No price yet.", RT_VENDOR = "vendor",
    FOR_CHAR = "For %s", YOU_HAVE = "you have %d", CHAR_NEEDS = "%s still needs", CHAR_HAVE = "You have (bags)",
    CHAR_HAVE_BANK = "You have (bags and bank)",
    CHAR_TIP = "What this character still needs for the recipes on their gathering list. Green: you have it and can send it.",
    CHAR_ASOF = "As of %s, when the character was last logged in.",
    -- 13 Dec 2026: UX round (help per window, tab count, gathering list numbers, recipe book)
    HELP_HERE = "Help for this window.",
    MAT_TIP_MISSING = "Still missing:", MAT_TIP_THERE = "Already there:",
    TIP_SHIFT_AH = "Shift + click: into the auction house search when it is open, else into the chat.",
    BOOK_ADDED = "On the shopping list: %s", BOOK_REMOVED = "Taken off the list: %s",
    BOOK_TO_RECIPE = "recipe >", BOOK_TIP_JUMP = "Click: go to the recipe that makes it.",
    BOOK_BACK = "< Back", BOOK_TIP_BACK = "Back to where you were before the jump.",
    BOOK_TIP_AH = "Shift + click: into the auction house search.",
    YOU = "(you)", OR = "or", AMT_TIP = "How many to make: the gathering list plans the materials for this many.", AMT_TIP2 = "- and + or the mouse wheel. Shift: 5 at a time.", SELF_TIP = "Your recipes on the gathering list and what you still need for them. Your other characters see this too.",
}
local RTDE = {
    RT_SELL = "Verkauf (nach 5 % AH-Gebühr)", RT_MATS = "Material", RT_PROFIT = "Gewinn", RT_NOAH = "Noch kein Auktionspreis.",
    RT_EACH = "Preis pro Stück", RT_RECIPE = "Für dieses Rezept (%dx)", RT_OWN = "Sammelst du selbst: zählt als kostenlos.",
    RT_BAGS = "In deinen Taschen", RT_NOPRICE = "Noch kein Preis.", RT_VENDOR = "Händler",
    FOR_CHAR = "Für %s", YOU_HAVE = "du hast %d", CHAR_NEEDS = "%s braucht noch", CHAR_HAVE = "Du hast (Taschen)",
    CHAR_HAVE_BANK = "Du hast (Taschen und Bank)",
    CHAR_TIP = "Was dieser Charakter für die Rezepte auf seiner Sammelliste noch braucht. Grün: Du hast es und kannst es schicken.",
    CHAR_ASOF = "Stand %s, als der Charakter zuletzt eingeloggt war.",
    HELP_HERE = "Hilfe zu diesem Fenster.",
    MAT_TIP_MISSING = "Fehlt noch:", MAT_TIP_THERE = "Schon da:",
    TIP_SHIFT_AH = "Umschalt + Klick: in die Suche des Auktionshauses, wenn es offen ist, sonst in den Chat.",
    BOOK_ADDED = "Auf der Einkaufsliste: %s", BOOK_REMOVED = "Von der Liste genommen: %s",
    BOOK_TO_RECIPE = "Rezept >", BOOK_TIP_JUMP = "Klick: zum Rezept, das es herstellt.",
    BOOK_BACK = "< Zurück", BOOK_TIP_BACK = "Zurück dorthin, wo du vor dem Sprung warst.",
    BOOK_TIP_AH = "Umschalt + Klick: in die Suche des Auktionshauses.",
    YOU = "(du)", OR = "oder", AMT_TIP = "Wie viele du herstellen willst: Die Sammelliste plant die Materialien für diese Menge.", AMT_TIP2 = "- und + oder das Mausrad. Umschalt: 5 auf einmal.", SELF_TIP = "Deine Rezepte auf der Sammelliste und was du dafür noch brauchst. Deine anderen Charaktere sehen das auch.",
}
for k, v in pairs(RT) do L[k] = v end
if GetLocale() == "deDE" then
    for k, v in pairs(RTDE) do L[k] = v end
end
