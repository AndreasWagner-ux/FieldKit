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
            { "Richtungspfeil", "Zeigt mit Entfernung und Tönen den Weg zu Lehrern, Händlern, Schmieden, Kräutern, Erzen und Leylinien." },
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
            { "Minimap-Button", "Linksklick: Übersicht. Rechtsklick: Sammelliste. Umschalt + Klick: Setup. Strg + Klick: Berufe aller Charakter. Ziehen: am Rand verschieben." },
            { "Fenster", "Jedes weitere Fieldkit-Fenster öffnet sich unter der Titelleiste des vorherigen und ein Stück nach rechts. So bleiben alle Titelleisten sichtbar, ein Klick holt ein Fenster nach vorn." },
            { "Titelleiste", "Im Berufefenster, von links: FieldKit (Übersicht), Werkbank, Sammelliste an/aus, Berufe aller Charakter, Lehrer, Händler, Rezeptbuch, Info (?) und Setup." },
            { "Info", "Das \"?\" in der Titelleiste oder der Info-Button im Setup öffnet diese Hilfe." },
        },
        labelW = 120,
    },
    {
        order = 50,
        key = "gather",
        title = "|TInterface\\Icons\\INV_Misc_Note_02:18|t  Sammelliste",
        image = IMG .. "Fieldkit_help_sammelliste", w = 380, h = 266, crop = { 0, 1, 0, 359 / 512 },
        text = {
            "Die Sammelliste zeigt, welche Materialien dir für deine Rezepte noch fehlen, für alle deine Charaktere. Sie kann offen bleiben und zählt aus Taschen und auf Wunsch aus der Bank herunter.",
            "• Rezepte hinzufügen: Stern in der Rezeptliste oder \"Rezept listen\". Die Menge mit [-] und [+] auf der Rezeptseite (Mausrad, Umschalt = 5er-Schritte). Rüstung und Waffen starten mit 1, alles andere mit 10.",
            "• |cffffd100Händler|r mit Preis (Klick setzt den Richtungspfeil), |cff66aaffHerstellen|r (Materialien eingerückt darunter mit \"oder\"), |cff33ff33Sammeln|r (Kräuter, Erze, Leder, Fische), |cffff8020AH|r für alles andere. Grünes \"ok\": dein Skill reicht.",
            "• Oben steht \"(du)\". Darunter zeigen \"Für ...\"-Blöcke, was deinen anderen Charakteren fehlt, mit dem Datum ihres letzten Logins. Grünes \"du hast N\": du kannst es schicken.",
            "• Auf Wunsch eigene Blöcke für Kräuterkunde, Bergbau, Kürschnerei und Angeln mit deinem Vorrat und seinem AH-Wert.",
            "• Die Zahl rechts ist das, was noch fehlt. Wie viel du schon hast und wofür, steht im Tooltip.",
            "• Umschalt + Klick auf ein Material: bei offenem Auktionshaus in dessen Suche, sonst in den Chat.",
            "• Löschen: Das x am Ende einer Zeile nimmt ein Material von der Liste, neben einem Namen alles von diesem Charakter. Der Papierkorb in der Titelleiste leert die ganze Liste. Dasselbe im Menü per Rechtsklick. Vor dem Löschen eines Charakters oder der ganzen Liste fragt Fieldkit nach.",
        },
    },
    {
        order = 110,
        key = "recipelist",
        title = "Rezeptliste und Rezeptseite",
        text = {
            "Im Berufefenster legt sich die Fieldkit-Rezeptliste genau über die linke Hälfte. Rechts auf der Rezeptseite steht ein eigener Fieldkit-Block.",
            "• Gelernte Rezepte in ihren Skillfarben, ungelernte in der Qualitätsfarbe des Gegenstands. Die Zahl rechts ist der Skill, ab dem du das Rezept lernen kannst. \"~\" vor einer Zahl heißt: geschätzt.",
            "• Zeichen vor dem Namen: Stern = auf der Sammelliste, |cff33ff33+|r = macht deinen Charakter stärker, [n] = so oft kannst du es aus deinen Taschen herstellen.",
            "• Suche nach Rezepten oder Zutaten. Filter nach Quelle, Skillpunkten, \"Jetzt herstellbar\", \"Macht mich stärker\" oder \"Neu in Forever\". Mit \"Anwenden\" bestätigen.",
            "• Bei ungelernten Rezepten zeigen Chips (Lehrer, Händler, Beute, Quest, Truhe) die nächste Zone. Linksklick: Fundortliste. Rechtsklick: Richtungspfeil.",
            "• Der Fieldkit-Block zeigt Gewinn, Verkauf nach 5 % AH-Gebühr, Materialkosten, Skillbalken und Skillchance, darunter Händler, Lehrer und die Menge für die Sammelliste.",
            "• \"Kennt: Name\" im Tooltip: dieser Charakter kann das Rezept schon.",
        },
    },
    {
        order = 90,
        key = "book",
        title = "|TInterface\\Icons\\INV_Misc_Book_09:18|t  Rezeptbuch",
        text = {
            "• Alle Rezepte aller Berufe, auch für einen Bankcharakter ohne Beruf. Öffnen mit dem Buch-Icon oder /fk buch.",
            "• Button \"Lehrer\": wähle oben einen Beruf, dann zeigt er alle Lehrer deiner Fraktion, der nächste zuerst. Ein Klick setzt den Richtungspfeil. Ideal, um einen neuen Beruf zu lernen.",
            "• Mit [+] kommt ein Rezept samt Menge auf die Einkaufsliste. Sie rechnet aus, was du hast, was fehlt und was es kostet.",
            "• Material mit \"Rezept >\": ein Klick springt zum Rezept, das es herstellt. \"< Zurück\" oben links bringt dich zurück.",
            "• Umschalt + Klick postet ein Rezept im Chat, bei offenem Auktionshaus kommt es in dessen Suche.",
        },
    },
    {
        order = 30,
        key = "overview",
        title = "|TInterface\\AddOns\\Fieldkit\\Fieldkit_logo:18|t  Übersicht",
        text = {
            "Deine Berufe auf einen Blick. Öffnen mit dem FieldKit-Button, Linksklick aufs Minimap-Icon oder /fk. Sie öffnet sich auch mit dem Berufefenster.",
            "• Seite 1: ein Badge pro Beruf, oben die zwei Hauptberufe, darunter Erste Hilfe, Angeln und Kochkunst. Jedes Badge zeigt Rang, Skill, Balken und eine Zeile: |cffff8040Limit erreicht|r, |cffffff00Limit fast erreicht|r, |cff40ff40Rezepte lernbar|r oder alles in Ordnung.",
            "• Unten im Badge steht der Lehrer, der jetzt zu deinem Skill passt, mit Entfernung. Kurz vor dem Limit ist es der Lehrer für den nächsten Rang. Ein Klick setzt den Richtungspfeil.",
            "• Nicht gelernte Berufe stehen als graues Badge da (z. B. \"Angeln nicht gelernt\"). Bei Nebenberufen setzt der Button den Richtungspfeil zum nächsten Lehrer.",
            "• Seite 2 (Klick auf ein Badge, das Berufefenster des Spiels schaltet dabei mit um, nicht im Kampf): der nächste Rang mit dem Weg zum Lehrer und was du als Nächstes lernen kannst, aufgeteilt in Jetzt lernbar, Bald lernbar und Nach dem nächsten Rang. Rezepte von Händlern, Drops und Quests klappst du mit einem Klick auf. Klick auf ein Rezept setzt den Richtungspfeil, Rechtsklick entfernt ihn.",
            "• Unten: Werkbank mit diesem Beruf, bei Bergbau und Kräuterkunde der Erz- bzw. Kräuter-Richtungspfeil.",
            "• Das alte Fieldkit-Fenster gibt es vorerst noch mit /fk alt.",
        },
    },
    {
        order = 40,
        key = "workbench",
        title = "|TInterface\\Icons\\Trade_BlackSmithing:18|t  Werkbank",
        text = {
            "Was du jetzt herstellen solltest. Öffnen mit dem Amboss-Icon in der Titelleiste (gleich nach FieldKit) oder /fk werkbank.",
            "• Oben drei Empfehlungen, die sich laufend neu berechnen: |cffffd100Billigster Skillpunkt|r, |cffffd100Meistes Gold|r und |cffffd100Am einfachsten|r. Ein Klick zeigt das Rezept rechts.",
            "• Oben wählst du den Beruf, das Berufefenster des Spiels schaltet dabei mit um (nicht im Kampf). Wechselst du den Beruf im Berufefenster, folgt die Werkbank, außer bei \"Alle\". Ist von Fieldkit nur die Übersicht offen, geht die Werkbank dabei mit diesem Beruf auf. Der Tab \"Berufe\" im Berufefenster bringt dich zurück zur Übersicht. In der Reihe darunter wählst du die Ansicht. |cffffd100Empfohlen|r: zuerst Skillpunkte, zum Nettopreis (Einkauf minus Gewinn beim Verkauf), danach was Gold bringt. |cffffd100Skillen|r: billigster Punkt zuerst. |cffffd100Gold|r: Gewinn nach 5 % AH-Gebühr. |cffffd100Einfach|r: am wenigsten fehlende Materialien, alles in den Taschen zuerst.",
            "• Rechts die Materialien als Icons mit \"hast/brauchst\" und woher sie kommen: Taschen, selbst sammeln (kostenlos, AH-Preis grau daneben), Händler oder AH. Klick auf ein Händler-Material setzt den Richtungspfeil zum nächsten Händler, Umschalt + Klick sucht es im Auktionshaus.",
            "• Am Auktionshaus prüft Fieldkit die Materialien, die du kaufen musst, live: wie viele angeboten werden und was die Menge, die du brauchst, wirklich kostet. \"nicht im AH\" ist rot, Rezepte mit fehlender Ware rutschen nach unten.",
            "• \"Im AH suchen\" legt bei jedem Klick das nächste fehlende Material in die AH-Suche. Rechtsklick auf ein Rezept oder \"Auf die Liste\" setzt es auf die Sammelliste.",
            "• |cffffd100Alle|r (vor deinen Berufen): alle Berufe in einer Liste, das Berufs-Icon steht in jeder Zeile.",
            "• |cffffd100Materialien|r: Kräuter, Erz, Stein, Leder, Fisch und Stoff in deinen Taschen mit AH-Wert. Rechts steht, was Verarbeiten pro Stück bringt und ob Verkaufen oder Verarbeiten mehr lohnt. Orange Wert = Verarbeiten lohnt mehr.",
        },
    },
    {
        order = 60,
        key = "chars",
        title = "|TInterface\\Icons\\INV_Misc_GroupNeedMore:18|t  Berufe aller Charakter",
        image = IMG .. "Fieldkit_eye", size = 32,
        text = {
            "Strg + Klick auf den Minimap-Button, die Titelleiste oder /fk chars. Alle Charaktere deines Kontos mit Klasse, Stufe, Berufen, Skill und Rezepten. Die Suche beantwortet: Wer kennt dieses Rezept?",
            "• |cffffd100Brief-Icon|r: Damit wählst du, wem du Materialien schicken willst, pro Beruf oder am Namen für alle. Hell = an. Nur Berufe, die etwas herstellen, haben eins. Was aus deinen Taschen passt, steht dann in der |cffffd100Versandliste|r am Briefkasten und neben den Taschen, egal wie hoch der Skill ist.",
            "• Versandliste am Briefkasten: \"In den Brief\" legt alles Wichtige für einen Charakter hinein und trägt den Namen ein, ein Klick auf ein Item nur dieses. Abschicken musst du selbst. Was blass unter \"[Name] könnte auch Folgendes brauchen\" steht, braucht der Beruf nur für wenige Rezepte, oder es sind Tränke, Elixiere, fertiges Essen oder Getränke: Das kommt nur in den Brief, wenn du es anklickst. Oranger Punkt = das brauchst du auch selbst. Der Tooltip nennt die Rezepte. Klick auf den Titel klappt die Liste ein. Schalter im Setup unter Allgemein, zum Nachsehen: /fk versand.",
            "• Ausblenden: Maus über einen Charakter, dann auf das Auge klicken. Er verschwindet aus dieser Liste und aus der Sammelliste. In Tooltips zählt er weiter.",
            "• Wieder einblenden: unten auf \"+ N ausgeblendet\" klicken, dann auf das durchgestrichene Auge.",
            "• Rechtsklick auf einen Charakter: Ausblenden, Wieder einblenden oder |cffff6060Charakter vergessen|r.",
            "• Vergessen ist für gelöschte Charaktere: Fieldkit löscht nach einer Rückfrage alle Daten. Das geht nicht rückgängig. Loggt er sich wieder ein, wird er neu erfasst. Deinen eingeloggten Charakter kannst du weder ausblenden noch vergessen.",
        },
    },
    {
        order = 140,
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
        order = 120,
        title = "Richtungspfeil, Beute-Text und Leylinien",
        text = {
            "• Fieldkit-Richtungspfeil: zeigt den Weg mit Entfernung und Tönen. Höher = rechts drehen, tiefer = links drehen, Klick = auf Kurs, Glocke = angekommen. Rechtsklick entfernt das Ziel. Ohne Ziel bleibt ein blasses rundes Icon stehen, damit du das Menü immer öffnen kannst (nicht im Kampf, in Dungeons, beim Fliegen mit dem Flugmeister oder wenn du tot bist). Als Geist zeigt er den Weg zu deiner Leiche. Beides hat einen Schalter im Setup unter Wegweiser. Umschalt + Ziehen verschiebt ihn (bei offenem Setup auch ohne Umschalt). Umschalt + Rechtsklick öffnet ein Menü: Kräuter und Erz sammeln (nur mit dem Beruf), Richtungspfeil zum nächsten Reparierer, zu Schmiede, Amboss, Kochfeuer oder Lehrer, Händlerliste, Lehrerliste, Werkbank, Rezeptbuch, Sammelliste, Übersicht, Berufe aller Charakter, Setup.",
            "• Beute-Text: Was du bekommst, schwebt über deinem Charakter nach oben, mit der Anzahl in den Taschen. Grün = für die Berufe dieses Charakters, gelb = für einen anderen deiner Charaktere, grau = der Rest. Bei offenem Setup verschiebbar. Schalter im Setup unter Wegweiser.",
            "• Kräuter- und Erz-Richtungspfeil: zum nächsten Kraut oder Erz für deinen Skill. Rechtsklick überspringt einen Punkt 2 Minuten lang. Solange du tot bist, ist er aus. Braucht GatherMate2.",
            "• Leylinien und Konvergenzen (Skyborne): High Order zur nächsten Leylinie, Windshaper zur nächsten Konvergenz. Er bleibt an, auch während dein langer Buff noch läuft, denn du kannst ihn jederzeit wieder aufladen. Linksklick wirkt deine Volksfähigkeit, Rechtsklick überspringt den Ort 10 Minuten lang, Umschalt + Ziehen verschiebt ihn. Gerade benutzte Orte werden 30 Minuten übersprungen.",
            "• Beim Login und nach dem Tod schaltet Fieldkit Kräuter- und Mineraliensuche sowie Klassen- und Berufslehrer in der Minimap-Verfolgung ein.",
        },
    },
    {
        order = 80,
        key = "vendors",
        title = "|TInterface\\GossipFrame\\VendorGossipIcon:18|t  Händler",
        text = {
            "Das Beutel-Icon in der Titelleiste des Berufefensters öffnet das Händlerfenster (auch /fk haendler).",
            "• Zone, Umgebung oder Kontinent: welche Händler die Liste zeigt, der nächste oben, mit Entfernung.",
            "• Grün: Der Händler verkauft etwas für die Berufe dieses Charakters (Material oder ein Rezept, das er noch nicht kennt). Grau: alle anderen.",
            "• Klick auf einen Händler klappt seine Waren mit Preisen auf. Das Richtungspfeil-Icon rechts oder ein Rechtsklick setzt den Richtungspfeil.",
            "• Suche: Händlername oder Gegenstand, z. B. \"Grober Faden\". Sucht überall, der nächste oben.",
            "• Reparatur-Icon: Der Händler repariert. Blass = vermutlich (nach dem Titel), voll = beim Besuch gesehen. \"Richtungspfeil zum nächsten Reparierer\" (auch /fk reparatur).",
            "• In der Rezeptliste steht bei Händler-Materialien ein kleines Richtungspfeil-Icon: Klick setzt den Richtungspfeil zum nächsten Händler.",
            "• Schmiede, Amboss, Kochfeuer: Braucht ein Rezept eins davon und keins ist in der Nähe, steht auf der Rezeptseite ein Button mit Entfernung, Klick setzt den Richtungspfeil. Auch im Menü am Richtungspfeil (Umschalt + Rechtsklick) und mit /fk schmiede, /fk amboss, /fk feuer. Orte aus Classic-Daten (CMaNGOS); wo du in Forever herstellst, merkt sich Fieldkit den Ort dazu.",
        },
    },
    {
        order = 70,
        key = "teachers",
        title = "|TInterface\\Spellbook\\Spellbook-Icon:18|t  Lehrer",
        text = {
            "Das Zauberbuch-Icon in der Titelleiste des Berufefensters öffnet das Lehrerfenster (auch /fk lehrer).",
            "• Zone, Umgebung oder Kontinent: welche Lehrer die Liste zeigt, der nächste oben, mit Entfernung.",
            "• Grün: Der Lehrer hat etwas, das dieser Charakter in seinen Berufen noch lernen kann. \"3 neu\" = so viel davon geht jetzt gleich.",
            "• \"bis 150\": der höchste Rang, den der Lehrer wirklich lehrt. Der Titel unter seinem Namen sagt das nicht: Ein Alchimiegeselle lehrt nur bis 75.",
            "• Klick auf einen Lehrer klappt Ränge und Rezepte mit Skill und Kosten auf. Das Richtungspfeil-Icon rechts oder ein Rechtsklick setzt den Richtungspfeil.",
            "• Die Berufe-Icons zeigen nur einen Beruf, \"Meine Berufe\" nur die eigenen. Die Suche findet Lehrer, Berufe und Rezepte, überall.",
        },
    },
    {
        order = 130,
        title = "Auktionshaus, Briefkasten und Händler",
        text = {
            "• Im Auktionshaus: \"Fieldkit: Preise scannen\". Ein Durchlauf speichert den günstigsten Stückpreis für Realm und Fraktion, für alle deine Charaktere. Der Button füllt sich mit dem Fortschritt. Auf Wunsch automatisch (Autoscan im Setup), höchstens alle 2 Stunden; der Button ist dann gesperrt, du musst nichts drücken.",
            "• Am Briefkasten gehen deine Taschen mit auf und beim Verlassen wieder zu. Abschaltbar.",
            "• Beim Händler verkauft Fieldkit auf Wunsch graue Gegenstände und repariert. Eine Zeile im Chat sagt, was es gebracht oder gekostet hat.",
        },
    },
    {
        order = 100,
        key = "settings",
        title = "|TInterface\\Buttons\\UI-OptionsButton:18|t  Einstellungen",
        text = {
            "Öffnen mit /fk config, dem Zahnrad in der Titelleiste oder Umschalt + Klick auf den Minimap-Button. Jeder Bereich hat einen Tab, jeder Schalter einen Tooltip. Unten, in jedem Tab: Sammelliste, Info und \"Fenster zurücksetzen\" (alle Fieldkit-Fenster in die Bildschirmmitte).",
        },
        rows = {
            { "Allgemein", "Mit dem Berufefenster öffnen, Buttons, Minimap-Button, Plunder verkaufen und reparieren, Taschen am Briefkasten" },
            { "Preise", "Preisquelle (Automatisch, Fieldkit oder Auctionator) und automatischer Scan" },
            { "Lernen", "Erinnerung an den Lehrer und wie weit \"Bald\" vorausschaut" },
            { "Wegweiser", "Größe des Richtungspfeils, Meter oder Yards, Töne, Beute-Text, Minimap-Verfolgung" },
            { "Sammelliste", "Anzeigen, auch im Kampf, Bank mitzählen, Zwischenprodukte, Anzahl herstellen" },
            { "Berufe", "Pro Beruf: ob die Sammelliste zeigt, was noch fehlt und was du schon hast, Kräuter- und Erz-Richtungspfeil, Suche auf der Minimap" },
            { "Skyborne", "Leylinien- und Konvergenz-Richtungspfeil (nur bei Skyborne)" },
        },
        labelW = 120,
    },
    {
        order = 150,
        title = "Zusatzaddons",
        text = {
            "Fieldkit läuft vollständig ohne andere Addons. Einige Funktionen kommen erst mit einem Zusatzaddon dazu. Alle gibt es auf CurseForge.",
        },
        rows = {
            { "GatherMate2", "|cffff6060Nötig|r für den Kräuter- und Erz-Richtungspfeil. Muss installiert und aktiviert sein." },
            { "GatherMate2_Data", "|cffffd100Empfohlen.|r Viele bekannte Fundorte, auch wo du noch nie gesammelt hast. Fieldkit lädt es selbst." },
            { "Skyborne Leyline &\nConvergence Marker", "|cffff6060Nötig|r für den Leylinien- und Konvergenz-Richtungspfeil (von tr0tsky)." },
            { "TomTom", "|cff8fbf5aOptional.|r Fieldkit setzt zusätzlich einen TomTom-Wegpunkt auf Weltkarte und Minimap." },
            { "Auctionator", "|cff8fbf5aOptional.|r Zweite Preisquelle; Fieldkit liest bei einem Vollscan mit. Tipp: Auctionator reicht auf dem Charakter, der handelt." },
            { "Squared Away", "|cff8fbf5aOptional.|r Hat Plunder verkaufen, Reparieren und den Leylinien-Richtungspfeil auch. Ist es dort an, wird der Schalter in Fieldkit grau." },
        },
        labelW = 160,
    },
    {
        order = 160,
        title = "Chat-Befehle",
        text = {
            "Alle Befehle beginnen mit /fk oder /fieldkit.",
        },
        rows = {
            { "/fk", "Übersicht ein oder aus" },
            { "/fk werkbank", "Werkbank" },
            { "/fk config", "Setup" },
            { "/fk liste", "Sammelliste ein oder aus" },
            { "/fk buch", "Rezeptbuch mit Einkaufsliste" },
            { "/fk chars", "Berufe aller Charakter" },
            { "/fk haendler", "Händlerfenster" },
            { "/fk haendler faden", "Händlerfenster mit Suche nach einem Händler oder Gegenstand" },
            { "/fk reparatur", "Richtungspfeil zum nächsten Händler, der repariert" },
            { "/fk beute", "Testzeile des Beute-Texts" },
            { "/fk schmiede, /fk amboss, /fk feuer", "Richtungspfeil zur nächsten Schmiede, zum nächsten Amboss oder Kochfeuer" },
            { "/fk lehrer", "Lehrerfenster" },
            { "/fk lehrer alchemie", "Richtungspfeil zum nächsten Lehrer eines Berufs (auch ohne den Beruf)" },
            { "/fk rezepte", "Fieldkit-Rezeptliste im Berufefenster aus und wieder ein" },
            { "/fk kraut, /fk erz", "Kräuter- oder Erz-Richtungspfeil ein oder aus (braucht GatherMate2)" },
            { "/fk ley reset", "Alle als \"nicht vorhanden\" markierten Leylinien und Konvergenzen zurückholen" },
            { "/fk auto", "Mit dem Berufefenster öffnen ein oder aus" },
            { "/fk reset", "Fensterposition zurücksetzen" },
            { "/fk alt", "Das alte Fieldkit-Fenster (vorerst)" },
            { "/fk x 10", "Angedocktes Fenster 10 Pixel nach rechts (negativ = links)" },
            { "Fehlersuche", "/fk food, /fk foodraw, /fk api, /fk name" },
        },
        labelW = 140,
    },
    {
        order = 170,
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
    f:SetFrameStrata("HIGH") -- like the other windows, so the one opened last is on top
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
    f:SetScript("OnShow", function(self)
        -- opened from the setup: above it, else in line with the other windows
        self:SetFrameStrata(ns.SetupOpen() and "DIALOG" or "HIGH")
        self:Raise()
        ns.Cascade(self)
    end)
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
    -- "?" in the setup while the info window lies dimmed under it: bring it up over the setup
    if win:IsShown() and ns.SetupOpen() and win:GetFrameStrata() ~= "DIALOG" then win:Hide() end
    if win:IsShown() and win.key == key then win:Hide(); return end
    win.key = key
    win:Show()
    win:Raise()
    local y = (key and sectionY[key]) or 0
    local max = math.max(0, content:GetHeight() - sf:GetHeight())
    sf:SetVerticalScroll(math.min(max, y))
end

------------------------------------------------------------
-- 15 Dec 2026 (Andreas): every Fieldkit window that opens while another one is open lies right
-- below the title bar of the window under it and is moved to the right by the same number of
-- pixels. The number is the height of that window's title bar. The first window keeps its own
-- place (beside the profession window or where you left it). If the screen ends, the whole stack
-- moves a little; with only its first window left, that one goes back to its place.
------------------------------------------------------------
local BAR = { FieldkitOverview = 40, FieldkitWorkbench = 40, FieldkitBook = 40, FieldkitChars = 40,
    FieldkitVendors = 40, FieldkitTeachers = 40, FieldkitFrame = 40, FieldkitSourceWindow = 24,
    FieldkitSettings = 27, FieldkitInfo = 27, FieldkitHelp = 27 }
local openCount = 0
function ns.SetupOpen()
    local w = _G.FieldkitSettings
    return w and w:IsShown() and w or nil
end
local function Above(a, b) -- does window a lie on top of window b?
    local function Lv(w) return (w.GetRaisedFrameLevel and w:GetRaisedFrameLevel()) or w:GetFrameLevel() or 0 end
    local la, lb = Lv(a), Lv(b)
    if la ~= lb then return la > lb end
    return (a.fkOrder or 0) > (b.fkOrder or 0)
end
local function OpenWindows(except)
    local out = {}
    for n in pairs(BAR) do
        local w = _G[n]
        if w and w ~= except and n ~= "FieldkitSettings" and w:IsShown() and w:GetLeft() and w:GetTop() then out[#out + 1] = w end
    end
    return out
end
local function PutAt(w, x, y)
    if InCombatLockdown() and w:IsProtected() then return end
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    w.fkX, w.fkY = x, y
end
local function Moved(w) -- dragged since it was placed here?
    return not w.fkX or math.abs(w:GetLeft() - w.fkX) > 3 or math.abs(w:GetTop() - w.fkY) > 3
end
local function Closed()
    local open = OpenWindows()
    local w = open[1]
    if #open == 1 and w.fkUndo then
        local u = w.fkUndo
        w.fkUndo = nil
        if not Moved(w) and not (InCombatLockdown() and w:IsProtected()) then
            w:ClearAllPoints()
            w:SetPoint(u[1], u[2], u[3], u[4], u[5])
        end
    end
end
-- call in OnShow. true: placed in the stack; false: no other window is open, use your own place
function ns.Cascade(f)
    if not f.fkHooked then
        f.fkHooked = true
        f:HookScript("OnHide", Closed)
    end
    openCount = openCount + 1
    f.fkOrder = openCount
    f.fkUndo, f.fkBase = nil, nil
    local open = OpenWindows(f)
    local base
    for _, w in ipairs(open) do
        if not base or Above(w, base) then base = w end
    end
    -- the setup is modal and lies above all; only the info window opens over it
    if f:GetName() == "FieldkitHelp" and ns.SetupOpen() then base = ns.SetupOpen() end
    if not base then
        if f.fkCascaded then
            f.fkCascaded = nil
            f:ClearAllPoints()
            f:SetPoint("CENTER")
        end
        return false
    end
    local x, y = base:GetLeft(), base:GetTop()
    -- one step; further while another window already has exactly that place
    local again, guard = base, 0
    while again and guard < 12 do
        guard = guard + 1
        local step = BAR[again:GetName()] or 40
        x, y = x + step, y - step
        base, again = again, nil
        for _, w in ipairs(open) do
            if math.abs(w:GetLeft() - x) < 4 and math.abs(w:GetTop() - y) < 4 then again = w; break end
        end
    end
    -- the windows this one stands on, down to the first (or to one you dragged away)
    local chain, w = {}, base
    if base == ns.SetupOpen() then w = nil end -- the setup never leaves the center
    while w and #chain < 12 do
        chain[#chain + 1] = w
        w = (w.fkBase and w.fkBase:IsShown() and not Moved(w)) and w.fkBase or nil
    end
    local dx = math.max(0, x + f:GetWidth() - UIParent:GetWidth())
    local dy = math.max(0, f:GetHeight() - y)
    for _, c in ipairs(chain) do
        dx = math.min(dx, math.max(0, c:GetLeft()))
        dy = math.min(dy, math.max(0, UIParent:GetHeight() - c:GetTop()))
    end
    if dx > 0.5 or dy > 0.5 then
        local pos = {}
        for i, c in ipairs(chain) do pos[i] = { c:GetLeft(), c:GetTop() } end
        for i, c in ipairs(chain) do
            if i == #chain and not c.fkUndo then c.fkUndo = { c:GetPoint(1) } end
            PutAt(c, pos[i][1] - dx, pos[i][2] + dy)
        end
        x, y = x - dx, y + dy
    end
    PutAt(f, x, y)
    f.fkBase, f.fkCascaded = base, true
    return true
end
-- 15 Dec 2026 (Andreas): while the setup is open, the other Fieldkit windows are dimmed and take
-- no clicks. The Arrow and the loot text stay free, they can be moved while the setup is open.
local shields = {}
local function Shield(w)
    local s = shields[w]
    if not s then
        s = CreateFrame("Frame", nil, w)
        s:SetPoint("TOPLEFT", 4, -4)
        s:SetPoint("BOTTOMRIGHT", -4, 4)
        s:EnableMouse(true)
        s:EnableMouseWheel(true)
        s:SetScript("OnMouseWheel", function() end)
        local t = s:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints()
        t:SetColorTexture(0, 0, 0, 0.5)
        shields[w] = s
    end
    s:SetFrameStrata(w:GetFrameStrata())
    s:SetFrameLevel(math.min(9000, w:GetFrameLevel() + 500))
    s:Show()
end
local watch
function ns.Modal(on)
    if not watch then
        watch = CreateFrame("Frame")
        -- a window may also open while the setup is open (icons in Blizzard's window)
        watch:SetScript("OnUpdate", function(self, e)
            self.t = (self.t or 0) + e
            if self.t < 0.1 then return end
            self.t = 0
            for _, w in ipairs(OpenWindows()) do
                local s = shields[w]
                if w:GetFrameStrata() == "DIALOG" then
                    if s then s:Hide() end
                elseif not (s and s:IsShown()) then
                    Shield(w)
                end
            end
        end)
    end
    watch.t = 1
    watch:SetShown(on)
    if not on then
        for _, s in pairs(shields) do s:Hide() end
        local h = _G.FieldkitHelp
        if h then h:SetFrameStrata("HIGH") end
    end
end
function ns.OtherWindowOpen(f) return #OpenWindows(f) > 0 end
-- does another Fieldkit window lie over this button of window f? (for the secure buttons)
function ns.Covered(f, b)
    local l, r, t, bo = b:GetLeft(), b:GetRight(), b:GetTop(), b:GetBottom()
    if not l then return false end
    if ns.SetupOpen() then return true end
    for _, w in ipairs(OpenWindows(f)) do
        if Above(w, f) and w:GetLeft() < r and w:GetRight() > l and w:GetBottom() < t and w:GetTop() > bo then return true end
    end
    return false
end

-- 15 Dec 2026 (Andreas): from every window back to the overview: closes every Fieldkit window,
-- the gathering list too, and opens the overview on its first page. Only the overview and
-- Blizzard's profession window stay.
local CLOSE = { "FieldkitBook", "FieldkitWorkbench", "FieldkitChars", "FieldkitCharsMenu", "FieldkitVendors",
    "FieldkitTeachers", "FieldkitSourceWindow", "FieldkitSettings", "FieldkitInfo", "FieldkitHelp", "FieldkitArrowMenu", "FieldkitGatherMenu",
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

-- the small "?" in the title bar of a Fieldkit window: opens the help at that window's Abschnitt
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
