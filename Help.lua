-- Fieldkit [Forever] - info window (11 Dec 2026, Andreas)
-- Looks like the setup window. The window is built from the list of Abschnitte below:
--   order = position (smaller numbers on top), title = heading, text = paragraphs,
--   image = optional picture left of the text (path without extension), size = its size in pixels.
--   For a picture that is not square: w, h = shown size, crop = { left, right, top, bottom } (0..1)
--   when the picture sits in a larger square texture.
--   rows = { { "Begriff", "Erklärung" }, ... }: two columns under the text, the term in gold
--   (labelW = width of the term column, default 150). Lines starting with "• " are list points.
-- The texts follow the help document Fieldkit_Hilfe_Dokumentation_v0.6.3.docx.
-- To move an Abschnitt, change its order. To add one, add an entry anywhere in the list.
-- The texts are German for now; locale files come later.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local IMG = "Interface\\AddOns\\Fieldkit\\"

ns.HelpSections = {
    {
        order = 10,
        title = "Was ist Fieldkit?",
        image = IMG .. "Fieldkit_logo", size = 72,
        text = {
            "Fieldkit ist ein aufgeräumter Berufe- und Sammelhelfer für WoW Forever. Es öffnet sich direkt neben dem Berufefenster und begleitet dich vom ersten Skillpunkt bis zum Meisterrang: beim Herstellen, beim Sammeln, im Auktionshaus und auf dem Weg zu Lehrern und Händlern.",
        },
        rows = {
            { "Alle Rezepte", "Alle 2.494 Rezepte aller Berufe mit Materialien, Skillfarben und Fundorten, auch die ungelernten." },
            { "Eine Sammelliste", "Markierte Rezepte aller Charaktere auf einer Liste, aufgeteilt nach Händler, Herstellen, Sammeln und AH." },
            { "Wegweiser", "Ein runder Pfeil mit Entfernung und Tönen zu Lehrern, Händlern, Kräutern, Erzen und Leylinien." },
            { "Preise und Gold", "Eigener AH-Scan: Kosten, Gewinn nach 5 % Gebühr und der günstigste Weg zum nächsten Skillpunkt." },
        },
        labelW = 130,
    },
    {
        order = 20,
        key = "start",
        title = "Schnellstart und Bedienung",
        image = IMG .. "Fieldkit_minimap", size = 40,
        text = {
            "Fieldkit öffnet sich von selbst mit dem nächsten Berufefenster. Diese Elemente brauchst du am häufigsten:",
        },
        rows = {
            { "Fieldkit-Icon", "In der Titelleiste jedes Fieldkit-Fensters: schließt alle Fieldkit-Fenster, auch die Sammelliste, und bringt dich zurück zur Übersicht. Nur das Berufefenster bleibt offen und springt auf den Tab \"Berufe\" (im Kampf nicht)." },
            { "Minimap-Button", "Linksklick: Fieldkit-Fenster. Rechtsklick: Sammelliste. Umschalt + Klick: Setup. Strg + Klick: Berufe aller Charakter. Ziehen: am Rand verschieben." },
            { "Titelleiste", "Im Berufefenster, von links: FieldKit (Übersicht), Werkbank, Sammelliste an/aus, Berufe aller Charakter, Lehrer, Händler, Rezeptbuch, Info (?) und Setup." },
            { "Info", "Das \"?\" in der Titelleiste oder der Info-Button im Setup öffnet diese Hilfe." },
        },
        labelW = 120,
    },
    {
        order = 30,
        key = "gather",
        title = "Sammelliste",
        image = IMG .. "Fieldkit_help_sammelliste", w = 380, h = 266, crop = { 0, 1, 0, 359 / 512 },
        text = {
            "Die Sammelliste zeigt, welche Materialien dir für deine Rezepte noch fehlen, für alle deine Charaktere. Sie kann offen bleiben und zählt aus Taschen und auf Wunsch aus der Bank herunter.",
            "• Rezepte hinzufügen: Stern in der Rezeptliste oder \"Rezept listen\". Die Menge mit [-] und [+] auf der Rezeptseite (Mausrad, Umschalt = 5er-Schritte). Rüstung und Waffen starten mit 1, alles andere mit 10.",
            "• |cffffd100Händler|r mit Preis (Klick setzt den Wegweiser), |cff66aaffHerstellen|r (Materialien eingerückt darunter mit \"oder\"), |cff33ff33Sammeln|r (Kräuter, Erze, Leder, Fische), |cffff8020AH|r für alles andere. Grünes \"ok\": dein Skill reicht.",
            "• Oben steht \"(du)\". Darunter zeigen \"Für ...\"-Blöcke, was deinen anderen Charakteren fehlt, mit dem Datum ihres letzten Logins. Grünes \"du hast N\": du kannst es schicken.",
            "• Auf Wunsch eigene Blöcke für Kräuterkunde, Bergbau, Kürschnerei und Angeln mit deinem Vorrat und seinem AH-Wert.",
            "• Die Zahl rechts ist das, was noch fehlt. Wie viel du schon hast und wofür, steht im Tooltip.",
            "• Umschalt + Klick auf ein Material: bei offenem Auktionshaus in dessen Suche, sonst in den Chat.",
        },
    },
    {
        order = 40,
        key = "recipelist",
        title = "Rezeptliste und Rezeptseite",
        text = {
            "Im Berufefenster legt sich die Fieldkit-Rezeptliste genau über die linke Hälfte. Rechts auf der Rezeptseite steht ein eigener Fieldkit-Block.",
            "• Gelernte Rezepte in ihren Skillfarben, ungelernte in der Qualitätsfarbe des Gegenstands. Die Zahl rechts ist der Skill, ab dem du das Rezept lernen kannst. \"~\" vor einer Zahl heißt: geschätzt.",
            "• Zeichen vor dem Namen: Stern = auf der Sammelliste, |cff33ff33+|r = macht deinen Charakter stärker, [n] = so oft kannst du es aus deinen Taschen herstellen.",
            "• Suche nach Rezepten oder Zutaten. Filter nach Quelle, Skillpunkten, \"Jetzt herstellbar\", \"Macht mich stärker\" oder \"Neu in Forever\". Mit \"Anwenden\" bestätigen.",
            "• Bei ungelernten Rezepten zeigen Chips (Lehrer, Händler, Beute, Quest, Truhe) die nächste Zone. Linksklick: Fundortliste. Rechtsklick: Wegweiser.",
            "• Der Fieldkit-Block zeigt Gewinn, Verkauf nach 5 % AH-Gebühr, Materialkosten, Skillbalken und Skillchance, darunter Händler, Lehrer und die Menge für die Sammelliste.",
            "• \"Kennt: Name\" im Tooltip: dieser Charakter kann das Rezept schon.",
        },
    },
    {
        order = 50,
        key = "tabs",
        title = "Die Tabs im Fieldkit-Fenster",
        rows = {
            { "Übersicht", "Alle Berufe mit Skillbalken. Ein goldener Balken heißt: Maximum erreicht, Zeit für den Lehrer. Klick auf einen Beruf (>) springt in den passenden Tab." },
            { "Lernen", "Die Zahl im Tab: so viele Rezepte kannst du jetzt beim Lehrer lernen. Darin: was du jetzt lernen kannst, was in den nächsten 25 Punkten kommt (einstellbar) und wofür du den nächsten Rang brauchst." },
            { "Skillen", "Der günstigste Weg zum nächsten Skillpunkt. \"Alles kaufen (schnell)\" oder \"Selbst sammeln, was ich kann\"." },
            { "Gold", "Rezepte nach Gewinn im AH. Selbst Gesammeltes zählt als kostenlos." },
        },
        labelW = 100,
    },
    {
        order = 60,
        key = "book",
        title = "Rezeptbuch",
        text = {
            "• Alle Rezepte aller Berufe, auch für einen Bankcharakter ohne Beruf. Öffnen mit dem Buch-Icon oder /fk buch.",
            "• Button \"Lehrer\": wähle oben einen Beruf, dann zeigt er alle Lehrer deiner Fraktion, der nächste zuerst. Ein Klick setzt den Arrow. Ideal, um einen neuen Beruf zu lernen.",
            "• Mit [+] kommt ein Rezept samt Menge auf die Einkaufsliste. Sie rechnet aus, was du hast, was fehlt und was es kostet.",
            "• Material mit \"Rezept >\": ein Klick springt zum Rezept, das es herstellt. \"< Zurück\" oben links bringt dich zurück.",
            "• Umschalt + Klick postet ein Rezept im Chat, bei offenem Auktionshaus kommt es in dessen Suche.",
        },
    },
    {
        order = 62,
        key = "overview",
        title = "Übersicht",
        text = {
            "Deine Berufe auf einen Blick. Öffnen mit dem FieldKit-Button, Linksklick aufs Minimap-Icon oder /fk. Sie öffnet sich auch mit dem Berufefenster.",
            "• Seite 1: ein Badge pro Beruf, oben die zwei Hauptberufe, darunter Erste Hilfe, Angeln und Kochkunst. Jedes Badge zeigt Rang, Skill, Balken und eine Zeile: |cffff8040Limit erreicht|r, |cffffff00Limit fast erreicht|r, |cff40ff40Rezepte lernbar|r oder alles in Ordnung.",
            "• Nicht gelernte Berufe stehen als graues Badge da (z. B. \"Angeln nicht gelernt\"). Bei Nebenberufen setzt \"Lehrer-Arrow\" den Arrow zum nächsten Lehrer.",
            "• Seite 2 (Klick auf ein Badge): der nächste Rang mit Lehrer-Arrow und was du als Nächstes lernen kannst, aufgeteilt in Jetzt lernbar, Bald lernbar und Nach dem nächsten Rang. Rezepte von Händlern, Drops und Quests klappst du mit einem Klick auf. Klick auf ein Rezept setzt den Arrow, Rechtsklick entfernt ihn.",
            "• Unten: Werkbank mit diesem Beruf, bei Bergbau und Kräuterkunde der Erz- bzw. Kräuter-Arrow.",
            "• Das alte Fieldkit-Fenster gibt es vorerst noch mit /fk alt.",
        },
    },
    {
        order = 65,
        key = "workbench",
        title = "Werkbank",
        text = {
            "Was du jetzt herstellen solltest. Öffnen mit dem Amboss-Icon in der Titelleiste (gleich nach FieldKit) oder /fk werkbank.",
            "• Oben drei Empfehlungen, die sich laufend neu berechnen: |cffffd100Billigster Skillpunkt|r, |cffffd100Meistes Gold|r und |cffffd100Am einfachsten|r. Ein Klick zeigt das Rezept rechts.",
            "• |cffffd100Empfohlen|r: zuerst Skillpunkte, zum Nettopreis (Einkauf minus Gewinn beim Verkauf), danach was Gold bringt. |cffffd100Skillen|r: billigster Punkt zuerst. |cffffd100Gold|r: Gewinn nach 5 % AH-Gebühr. |cffffd100Einfach|r: am wenigsten fehlende Materialien, alles in den Taschen zuerst.",
            "• Rechts die Materialien als Icons mit \"hast/brauchst\" und woher sie kommen: Taschen, selbst sammeln (kostenlos, AH-Preis grau daneben), Händler oder AH. Klick auf ein Händler-Material setzt den Arrow zum nächsten Händler, Umschalt + Klick sucht es im Auktionshaus.",
            "• Am Auktionshaus prüft Fieldkit die Materialien, die du kaufen musst, live: wie viele angeboten werden und was die Menge, die du brauchst, wirklich kostet. \"nicht im AH\" ist rot, Rezepte mit fehlender Ware rutschen nach unten.",
            "• \"Im AH suchen\" legt bei jedem Klick das nächste fehlende Material in die AH-Suche. Rechtsklick auf ein Rezept oder \"Auf die Liste\" setzt es auf die Sammelliste.",
            "• |cffffd100Alle|r (links neben deinen Berufen): alle Berufe in einer Liste, das Berufs-Icon steht in jeder Zeile.",
            "• |cffffd100Rohware|r: Kräuter, Erz, Stein, Leder, Fisch und Stoff in deinen Taschen mit AH-Wert. Rechts steht, was Verarbeiten pro Stück bringt und ob Verkaufen oder Verarbeiten mehr lohnt. Orange Wert = Verarbeiten lohnt mehr.",
        },
    },
    {
        order = 70,
        key = "chars",
        title = "Berufe aller Charakter",
        image = IMG .. "Fieldkit_eye", size = 32,
        text = {
            "Strg + Klick auf den Minimap-Button, die Titelleiste oder /fk chars. Alle Charaktere deines Kontos mit Klasse, Stufe, Berufen, Skill und Rezepten. Die Suche beantwortet: Wer kennt dieses Rezept?",
            "• Ausblenden: Maus über einen Charakter, dann auf das Auge klicken. Er verschwindet aus dieser Liste und aus der Sammelliste. In Tooltips zählt er weiter.",
            "• Wieder einblenden: unten auf \"+ N ausgeblendet\" klicken, dann auf das durchgestrichene Auge.",
            "• Rechtsklick auf einen Charakter: Ausblenden, Wieder einblenden oder |cffff6060Charakter vergessen|r.",
            "• Vergessen ist für gelöschte Charaktere: Fieldkit löscht nach einer Rückfrage alle Daten. Das geht nicht rückgängig. Loggt er sich wieder ein, wird er neu erfasst. Deinen eingeloggten Charakter kannst du weder ausblenden noch vergessen.",
        },
    },
    {
        order = 80,
        title = "Tooltips",
        text = {
            "Alle Zusätze von Fieldkit in Tooltips beginnen mit \"Fieldkit\".",
            "• Gegenstände zeigen, welcher deiner Charaktere sie herstellen oder sammeln kann.",
            "• Rüstung und Waffen aus Rezepten: pro Charakter |cff33ff33besser (+)|r oder |cffff4d4dschlechter|r als das, was er trägt, und in wie vielen Stufen er es tragen kann.",
            "• \"Sammelliste braucht N (du hast M)\" direkt im Gegenstand (abschaltbar).",
            "• Auktionspreise immer mit Datum, damit du weißt, wie aktuell sie sind.",
        },
    },
    {
        order = 90,
        title = "Wegweiser, Sammelpfeile und Leylinien",
        text = {
            "• Fieldkit-Arrow: runder Pfeil mit Entfernung und Tönen. Höher = rechts drehen, tiefer = links drehen, Klick = auf Kurs, Glocke = angekommen. Rechtsklick blendet ihn aus. Umschalt + Ziehen verschiebt ihn (bei offenem Setup auch ohne Umschalt). Umschalt + Rechtsklick öffnet ein Menü: Kräuter und Erz sammeln (nur mit dem Beruf), Pfeil zum nächsten Reparierer oder Lehrer, Händlerliste, Lehrerliste, Werkbank, Rezeptbuch, Sammelliste, Übersicht, Berufe aller Charakter, Setup.",
            "• Beute-Text: Was du bekommst, schwebt über deinem Charakter nach oben, mit der Anzahl in den Taschen. Grün = für die Berufe dieses Charakters, gelb = für einen anderen deiner Charaktere, grau = der Rest. Bei offenem Setup verschiebbar. Schalter im Setup unter Wegweiser.",
            "• Kräuter- und Erzpfeil: zum nächsten Kraut oder Erz für deinen Skill. Vorbeigelaufene Punkte werden 2 Minuten übersprungen. Braucht GatherMate2.",
            "• Leylinien und Konvergenzen (Skyborne): High Order zur nächsten Leylinie, Windshaper zur nächsten Konvergenz. Verborgen, solange dein langer Buff noch über 10 Minuten läuft.",
            "• Beim Login und nach dem Tod schaltet Fieldkit Kräuter- und Mineraliensuche sowie Klassen- und Berufslehrer in der Minimap-Verfolgung ein.",
        },
    },
    {
        order = 95,
        key = "vendors",
        title = "Händler",
        text = {
            "Das Beutel-Symbol in der Titelleiste des Berufefensters öffnet das Händlerfenster (auch /fk haendler).",
            "• Zone, Umgebung oder Kontinent: welche Händler die Liste zeigt, der nächste oben, mit Entfernung.",
            "• Grün: Der Händler verkauft etwas für die Berufe dieses Charakters (Material oder ein Rezept, das er noch nicht kennt). Grau: alle anderen.",
            "• Klick auf einen Händler klappt seine Waren mit Preisen auf. Der Pfeil rechts oder ein Rechtsklick setzt den Wegweiser.",
            "• Suche: Händlername oder Gegenstand, z. B. \"Grober Faden\". Sucht überall, der nächste oben.",
            "• Reparatur-Symbol: Der Händler repariert. Blass = vermutlich (nach dem Titel), voll = beim Besuch gesehen. \"Pfeil zum nächsten Reparierer\" (auch /fk reparatur).",
            "• In der Rezeptliste steht bei Händler-Materialien ein kleiner Pfeil: Klick setzt den Wegweiser zum nächsten Händler.",
            "• Schmiede, Amboss, Kochfeuer: Braucht ein Rezept eins davon und keins ist in der Nähe, steht auf der Rezeptseite ein Knopf mit Entfernung, Klick setzt den Pfeil. Auch im Menü am Pfeil (Umschalt + Rechtsklick) und mit /fk schmiede, /fk amboss, /fk feuer. Orte aus Classic-Daten (CMaNGOS); wo du in Forever herstellst, merkt sich Fieldkit den Ort dazu.",
        },
    },
    {
        order = 97,
        key = "teachers",
        title = "Lehrer",
        text = {
            "Das Zauberbuch-Icon in der Titelleiste des Berufefensters öffnet das Lehrerfenster (auch /fk lehrer).",
            "• Zone, Umgebung oder Kontinent: welche Lehrer die Liste zeigt, der nächste oben, mit Entfernung.",
            "• Grün: Der Lehrer hat etwas, das dieser Charakter in seinen Berufen noch lernen kann. \"3 neu\" = so viel davon geht jetzt gleich.",
            "• \"bis 150\": der höchste Rang, den der Lehrer wirklich lehrt. Der Titel unter seinem Namen sagt das nicht: Ein Alchimiegeselle lehrt nur bis 75.",
            "• Klick auf einen Lehrer klappt Ränge und Rezepte mit Skill und Kosten auf. Das Arrow-Icon rechts oder ein Rechtsklick setzt den Arrow.",
            "• Die Berufe-Icons zeigen nur einen Beruf, \"Meine Berufe\" nur die eigenen. Die Suche findet Lehrer, Berufe und Rezepte, überall.",
        },
    },
    {
        order = 100,
        title = "Auktionshaus und Händler",
        text = {
            "• Im Auktionshaus: \"Fieldkit: Preise scannen\". Ein Durchlauf speichert den günstigsten Stückpreis für Realm und Fraktion, für alle deine Charaktere. Auf Wunsch automatisch, höchstens alle 2 Stunden.",
            "• Beim Händler verkauft Fieldkit auf Wunsch graue Gegenstände und repariert. Eine Zeile im Chat sagt, was es gebracht oder gekostet hat.",
        },
    },
    {
        order = 110,
        key = "settings",
        title = "Einstellungen",
        text = {
            "Öffnen mit /fk config, dem Zahnrad in der Titelleiste oder Umschalt + Klick auf den Minimap-Button. Jeder Schalter hat einen Tooltip.",
        },
        rows = {
            { "Allgemein", "Mit dem Berufefenster öffnen, Buttons, Minimap-Button, Plunder verkaufen und reparieren" },
            { "Preise", "Preisquelle (Automatisch, Fieldkit oder Auctionator) und automatischer Scan" },
            { "Lernen", "Erinnerung an den Lehrer und wie weit \"Bald\" vorausschaut" },
            { "Wegweiser", "Größe des Pfeils, Meter oder Yards, Töne, Minimap-Verfolgung" },
            { "Skyborne", "Leylinien- und Konvergenzpfeil" },
            { "Sammelliste", "Anzeigen, auch im Kampf, Bank mitzählen, Zwischenprodukte, Anzahl herstellen" },
            { "Berufe, Sammler", "Pro Beruf: in der Sammelliste anzeigen, Kräuter- und Erzpfeil, Vorrat" },
        },
        labelW = 120,
    },
    {
        order = 120,
        title = "Zusatzaddons",
        text = {
            "Fieldkit läuft vollständig ohne andere Addons. Einige Funktionen kommen erst mit einem Zusatzaddon dazu. Alle gibt es auf CurseForge.",
        },
        rows = {
            { "GatherMate2", "|cffff6060Nötig|r für den Kräuter- und Erzpfeil. Muss installiert und aktiviert sein." },
            { "GatherMate2_Data", "|cffffd100Empfohlen.|r Viele bekannte Fundorte, auch wo du noch nie gesammelt hast. Fieldkit lädt es selbst." },
            { "Skyborne Leyline &\nConvergence Marker", "|cffff6060Nötig|r für den Leylinien- und Konvergenzpfeil (von tr0tsky)." },
            { "TomTom", "|cff8fbf5aOptional.|r Fieldkit setzt zusätzlich einen TomTom-Wegpunkt auf Weltkarte und Minimap." },
            { "Auctionator", "|cff8fbf5aOptional.|r Zweite Preisquelle; Fieldkit liest bei einem Vollscan mit. Tipp: Auctionator reicht auf dem Charakter, der handelt." },
            { "Squared Away", "|cff8fbf5aOptional.|r Hat Plunder verkaufen, Reparieren und den Leylinienpfeil auch. Ist es dort an, wird der Schalter in Fieldkit grau." },
        },
        labelW = 160,
    },
    {
        order = 130,
        title = "Chat-Befehle",
        text = {
            "Alle Befehle beginnen mit /fk oder /fieldkit.",
        },
        rows = {
            { "/fk", "Fieldkit-Fenster ein oder aus" },
            { "/fk config", "Setup" },
            { "/fk liste", "Sammelliste ein oder aus" },
            { "/fk buch", "Rezeptbuch mit Einkaufsliste" },
            { "/fk chars", "Berufe aller Charakter" },
            { "/fk haendler", "Händlerfenster" },
            { "/fk reparatur", "Pfeil zum nächsten Händler, der repariert" },
            { "/fk beute", "Testzeile des Beute-Texts" },
            { "/fk schmiede, /fk amboss, /fk feuer", "Pfeil zur nächsten Schmiede, zum nächsten Amboss oder Kochfeuer" },
            { "/fk lehrer", "Lehrerfenster" },
            { "/fk lehrer alchemie", "Pfeil zum nächsten Lehrer eines Berufs (auch ohne den Beruf)" },
            { "/fk rezepte", "Fieldkit-Rezeptliste im Berufefenster aus und wieder ein" },
            { "/fk kraut, /fk erz", "Kräuter- oder Erzpfeil ein oder aus (braucht GatherMate2)" },
            { "/fk ley reset", "Alle als \"nicht vorhanden\" markierten Leylinien und Konvergenzen zurückholen" },
            { "/fk auto", "Mit dem Berufefenster öffnen ein oder aus" },
            { "/fk reset", "Fensterposition zurücksetzen" },
            { "/fk x 10", "Angedocktes Fenster 10 Pixel nach rechts (negativ = links)" },
            { "Fehlersuche", "/fk food, /fk foodraw, /fk api, /fk name" },
        },
        labelW = 140,
    },
    {
        order = 140,
        title = "Woher kommen die Daten?",
        text = {
            "• Rezepte, Lehrer, Händler und Fundorte stammen von ForeverDB, wo nötig ergänzt durch Classic-Daten von CMaNGOS. Danke an das ForeverDB-Team!",
            "• Was du im Spiel entdeckst, etwa beim Lehrer oder Händler, verbessert die Daten. Das gilt sofort für alle deine Charaktere, auch für neue.",
            "• Fieldkit bekommt keine Daten von anderen Spielern und schickt nichts weg. Alles bleibt auf deinem Computer.",
            "• Preise kommen aus dem Fieldkit-Scan oder aus Auctionator, immer mit Datum.",
        },
    },
}

------------------------------------------------------------
-- Window (same flat look as the setup window)
------------------------------------------------------------
local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"
local W, MAX_H = 840, 620       -- window width, highest window height (scrolls beyond)
local CARD_W = W - 28           -- width of an Abschnitt
local PAD, GAP = 12, 10         -- inner margin of an Abschnitt, space between Abschnitte

local win, content, sf
local sectionY = {} -- key -> scroll position of its Abschnitt (13 Dec 2026: help opens at the right place)

local function Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(ADDON, "Version") or ""
end

local function Backdrop(f, r, g, b, a)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        f:SetBackdropColor(r, g, b, a)
        f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    end
end

local function MakeWindow()
    local f = CreateFrame("Frame", "FieldkitHelp", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(W, 200)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    Backdrop(f, BG[1], BG[2], BG[3], BG[4])
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(26)
    bar:SetColorTexture(0.10, 0.12, 0.15, 1)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    title:SetText("Fieldkit [Forever] " .. Version() .. ": Info")
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER")
    x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)
    ns.HomeButton(f):SetPoint("RIGHT", x, "LEFT", -4, 0)

    -- scroll area (mouse wheel) for when the Abschnitte are taller than the window
    sf = CreateFrame("ScrollFrame", nil, f)
    sf:SetPoint("TOPLEFT", 14, -36)
    sf:SetPoint("BOTTOMRIGHT", -14, 12)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, content:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 60)))
    end)
    content = CreateFrame("Frame", nil, sf)
    content:SetSize(CARD_W, 10)
    sf:SetScrollChild(content)

    f:Hide()
    tinsert(UISpecialFrames, "FieldkitHelp")
    return f
end

-- one Abschnitt: frame with heading, optional picture on the left, paragraphs on the right
local function MakeSection(s, y)
    local f = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetWidth(CARD_W)
    f:SetPoint("TOPLEFT", 0, y)
    Backdrop(f, 0.09, 0.11, 0.14, 0.95)

    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", PAD, -9)
    t:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    t:SetText(s.title or "")

    local top, left, h = -30, PAD, 0
    if s.image then
        local iw = s.w or s.size or 64
        local ih = s.h or s.size or 64
        local img = f:CreateTexture(nil, "ARTWORK")
        img:SetSize(iw, ih)
        img:SetPoint("TOPLEFT", PAD, top)
        img:SetTexture(s.image)
        if s.crop then img:SetTexCoord(s.crop[1], s.crop[2], s.crop[3], s.crop[4]) end
        left = PAD + iw + PAD
        h = ih
    end

    local textW = CARD_W - left - PAD
    local function Text(x, y, w, str, font)
        local fs = f:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
        fs:SetPoint("TOPLEFT", x, y)
        fs:SetWidth(w)
        fs:SetJustifyH("LEFT")
        fs:SetSpacing(2)
        fs:SetText(str)
        return fs
    end

    local ty = 0
    local paras = s.text or {}
    for i, para in ipairs(paras) do
        -- "• text": green point and an indented text, so wrapped lines line up
        local body = para:match("^• (.*)$")
        local fs
        if body then
            local dot = Text(left, top - ty, 10, "|cff8fbf5a•|r")
            fs = Text(left + 12, top - ty, textW - 12, body)
        else
            fs = Text(left, top - ty, textW, para)
        end
        ty = ty + fs:GetStringHeight() + (i < #paras and (body and 5 or 8) or 0)
    end

    -- two columns: term in gold, explanation next to it
    if s.rows then
        local lw = s.labelW or 150
        if #paras > 0 then ty = ty + 10 end
        for i, row in ipairs(s.rows) do
            local a = Text(left, top - ty, lw - 8, row[1], "GameFontNormal")
            local b = Text(left + lw, top - ty, textW - lw, row[2])
            ty = ty + math.max(a:GetStringHeight(), b:GetStringHeight()) + (i < #s.rows and 6 or 0)
        end
    end
    h = math.max(h, ty)
    f:SetHeight(-top + h + PAD)
    return f:GetHeight()
end

local function Build()
    win = MakeWindow()
    local list = {}
    for i, s in ipairs(ns.HelpSections) do list[#list + 1] = { s = s, i = i } end
    table.sort(list, function(a, b)
        local oa, ob = a.s.order or 0, b.s.order or 0
        if oa ~= ob then return oa < ob end
        return a.i < b.i
    end)
    local y = 0
    for n, e in ipairs(list) do
        if e.s.key then sectionY[e.s.key] = -y end
        y = y - MakeSection(e.s, y) - (n < #list and GAP or 0)
    end
    content:SetHeight(-y)
    win:SetHeight(math.min(MAX_H, -y + 36 + 12))
end

-- key (optional): open at that Abschnitt, e.g. "book" from the recipe book's "?" (13 Dec 2026).
-- Open with the same key again: close. Open with another key: jump there.
function ns.ToggleHelp(key)
    if not win then Build() end
    if win:IsShown() and win.key == key then win:Hide(); return end
    win.key = key
    win:Show()
    local y = (key and sectionY[key]) or 0
    local max = math.max(0, content:GetHeight() - sf:GetHeight())
    sf:SetVerticalScroll(math.min(max, y))
end

-- the small "?" in the title bar of a Fieldkit window: opens the help at that window's Abschnitt
-- 15 Dec 2026 (Andreas): from every window back to the overview: closes every Fieldkit window,
-- the gathering list too, and opens the overview on its first page. Only the overview and
-- Blizzard's profession window stay.
local CLOSE = { "FieldkitBook", "FieldkitWorkbench", "FieldkitChars", "FieldkitCharsMenu", "FieldkitVendors",
    "FieldkitTeachers", "FieldkitSourceWindow", "FieldkitSettings", "FieldkitInfo", "FieldkitHelp", "FieldkitArrowMenu",
    "FieldkitFrame" }
function ns.GoHome()
    if not (ns.Overview and ns.Overview.Home) then return end
    for _, n in ipairs(CLOSE) do
        local w = _G[n]
        if w and w:IsShown() then w:Hide() end
    end
    -- the gathering list: switched off as with its own x
    local list = _G.FieldkitGatherFrame
    if list and list:IsShown() and ns.Gather and ns.Gather.Toggle then
        ns.Gather.Toggle(false)
        -- its icon in the profession window's title bar goes dim
        local b = _G.ProfessionsFrame and ProfessionsFrame.FieldkitListButton
        local fn = b and b:GetScript("OnShow")
        if fn then pcall(fn, b) end
    end
    ns.Overview.Home()
end

-- Blizzard's profession window goes back to its "Berufe" tab too (15 Dec 2026, Andreas).
-- If addon code switched the page, the page's big profession buttons would be filled in by an
-- addon and the game would refuse the next click on them (they cast a spell). So the window is
-- closed, set to that page while hidden, and opened again by a real click on the game's own
-- professions button: an invisible secure button lies over our icon while the mouse is on it.
-- It belongs to UIParent (our windows stay normal windows) and never shows in combat; there the
-- icon only closes Fieldkit's windows.
local homeSecure
local function HomeTip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    local de = GetLocale() == "deDE"
    GameTooltip:SetText(de and "Übersicht" or "Overview", 1, 1, 1)
    GameTooltip:AddLine(de and "Schließt alle Fieldkit-Fenster, auch die Sammelliste, und öffnet die Übersicht. Das Berufefenster bleibt offen und springt auf \"Berufe\"."
        or "Closes every Fieldkit window, the gathering list too, and opens the overview. The profession window stays open and goes back to its first tab.", 1, 0.82, 0, true)
    GameTooltip:Show()
end
local function NeedTab()
    local PF = _G.ProfessionsFrame
    return PF and PF:IsShown() and PF.BookPage and PF.CraftingPage and PF.SelectBookPage
        and not PF.BookPage:IsShown() and _G.ProfessionMicroButton and ProfessionMicroButton:IsEnabled() and HideUIPanel and true or false
end
local function CoverHome(b)
    if InCombatLockdown() or not NeedTab() then return end
    local o = homeSecure
    if not o then
        o = CreateFrame("Button", "FieldkitHomeSecure", UIParent, "SecureActionButtonTemplate")
        homeSecure = o
        o:Hide()
        o:RegisterForClicks("LeftButtonUp")
        o:SetFrameStrata("FULLSCREEN_DIALOG")
        o:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        o:SetAttribute("useOnKeyDown", false)
        o:SetAttribute("type", "click")
        o:SetAttribute("clickbutton", ProfessionMicroButton)
        o:SetScript("PreClick", function()
            local PF = _G.ProfessionsFrame
            if InCombatLockdown() or not NeedTab() then return end
            HideUIPanel(PF)
            PF.BookPage:Show()
            PF.CraftingPage:Hide()
            PF.selectedSkillLine = nil -- else the window opens the last profession again
        end)
        o:SetScript("PostClick", function(self)
            local PF = _G.ProfessionsFrame
            if PF and not PF:IsShown() and not InCombatLockdown() and ShowUIPanel then ShowUIPanel(PF) end
            -- title, portrait and the marked tab; the page itself is already there
            if PF and PF.BookPage:IsShown() then pcall(PF.SelectBookPage, PF) end
            GameTooltip:Hide()
            ns.GoHome()
            if not InCombatLockdown() then self:Hide() end
        end)
        o:SetScript("OnEnter", HomeTip)
        o:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
            if not InCombatLockdown() then self:Hide() end
        end)
        o:SetScript("OnUpdate", function(self)
            if not InCombatLockdown() and not (self.over and self.over:IsVisible()) then self:Hide() end
        end)
        o:RegisterEvent("PLAYER_REGEN_DISABLED")
        o:SetScript("OnEvent", function(self) self:Hide() end)
    end
    local x, y = b:GetCenter()
    if not x then return end
    local k = b:GetEffectiveScale() / UIParent:GetEffectiveScale()
    o.over = b
    o:ClearAllPoints()
    o:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * k, y * k)
    o:SetSize(b:GetWidth() * k, b:GetHeight() * k)
    o:Show()
end

function ns.HomeButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 18, size or 18)
    b:SetNormalTexture("Interface\\AddOns\\Fieldkit\\Fieldkit_logo")
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnClick", function()
        GameTooltip:Hide()
        ns.GoHome()
    end)
    b:SetScript("OnEnter", function(self)
        HomeTip(self)
        CoverHome(self)
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

function ns.HelpButton(parent, key, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 18, size or 18)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    b.text:SetPoint("CENTER")
    b.text:SetText("?")
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    b:SetScript("OnClick", function() ns.ToggleHelp(key) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local de = GetLocale() == "deDE"
        GameTooltip:SetText(de and "Info" or "Info", 1, 1, 1)
        GameTooltip:AddLine(de and "Hilfe zu diesem Fenster." or "Help for this window.", 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end
