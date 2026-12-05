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
    NO_TARGETS = "Nothing to gather yet. Open each profession window once so Fieldkit can read your recipes.",
    ALL_OFF = "All professions are switched off. Switch them on in the settings (/fk config).",
    SKILL_OK = "%s ok",
    SKILL_LOW = "%s %d/%d",
    NO_SKILL = "no %s",
    MAKE_FROM = "you make it",
    READY_TO_CRAFT = "Everything there: make %s",
    TARGET_TIP_AUTO = "Best recipe for this character right now (chosen by Fieldkit).",
    TARGET_TIP_PIN = "Pinned by you in \"Useful now\" (shift + right-click).",
    TARGET_TIP_TRACK = "Ticked with \"Track recipe\" in the profession window. Fieldkit lists what you still need for it.",
    TARGET_TIP_REMOVE = "Right-click: take it off the list.",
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
    MAT_TIP_HAVE = "In your bags: %d",
    MAT_TIP_BANK = "In bags and bank: %d",
    MAT_TIP_GATHER = "You can gather this yourself with %s.",
    MAT_TIP_GATHER_LOW = "Needs %s %d. You have %d.",
    MAT_TIP_GATHER_NONE = "Gathered with %s, which you do not have.",
    MAT_TIP_VENDOR = "Sold by vendors.",
    MAT_TIP_PRICE = "Price seen at a vendor: %s",
    MAT_TIP_AH = "Buy it at the auction house, or get it as loot.",
    MAT_TIP_MAKE = "You make this yourself (%s). Its materials are listed too.",
    RESIZE_TIP = "Drag to make the list bigger or smaller.",
    PIN_MARK = "(list)",
    PIN_HINT = "Shift + right-click: put on the gathering list or take it off.",
    ITEM_TIP = "Fieldkit: gathering list needs %d (you have %d)",

    -- chat
    CAP_REACHED = "%s: skill cap %d reached, visit your trainer.",

    -- FK button and minimap button
    FK_LEFT = "Left-click: show or hide the Fieldkit window",
    FK_RIGHT = "Right-click: settings",
    MM_LEFT = "Left-click: show or hide the gathering list",
    MM_RIGHT = "Right-click: settings",
    MM_DRAG = "Drag: move the button",

    -- settings window
    SETTINGS = "Settings",
    SEC_WINDOW = "Window",
    SEC_LIST = "Gathering list",
    SEC_PROFS = "Professions on the list",
    SEC_HINTS = "Hints",
    OPT_AUTO = "Open with the profession window",
    TIP_AUTO = "The Fieldkit window opens by itself next to the profession window and closes with it.",
    OPT_FK = "FieldKit button at the profession window",
    TIP_FK = "The small FieldKit button above the profession window. Left-click shows or hides Fieldkit, right-click opens these settings.",
    OPT_MM = "Minimap button",
    TIP_MM = "The round button at the minimap. Left-click shows or hides the gathering list, right-click opens these settings, drag moves it.",
    OPT_LIST = "Show the gathering list",
    TIP_LIST = "A small list that stays on screen and shows what you still need for your target recipes: what you can gather yourself, what a vendor sells and what you have to buy at the auction house.",
    OPT_COMBAT = "Also in combat",
    TIP_COMBAT = "Off: the gathering list hides while you fight and comes back afterwards.",
    OPT_BANK = "Count the bank",
    TIP_BANK = "Items in your bank count as well. The game only knows your bank after you opened it once.",
    OPT_RESOLVE = "Make intermediate items",
    TIP_RESOLVE = "If you can make a material yourself (for example bars with Smelting), the list also shows what you need for it, for example the ore.",
    OPT_STACK = "Amount for consumables",
    TIP_STACK = "How many food, potions, bandages or stones the list plans for. Gear is always 1. Change single recipes with the mouse wheel in the list.",
    TIP_PROF = "Show this profession on the gathering list. The box in the list header does the same.",
    NO_PROFS = "No crafting profession found yet.",
    OPT_TRAINER = "Trainer reminder at the skill cap",
    TIP_TRAINER = "One line in the chat when a profession reaches its skill cap, so you know it is time for the trainer.",
    OPT_MATTIP = "Note in item tooltips",
    TIP_MATTIP = "Item tooltips show how many of that item the gathering list still needs.",
    OPT_SOON = "\"Soon\" looks ahead",
    TIP_SOON = "How many skill points ahead the \"Soon\" part in \"Learn next\" looks.",
    SKILL_POINTS = "%d skill",
    BTN_LIST = "Gathering list",
    TIP_BTN_LIST = "Show or hide the gathering list.",
    BTN_INFO = "Info",
    TIP_BTN_INFO = "Explains the gathering list and the buttons.",
    BTN_RESET = "Reset positions",
    TIP_BTN_RESET = "Puts the Fieldkit window and the gathering list back in the middle of the screen, the list at its normal size.",
    CREDIT = "Trainer data from ForeverDB.net",
    PANEL_TEXT = "Fieldkit has its own settings window.",
    PANEL_BUTTON = "Open settings",

    -- info window
    INFO_TITLE = "Fieldkit: Info",
    INFO = {
        "|cff80c0ffGathering list|r",
        "One block per profession. At the top the target recipe and the amount, below the materials you still need.",
        "|cff40ff40Gather|r: you can gather it yourself with your gathering profession and skill.",
        "|cffffd100Vendor|r: sold by vendors (thread, flux, vials, spices).",
        "|cffff8040AH|r: buy it at the auction house, or get it as loot.",
        "|cff80c0ffMake|r: you make it yourself; its materials are listed too.",
        "Lines that are complete disappear. A profession with everything there shrinks to one green line.",
        " ",
        "|cff80c0ffWhich recipes|r",
        "The recipes you tick with \"Track recipe\" in the profession window. Right-click a recipe line in the list to take it off.",
        "Without a chosen recipe a profession shows one grey suggestion (the best recipe for your character); a click puts it on the list.",
        "Shift + right-click in \"Useful now\" also puts a recipe on the list.",
        "Mouse wheel on a recipe line in the list changes the amount.",
        " ",
        "|cff80c0ffHandling|r",
        "Drag the title bar to move the list, the corner bottom right to resize it.",
        "Click a profession name to fold it in, the box in front of it takes it off the list.",
        "Fieldkit reads recipe materials only while a profession window is open: open each profession once.",
        " ",
        "|cff80c0ffButtons|r",
        "Minimap button: left-click list, right-click settings.",
        "FieldKit button at the profession window: left-click Fieldkit window, right-click settings.",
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
    L.NO_TARGETS = "Noch nichts zu sammeln. Öffne jeden Beruf einmal, damit Fieldkit deine Rezepte lesen kann."
    L.ALL_OFF = "Alle Berufe sind abgeschaltet. In den Einstellungen (/fk config) kannst du sie wieder einschalten."
    L.SKILL_OK = "%s ok"
    L.SKILL_LOW = "%s %d/%d"
    L.NO_SKILL = "kein %s"
    L.MAKE_FROM = "stellst du her"
    L.READY_TO_CRAFT = "Alles da: %s herstellen"
    L.TARGET_TIP_AUTO = "Bestes Rezept für diesen Charakter im Moment (von Fieldkit gewählt)."
    L.TARGET_TIP_PIN = "Von dir in \"Useful now\" angepinnt (Umschalt + Rechtsklick)."
    L.TARGET_TIP_TRACK = "Im Berufsfenster mit \"Rezept listen\" markiert. Fieldkit zeigt, was dir dafür noch fehlt."
    L.TARGET_TIP_REMOVE = "Rechtsklick: von der Liste nehmen."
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
    L.MAT_TIP_HAVE = "In den Taschen: %d"
    L.MAT_TIP_BANK = "In Taschen und Bank: %d"
    L.MAT_TIP_GATHER = "Kannst du selbst sammeln, mit %s."
    L.MAT_TIP_GATHER_LOW = "Braucht %s %d. Du hast %d."
    L.MAT_TIP_GATHER_NONE = "Wird mit %s gesammelt, das hast du nicht."
    L.MAT_TIP_VENDOR = "Gibt es beim Händler."
    L.MAT_TIP_PRICE = "Preis beim Händler gesehen: %s"
    L.MAT_TIP_AH = "Im Auktionshaus kaufen oder als Beute holen."
    L.MAT_TIP_MAKE = "Stellst du selbst her (%s). Die Materialien dafür stehen auch in der Liste."
    L.RESIZE_TIP = "Ziehen macht die Liste größer oder kleiner."
    L.PIN_MARK = "(Liste)"
    L.PIN_HINT = "Umschalt + Rechtsklick: auf die Sammelliste setzen oder wieder abnehmen."
    L.ITEM_TIP = "Fieldkit: Sammelliste braucht %d (du hast %d)"
    L.CAP_REACHED = "%s: Skill-Grenze %d erreicht, geh zum Lehrer."
    L.FK_LEFT = "Linksklick: Fieldkit-Fenster zeigen oder verstecken"
    L.FK_RIGHT = "Rechtsklick: Einstellungen"
    L.MM_LEFT = "Linksklick: Sammelliste zeigen oder verstecken"
    L.MM_RIGHT = "Rechtsklick: Einstellungen"
    L.MM_DRAG = "Ziehen: Button verschieben"
    L.SETTINGS = "Einstellungen"
    L.SEC_WINDOW = "Fenster"
    L.SEC_LIST = "Sammelliste"
    L.SEC_PROFS = "Berufe in der Liste"
    L.SEC_HINTS = "Hinweise"
    L.OPT_AUTO = "Mit dem Berufsfenster öffnen"
    L.TIP_AUTO = "Das Fieldkit-Fenster geht von selbst neben dem Berufsfenster auf und mit ihm wieder zu."
    L.OPT_FK = "FieldKit-Button am Berufsfenster"
    L.TIP_FK = "Der kleine FieldKit-Button über dem Berufsfenster. Linksklick zeigt oder versteckt Fieldkit, Rechtsklick öffnet diese Einstellungen."
    L.OPT_MM = "Minimap-Button"
    L.TIP_MM = "Der runde Button an der Minimap. Linksklick zeigt oder versteckt die Sammelliste, Rechtsklick öffnet diese Einstellungen, Ziehen verschiebt ihn."
    L.OPT_LIST = "Sammelliste zeigen"
    L.TIP_LIST = "Eine kleine Liste, die am Bildschirm bleibt und zeigt, was dir für deine Ziel-Rezepte noch fehlt: was du selbst sammeln kannst, was es beim Händler gibt und was du im Auktionshaus kaufen musst."
    L.OPT_COMBAT = "Auch im Kampf"
    L.TIP_COMBAT = "Aus: Die Sammelliste verschwindet während des Kampfs und kommt danach wieder."
    L.OPT_BANK = "Bank mitzählen"
    L.TIP_BANK = "Was in deiner Bank liegt, zählt auch. Das Spiel kennt deine Bank erst, wenn du sie einmal geöffnet hast."
    L.OPT_RESOLVE = "Zwischenprodukte herstellen"
    L.TIP_RESOLVE = "Wenn du ein Material selbst herstellen kannst (zum Beispiel Barren durch Verhütten), zeigt die Liste auch, was du dafür brauchst, zum Beispiel das Erz."
    L.OPT_STACK = "Menge bei Verbrauchsgütern"
    L.TIP_STACK = "Für wie viel Essen, Tränke, Verbände oder Steine die Liste plant. Ausrüstung ist immer 1. Einzelne Rezepte änderst du mit dem Mausrad in der Liste."
    L.TIP_PROF = "Diesen Beruf in der Sammelliste zeigen. Das Kästchen in der Kopfzeile der Liste macht dasselbe."
    L.NO_PROFS = "Noch kein Herstellungsberuf gefunden."
    L.OPT_TRAINER = "Lehrer-Erinnerung an der Skill-Grenze"
    L.TIP_TRAINER = "Eine Zeile im Chat, wenn ein Beruf seine Skill-Grenze erreicht, damit du weißt, dass es Zeit für den Lehrer ist."
    L.OPT_MATTIP = "Hinweis im Gegenstands-Tooltip"
    L.TIP_MATTIP = "Gegenstands-Tooltips zeigen, wie viel davon die Sammelliste noch braucht."
    L.OPT_SOON = "\"Bald\" schaut voraus"
    L.TIP_SOON = "Wie viele Skillpunkte der Teil \"Soon\" in \"Learn next\" vorausschaut."
    L.SKILL_POINTS = "%d Skill"
    L.BTN_LIST = "Sammelliste"
    L.TIP_BTN_LIST = "Sammelliste zeigen oder verstecken."
    L.BTN_INFO = "Info"
    L.TIP_BTN_INFO = "Erklärt die Sammelliste und die Buttons."
    L.BTN_RESET = "Positionen zurücksetzen"
    L.TIP_BTN_RESET = "Setzt das Fieldkit-Fenster und die Sammelliste zurück in die Bildschirmmitte, die Liste in normaler Größe."
    L.CREDIT = "Lehrer-Daten von ForeverDB.net"
    L.PANEL_TEXT = "Fieldkit hat ein eigenes Einstellungsfenster."
    L.PANEL_BUTTON = "Einstellungen öffnen"
    L.INFO_TITLE = "Fieldkit: Info"
    L.INFO = {
        "|cff80c0ffSammelliste|r",
        "Ein Block pro Beruf. Oben das Ziel-Rezept mit der Menge, darunter die Materialien, die dir noch fehlen.",
        "|cff40ff40Sammeln|r: kannst du mit deinem Sammelberuf und Skill selbst sammeln.",
        "|cffffd100Händler|r: gibt es beim Händler (Faden, Fluss, Phiolen, Gewürze).",
        "|cffff8040AH|r: im Auktionshaus kaufen oder als Beute holen.",
        "|cff80c0ffHerstellen|r: stellst du selbst her; die Materialien dafür stehen auch da.",
        "Vollständige Zeilen verschwinden. Ein Beruf, für den alles da ist, schrumpft auf eine grüne Zeile.",
        " ",
        "|cff80c0ffWelche Rezepte|r",
        "Die Rezepte, die du im Berufsfenster mit \"Rezept listen\" markierst. Rechtsklick auf eine Rezeptzeile in der Liste nimmt es wieder ab.",
        "Ohne gewähltes Rezept zeigt ein Beruf einen grauen Vorschlag (das beste Rezept für deinen Charakter); ein Klick nimmt ihn auf.",
        "Umschalt + Rechtsklick in \"Useful now\" nimmt ein Rezept auch auf.",
        "Mausrad auf einer Rezeptzeile in der Liste ändert die Menge.",
        " ",
        "|cff80c0ffBedienung|r",
        "Titelleiste ziehen verschiebt die Liste, die Ecke rechts unten ändert die Größe.",
        "Klick auf einen Berufsnamen klappt ihn zu, das Kästchen davor nimmt ihn aus der Liste.",
        "Fieldkit liest die Materialien nur, solange ein Berufsfenster offen ist: jeden Beruf einmal öffnen.",
        " ",
        "|cff80c0ffButtons|r",
        "Minimap-Button: Linksklick Liste, Rechtsklick Einstellungen.",
        "FieldKit-Button am Berufsfenster: Linksklick Fieldkit-Fenster, Rechtsklick Einstellungen.",
        "/fk config Einstellungen, /fk list Sammelliste.",
    }
end

ns.L = L
