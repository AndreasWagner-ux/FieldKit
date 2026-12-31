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
-- Two lists: HELP_DE and HELP_EN. Change both (23 Dec 2026), same Abschnitte in the same order.
-- 29 Dec 2026 (Andreas): this is the long window ("Details"). The short one is in Info.lua. The two
-- flags choose the language of both windows, whatever language the game has.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local IMG = "Interface\\AddOns\\Fieldkit\\"

local HELP_DE = {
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
            { "Fieldkit-Icon", "In der Titelleiste jedes Fieldkit-Fensters: schließt alle Fieldkit-Fenster, auch die Sammelliste, und bringt dich zurück zur Übersicht. Das Berufefenster geht mit auf und zeigt den Tab \"Berufe\" (im Kampf nicht)." },
            { "Minimap-Button", "Linksklick: Übersicht. Rechtsklick: Sammelliste. Umschalt + Klick: Setup. Strg + Klick: Berufe aller Charaktere. Ziehen: am Rand verschieben." },
            { "Fenster", "Jedes weitere Fieldkit-Fenster öffnet sich unter der Titelleiste des vorherigen und ein Stück nach rechts. So bleiben alle Titelleisten sichtbar, ein Klick holt ein Fenster nach vorn." },
            { "Titelleiste", "Im Berufefenster, von links: FieldKit (Übersicht), Werkbank, Upgrades, Ausbildung, Sammelliste an/aus, Berufe aller Charaktere, Lehrer, Händler, Rezeptbuch, Info (?) und Setup." },
            { "Info", "Das \"?\" in der Titelleiste des Berufefensters oder /fk help öffnet das kurze Info-Fenster, der Button \"Details\" darin diese Hilfe, \"Changelog\" zeigt, was in den letzten fünf Versionen neu ist. Das \"?\" in den anderen Fenstern und der Info-Button im Setup springen gleich zum passenden Abschnitt. Die Flaggen oben rechts wechseln die Sprache dieser beiden Fenster." },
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
            "• Das Icon am Ende sagt, wohin ein Klick auf das Material führt: Nadel = Jagdkarte mit den besten Stellen, Münze = Richtungspfeil zum Händler, Hammer = Rezept in der Werkbank, Waage = keine gute Stelle bekannt, besser im AH kaufen. Dieselben Icons stehen in der Werkbank und in der Ausbildung.",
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
            "• Icon-Leiste über der Liste: was du ständig brauchst (Stoffballen, Barren, Leder, Schleifsteine, Bauteile). Die Zahl zeigt, wie viele du aus deinen Taschen herstellen kannst. Ein Klick stellt alle her, Umschalt + Klick nur eins.",
            "• Rechtsklick auf ein gelerntes Rezept heftet es an die Icon-Leiste. Von einem angehefteten Rezept stellt ein Klick eins her, Umschalt + Klick alle. Rechtsklick auf ein Icon nimmt es weg.",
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
            "• Kürschnerei, Kräuterkunde, Bergbau und Angeln zeigen dort zuerst \"Wo finde ich was?\": links alles, was der Beruf sammelt, in der Mitte das Tier in 3D oder die Karte des Gebiets mit leuchtenden Fundstellen (Klick aufs Bild wechselt), rechts was es lässt und wer von deinen Charakteren es braucht, unten die fünf besten Orte für deinen Skill und deine Stufe. Rezepte stehen unter \"Lernen\".",
            "• \"Große Karte\" öffnet die Jagdkarte (auch /fk jagd): die besten Stellen als nummerierte Runde. Klick auf eine Zahl setzt den Richtungspfeil.",
            "• Kochkunst, Schneiderei und Erste Hilfe haben dieselbe Seite für Zutaten und Stoffe, die Gegner fallen lassen. Links steht, was du jetzt brauchst: von den Sammellisten, für deine Ausbildung und für Rezepte, die noch Skillpunkte bringen. \"Alle zeigen\" zeigt auch den Rest.",
            "• \"Führ mich hin\" und \"Runde starten\" öffnen den Begleiter: Der Richtungspfeil führt dich von Stelle zu Stelle, das kleine Fenster zählt mit, wie viel du pro Stunde schaffst und wie lange es noch dauert, und meldet sich, wenn etwas komplett ist. Setzt du den Richtungspfeil woanders hin, macht \"Weiter führen\" dort weiter. Das x beendet die Runde.",
            "• Die Orte sind Classic-Daten von CMaNGOS, bei Kräutern und Erz auch GatherMate2_Data, wenn du es hast. Fieldkit merkt sich dazu alles, was du selbst findest, und ab 10 selbst gekürschnerten Tieren gelten deine eigenen Zahlen.",
            "• Unten: Werkbank mit diesem Beruf, bei Bergbau und Kräuterkunde der Erz- bzw. Kräuter-Richtungspfeil.",
        },
    },
    {
        order = 40,
        key = "workbench",
        title = "|TInterface\\Icons\\Trade_BlackSmithing:18|t  Werkbank",
        text = {
            "Was du jetzt herstellen solltest. Öffnen mit dem Amboss-Icon in der Titelleiste (gleich nach FieldKit) oder /fk werkbank.",
            "• |cffffd100Am meisten Gewinn|r, einmal beim Händler und einmal im Auktionshaus: je ein Produkt aus allen deinen Berufen, das pro Herstellung den meisten Gewinn bringt. Bringt gerade nichts Gewinn, steht dort in Orange, was am nächsten herankommt. Gerechnet wird mit dem billigsten Weg zum Material (Händler, AH oder selbst hergestellt); eigenes Material zählt mit dem, was es beim Verkauf bringen würde. Beim Auktionshaus sind 5 % Gebühr abgezogen, und Rüstung, Waffen und Taschen, die mehr als das Zehnfache des Händlerpreises kosten sollen, zählen nicht. Die Maus auf dem Feld zeigt die Rechnung.",
            "• Darunter |cffffd100Billigster Skillpunkt|r und |cffffd100Am einfachsten|r. Alle vier rechnen sich laufend neu. Ein Klick zeigt das Rezept rechts, ein Doppelklick öffnet es gleich im Berufefenster. Das geht auch in der Liste darunter.",
            "• Oben wählst du den Beruf, das Berufefenster des Spiels schaltet dabei mit um (nicht im Kampf). Wechselst du den Beruf im Berufefenster, folgt die Werkbank, außer bei \"Alle\". Ist von Fieldkit nur die Übersicht offen, geht die Werkbank dabei mit diesem Beruf auf. Der Tab \"Berufe\" im Berufefenster bringt dich zurück zur Übersicht. In der Reihe darunter wählst du die Ansicht. |cffffd100Empfohlen|r: zuerst Skillpunkte, zum Nettopreis (Einkauf minus Gewinn beim Verkauf), danach was Gold bringt. |cffffd100Skillen|r: billigster Punkt zuerst. |cffffd100Gold|r: Gewinn nach 5 % AH-Gebühr. |cffffd100Einfach|r: am wenigsten fehlende Materialien, alles in den Taschen zuerst.",
            "• Rechts die Materialien als Icons mit \"hast/brauchst\" und woher sie kommen: Taschen, selbst sammeln (kostenlos, AH-Preis grau daneben), Händler oder AH. Klick auf ein Händler-Material setzt den Richtungspfeil zum nächsten Händler, Umschalt + Klick sucht es im Auktionshaus.",
            "• Am Auktionshaus prüft Fieldkit die Materialien, die du kaufen musst, live: wie viele angeboten werden und was die Menge, die du brauchst, wirklich kostet. \"nicht im AH\" ist rot, Rezepte mit fehlender Ware rutschen nach unten.",
            "• Rechtsklick auf ein Rezept oder \"Auf Sammelliste\" setzt es auf die Sammelliste.",
            "• |cffffd100Alle|r (vor deinen Berufen): alle Berufe in einer Liste, das Berufs-Icon steht in jeder Zeile.",
            "• |cffffd100Materialien|r: Kräuter, Erz, Stein, Leder, Fisch und Stoff in deinen Taschen mit AH-Wert. Rechts steht, was Verarbeiten pro Stück bringt und ob Verkaufen oder Verarbeiten mehr lohnt. Orange Wert = Verarbeiten lohnt mehr.",
        },
    },
    {
        order = 45,
        key = "upgrades",
        title = "|TInterface\\Icons\\INV_Chest_Leather_08:18|t  Upgrades",
        text = {
            "Welche Rüstung und Waffen, die du herstellen oder beim Händler kaufen kannst, machen einen deiner Charaktere stärker? Öffnen mit dem Icon neben der Werkbank, dem Button in der Werkbank oder /fk upgrades.",
            "• Startseite: alle Charaktere, die so etwas tragen können, der eingeloggte zuerst. |cff33ff33Grün|r ist jetzt schon tragbar und besser. Mit \"+1\" bis \"+5\" siehst du in |cffffb84dOrange|r auch, was in so vielen Stufen besser wird.",
            "• Klick auf ein Upgrade öffnet das Rezept im Berufefenster, Rechtsklick setzt es mit seinen Materialien auf die Sammelliste (Stern) oder nimmt es wieder herunter.",
            "• Klick auf einen Charakter: Du siehst jeden Platz, daneben getragen und herstellbar mit den Unterschieden und den Materialien.",
            "• |cffffd100Talente|r: Fieldkit bewertet nach dem Baum mit den meisten Punkten. Ein Klick auf einen anderen Baum bewertet nach diesem.",
            "• Der Balken zeigt, wie weit es bis zur nächsten Stufe ist (blau = ausgeruht). Die Zeit ist geschätzte Spielzeit, gemessen daran, was der Charakter zuletzt an Erfahrung verdient hat.",
            "• Waffen, die ein Charakter erst beim Waffenmeister lernen muss, erscheinen orange mit \"erst lernen\". Der Tooltip nennt den Waffenmeister. Auch orange: eine Zweihandwaffe für jemanden, der etwas in der Schildhand trägt, denn das müsste er ablegen.",
            "• Jeder Charakter merkt sich, was er trägt, seine Waffenfertigkeiten, seine Talente und seine Erfahrung, wenn du mit ihm eingeloggt bist. Mit jedem musst du dich dafür einmal einloggen.",
            "• Schalter |cffffd100Rezepte, die ich lernen könnte|r: zeigt in |cff7cc0ffBlau|r mit Buch-Icon, was Lehrer und Händler dir beibringen könnten, bis zu 10 Skillpunkte voraus und nur, wenn es besser ist als alles, was du schon herstellen kannst. Ein Klick setzt den Richtungspfeil zum nächsten Lehrer oder Händler und öffnet das Lehrer- oder Händlerfenster mit allen, die das Rezept haben. Preis und nötiger Skill stehen im Tooltip.",
            "• Schalter |cffffd100Auch für Händlergunst|r (darunter): aus heißt, Rezepte, die es bei Händlern nur für Händlergunst gibt, bleiben weg. Dafür rückt das nächstbeste Rezept vom Lehrer oder für Gold nach.",
            "• Schalter |cffffd100Beim Händler kaufen|r: zeigt in |cffffd100Gold|r mit Münze, was es bei Händlern fertig für Gold gibt, mit dem Preis darunter. Nur, wenn es deutlich besser ist als das, was getragen wird, und besser als alles, was du herstellen kannst. Ein Klick setzt den Richtungspfeil zum nächsten Händler und öffnet die Liste aller, die es haben. Ein Rechtsklick setzt es für diesen Charakter auf die Sammelliste: Dort steht es bei allen deinen Charakteren, bis er es hat. Manche Händler haben nur ein oder zwei Stück davon: Dann warnt Fieldkit vor dem Weg, und was bei deinem Besuch ausverkauft war, schlägt es einen Tag lang bei diesem Händler nicht mehr vor. Was Ruf oder eine andere Währung braucht, bleibt weg. Beim ersten Öffnen lädt das Spiel die Gegenstände, das dauert ein paar Sekunden.",
            "• Ohne den Schalter |cffffd100Rezepte, die ich lernen könnte|r zählen bei den Rezepten nur gelernte. Was beim Herstellen seelengebunden wird, erscheint nur bei dir selbst. Besondere Effekte (\"Anlegen: ...\", \"Trefferchance: ...\") kann Fieldkit nicht immer bewerten, sieh dafür in den Tooltip.",
            "• Ausgeblendete Charaktere (Berufe aller Charaktere) und die andere Fraktion erscheinen hier nicht.",
            "• |cffffd100Besseres in der Tasche|r: Hast du etwas in der Tasche, das mindestens 5 % besser ist als das, was du trägst, zeigt ein kleines Fenster die Unterschiede, mit \"Anziehen\" und \"In der Tasche lassen\". Nicht im Kampf, jedes Teil nur einmal, ohne Schmuckstücke. Was beim Anziehen seelengebunden wird, bestätigst du einzeln, \"Alle anziehen\" lässt es aus. Alles auf einmal: /fk tasche. Schalter im Setup unter Allgemein.",
        },
    },
    {
        order = 46,
        key = "training",
        title = "|TInterface\\Icons\\INV_Scroll_03:18|t  Ausbildung",
        text = {
            "Der ganze Weg eines Berufs von deinem Skill bis zu einem Ziel (75, 150, 225 oder 300), Schritt für Schritt. Für alle Handwerksberufe, Kochkunst und Erste Hilfe. Öffnen mit dem Button Ausbildung am Beruf in der Übersicht, dem Icon neben Upgrades oder /fk ausbildung. Die Icons oben links wechseln den Beruf, auch zu einem, den du noch nicht gelernt hast.",
            "• |cffffd100Links|r stehen die Schritte: gelb = herstellen, |cff7cc0ffblau|r = beim Lehrer oder Händler lernen, |cffffb84dorange|r = etwas hält dich auf, zum Beispiel eine fehlende Stufe. Grau = zuletzt erledigt. Klick öffnet das Rezept oder setzt den Richtungspfeil.",
            "• |cffffd100Nützlich|r nimmt zuerst, was man brauchen kann, dann was mehr bringt, als es kostet. Schneiderei: Taschen, dann gute Stoffsachen. Alchemie: Manatränke, dann Elixiere und andere Tränke (Heiltränke gehören in Forever zu Erste Hilfe). Schmiedekunst: gute Rüstung und Waffen, dann Steine für Waffen. Lederverarbeitung: gute Rüstung, dann Rüstungssets. Bei jedem Beruf steht die Reihenfolge im Tooltip des Buttons. |cffffd100Billig|r nimmt die billigsten Materialien, egal, was dabei herauskommt.",
            "• Vorgeschlagen werden nur Rezepte vom Lehrer und Rezepte, die es bei Händlern für Geld gibt. Lernst du ein neues, wird der Plan neu gerechnet. Rezepte, für die man sich spezialisieren muss, bleiben weg.",
            "• Stoffballen, Schleifsteine, gegerbte Häute, Öle und Bauteile kommen zuerst: Sie geben Skillpunkte, und spätere Schritte brauchen sie. Werkzeug wie die Ruten der Verzauberer kommt einmal in den Plan, wenn du es noch nicht hast.",
            "• |cffffd100Rechts|r steht die Einkaufsliste für den ganzen Weg. Was in deinen Taschen, auf deiner Bank und bei deinen anderen Charakteren liegt, zählt mit, und es steht dabei, wer was hat. Grün = hast du selbst, |cff7cc0ffblau|r = zusammen mit den anderen genug. Jeder Charakter muss sich dafür einmal einloggen, und seine Bank zählt so, wie er sie zuletzt gesehen hat.",
            "• Beim Händler: Über seinem Fenster erscheint ein Button, der alles kauft, was er für deine Ausbildung hat und was dir noch fehlt, auch mehrere Stapel auf einmal. Preis und Mengen stehen dabei. Dafür musst du das Fenster Ausbildung mit diesem Charakter einmal geöffnet haben.",
            "• Ein * bei den Kosten heißt: Für etwas fehlt der Preis aus dem Auktionshaus, er ist geschätzt.",
            "• Alle Mengen sind Durchschnittswerte. Plane etwa ein Zehntel mehr ein.",
        },
    },
    {
        order = 60,
        key = "chars",
        title = "|TInterface\\Icons\\INV_Misc_GroupNeedMore:18|t  Berufe aller Charaktere",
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
            "• Fieldkit-Richtungspfeil: zeigt den Weg mit Entfernung und Tönen. Höher = rechts drehen, tiefer = links drehen, Klick = auf Kurs, Glocke = angekommen. Rechtsklick entfernt das Ziel. Auf der Weltkarte steht am Ziel ein rundes Icon mit Goldrand. Ohne Ziel bleibt ein blasses rundes Icon stehen, damit du das Menü immer öffnen kannst (nicht im Kampf, in Dungeons, beim Fliegen mit dem Flugmeister oder wenn du tot bist). Als Geist zeigt er den Weg zu deiner Leiche. Alles drei hat einen Schalter im Setup unter Wegweiser. Umschalt + Ziehen verschiebt ihn (bei offenem Setup auch ohne Umschalt). Umschalt + Rechtsklick öffnet ein Menü: Kräuter und Erz sammeln (nur mit dem Beruf), Richtungspfeil zum nächsten Reparierer, zu Briefkasten, Auktionshaus, Schmiede, Amboss, Kochfeuer oder Lehrer, Händlerliste, Lehrerliste, Werkbank, Rezeptbuch, Sammelliste, Übersicht, Berufe aller Charaktere, Setup.",
            "• Beute-Text: Was du bekommst, schwebt über deinem Charakter nach oben, mit der Anzahl in den Taschen. Grün = für die Berufe dieses Charakters, gelb = für einen anderen deiner Charaktere, grau = der Rest. Auch erbeutetes Geld erscheint, mit dem, was du jetzt dabeihast; auf einer Sammelrunde zählt es zum Wert. Bei offenem Setup verschiebbar. Schalter im Setup unter Wegweiser.",
            "• Kräuter- und Erz-Richtungspfeil: zum nächsten Kraut oder Erz für deinen Skill. Rechtsklick überspringt einen Punkt 2 Minuten lang. Solange du tot bist, ist er aus. Die Fundorte kommen aus NexusDB und deinen eigenen Funden, mit GatherMate2_Data von dort.",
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
            "• Briefkasten und Auktionshaus: im Menü am Richtungspfeil (Umschalt + Rechtsklick) oder mit /fk post und /fk ah. Neutrale Auktionshäuser zeigt er nur, wenn du schon in der Stadt bist. Was in den Daten fehlt, merkt sich Fieldkit, sobald du es benutzt.",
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
            { "Allgemein", "Mit dem Berufefenster öffnen, Buttons, Minimap-Button, Plunder verkaufen und reparieren, Taschen am Briefkasten, Besseres in der Tasche" },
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
            "Außer NexusDB braucht Fieldkit kein anderes Addon. Einige Funktionen kommen erst mit einem Zusatzaddon dazu.",
        },
        rows = {
            { "NexusDB", "|cffff6060Nötig.|r Die gemeinsame Datenbank mit Rezepten, Lehrern, Händlern und Fundorten. Welche Version läuft, steht unten im kurzen Info-Fenster." },
            { "GatherMate2", "|cff8fbf5aOptional.|r Der Kräuter- und Erz-Richtungspfeil nutzt dann auch deine Funde aus GatherMate2." },
            { "GatherMate2_Data", "|cff8fbf5aOptional.|r Fundorte aus Forever, auch in den neuen Gebieten. Fieldkit nimmt sie dann statt der Classic-Fundorte aus NexusDB." },
            { "Skyborne Leyline &\nConvergence Marker", "|cffff6060Nötig|r für den Leylinien- und Konvergenz-Richtungspfeil (von tr0tsky)." },
            { "TomTom", "|cff8fbf5aOptional.|r Fieldkit setzt zusätzlich einen TomTom-Wegpunkt auf Weltkarte und Minimap." },
            { "Auctionator", "|cff8fbf5aOptional.|r Zweite Preisquelle; Fieldkit liest bei einem Vollscan mit. Tipp: Auctionator reicht auf dem Charakter, der handelt." },
            { "Squared Away", "|cff8fbf5aOptional.|r Hat Plunder verkaufen, Reparieren und den Leylinien-Richtungspfeil auch. Ist es dort an, wird der Schalter in Fieldkit grau." },
        },
        labelW = 160,
    },
    {
        order = 160,
        key = "commands",
        title = "Chat-Befehle",
        text = {
            "Alle Befehle beginnen mit /fk oder /fieldkit.",
        },
        rows = {
            { "/fk", "Übersicht ein oder aus" },
            { "/fk werkbank", "Werkbank" },
            { "/fk upgrades", "Upgrades" },
            { "/fk tasche", "Alles Bessere in deinen Taschen" },
            { "/fk ausbildung", "Ausbildung: der Weg eines Berufs" },
            { "/fk config", "Setup" },
            { "/fk help", "Das kurze Info-Fenster" },
            { "/fk liste", "Sammelliste ein oder aus" },
            { "/fk buch", "Rezeptbuch mit Einkaufsliste" },
            { "/fk chars", "Berufe aller Charaktere" },
            { "/fk versand", "Versandliste" },
            { "/fk jagd", "Jagdkarte für deinen Sammelberuf" },
            { "/fk haendler", "Händlerfenster" },
            { "/fk haendler faden", "Händlerfenster mit Suche nach einem Händler oder Gegenstand" },
            { "/fk reparatur", "Richtungspfeil zum nächsten Händler, der repariert" },
            { "/fk beute", "Testzeile des Beute-Texts" },
            { "/fk post, /fk ah", "Richtungspfeil zum nächsten Briefkasten oder Auktionshaus" },
            { "/fk schmiede, /fk amboss, /fk feuer", "Richtungspfeil zur nächsten Schmiede, zum nächsten Amboss oder Kochfeuer" },
            { "/fk lehrer", "Lehrerfenster" },
            { "/fk lehrer alchemie", "Richtungspfeil zum nächsten Lehrer eines Berufs (auch ohne den Beruf)" },
            { "/fk rezepte", "Fieldkit-Rezeptliste im Berufefenster aus und wieder ein" },
            { "/fk kraut, /fk erz", "Kräuter- oder Erz-Richtungspfeil ein oder aus" },
            { "/fk ley reset", "Alle als \"nicht vorhanden\" markierten Leylinien und Konvergenzen zurückholen" },
            { "/fk auto", "Mit dem Berufefenster öffnen ein oder aus" },
            { "/fk reset", "Alle Fieldkit-Fenster in die Bildschirmmitte" },
            { "/fk x 10", "Angedocktes Fenster 10 Pixel nach rechts (negativ = links)" },
            { "Fehlersuche", "/fk food, /fk foodraw, /fk api, /fk name" },
        },
        labelW = 140,
    },
    {
        order = 170,
        title = "Woher kommen die Daten?",
        text = {
            "• Rezepte, Lehrer, Händler und Fundorte liegen in NexusDB. Sie stammen von ForeverDB, wo nötig ergänzt durch Classic-Daten von CMaNGOS. Danke an das ForeverDB-Team!",
            "• Was du im Spiel entdeckst, etwa beim Lehrer oder Händler, verbessert die Daten. Das gilt sofort für alle deine Charaktere, auch für neue.",
            "• Fieldkit bekommt keine Daten von anderen Spielern und schickt nichts weg. Alles bleibt auf deinem Computer.",
            "• Preise kommen aus dem Fieldkit-Scan oder aus Auctionator, immer mit Datum.",
        },
    },
}

-- the same Abschnitte in English (23 Dec 2026): keep order and key the same in both lists
local HELP_EN = {
    {
        order = 10,
        title = "What is Fieldkit?",
        image = IMG .. "Fieldkit_logo", size = 72,
        text = {
            "Fieldkit is a tidy profession and gathering helper for WoW Forever. It opens right beside the profession window and stays with you from the first skill point to the highest rank: while crafting, while gathering, at the auction house and on the way to trainers and vendors.",
        },
        rows = {
            { "All recipes", "All 2,494 recipes of every profession with materials, skill colors and where to get them, the ones you have not learned too." },
            { "One gathering list", "The recipes marked by all your characters on one list, sorted into vendor, make, gather and AH." },
            { "Arrow", "Shows the way with distance and sounds: to trainers, vendors, forges, herbs, ore and leylines." },
            { "Prices and gold", "Its own AH scan: costs, profit after the 5 % cut and the cheapest way to the next skill point." },
        },
        labelW = 130,
    },
    {
        order = 20,
        key = "start",
        title = "Quick start and controls",
        image = IMG .. "Fieldkit_minimap", size = 40,
        text = {
            "Fieldkit opens by itself the next time you open a profession window. These are the things you will need most:",
        },
        rows = {
            { "Fieldkit icon", "In the title bar of every Fieldkit window: closes all Fieldkit windows, the gathering list too, and takes you back to the overview. The profession window opens too, on its tab \"Professions\" (not in combat)." },
            { "Minimap button", "Left-click: overview. Right-click: gathering list. Shift + click: setup. Ctrl + click: professions of all characters. Drag: move it around the edge." },
            { "Windows", "Every further Fieldkit window opens below the title bar of the one before it and a little to the right. So all title bars stay visible, and a click brings a window to the front." },
            { "Title bar", "In the profession window, from the left: FieldKit (overview), workbench, upgrades, training, gathering list on/off, professions of all characters, trainers, vendors, recipe book, info (?) and setup." },
            { "Info", "The \"?\" in the title bar of the profession window or /fk help opens the short info window, its button \"Details\" opens this help, \"Changelog\" shows what is new in the last five versions. The \"?\" in the other windows and the Info button in the setup go straight to the right part. The flags at the top right switch the language of these two windows." },
        },
        labelW = 120,
    },
    {
        order = 50,
        key = "gather",
        title = "|TInterface\\Icons\\INV_Misc_Note_02:18|t  Gathering list",
        text = {
            "The gathering list shows which materials you still need for your recipes, for all your characters. It can stay open and counts down from your bags and, if you like, from your bank.",
            "• Adding recipes: the star in the recipe list or \"Track Recipe\". Set the amount with [-] and [+] on the recipe page (mouse wheel, Shift = steps of 5). Armor and weapons start with 1, everything else with 10.",
            "• |cffffd100Vendor|r with the price (a click sets the arrow), |cff66aaffMake|r (its materials indented below with \"or\"), |cff33ff33Gather|r (herbs, ore, leather, fish), |cffff8020AH|r for everything else. A green \"ok\": your skill is high enough.",
            "• Your own block has \"(you)\" at the top. Below it, \"For ...\" blocks show what your other characters need, with the date of their last login. A green \"you have N\": you can send it.",
            "• If you like, separate blocks for Herbalism, Mining, Skinning and Fishing with your stock and what it is worth at the AH.",
            "• The icon at the end says where a click on the material leads: pin = hunting map with the best places, coin = arrow to the vendor, hammer = recipe in the workbench, scales = no good place known, better buy it at the AH. The same icons are in the workbench and in the training window.",
            "• The number on the right is what is still missing. How much you already have, and what it is for, is in the tooltip.",
            "• Shift + click on a material: into the search of the open auction house, otherwise into the chat.",
            "• Deleting: the x at the end of a line takes a material off the list, beside a name everything of that character. The trash can in the title bar clears the whole list. The same is in the right-click menu. Before deleting a character or the whole list, Fieldkit asks you.",
        },
    },
    {
        order = 110,
        key = "recipelist",
        title = "Recipe list and recipe page",
        text = {
            "In the profession window, Fieldkit's recipe list lies exactly over the left half. On the right, the recipe page has its own Fieldkit block.",
            "• Learned recipes have their skill color, the others the quality color of the item. The number on the right is the skill at which you can learn the recipe. A \"~\" in front of a number means: estimated.",
            "• Marks in front of the name: star = on the gathering list, |cff33ff33+|r = makes your character stronger, [n] = how often you can make it from your bags.",
            "• Icon bar over the list: what you need all the time (bolts, bars, leather, grinding stones, parts). The number shows how many you can make from your bags. A click makes all of them, Shift + click only one.",
            "• Right-click on a learned recipe pins it to the icon bar. Of a pinned recipe, a click makes one, Shift + click all. Right-click on an icon takes it off.",
            "• Search for recipes or materials. Filter by source, skill points, \"Can make it now\", \"Makes me stronger\" or \"New in Forever\". Confirm with \"Apply\".",
            "• Recipes you have not learned show chips (trainer, vendor, drop, quest, chest) with the nearest zone. Left-click: list of places. Right-click: arrow.",
            "• The Fieldkit block shows profit, sale price after the 5 % AH cut, cost of materials, skill bar and skill chance, and below them vendor, trainer and the amount for the gathering list.",
            "• \"Known by: Name\" in the tooltip: this character already knows the recipe.",
        },
    },
    {
        order = 90,
        key = "book",
        title = "|TInterface\\Icons\\INV_Misc_Book_09:18|t  Recipe book",
        text = {
            "• All recipes of every profession, also for a bank character without a profession. Open it with the book icon or /fk book.",
            "• Button \"Trainers\": pick a profession at the top, then it shows all trainers of your faction, the nearest first. A click sets the arrow. Ideal for learning a new profession.",
            "• [+] puts a recipe with its amount on the shopping list. It works out what you have, what is missing and what it costs.",
            "• A material with \"recipe >\": a click jumps to the recipe that makes it. \"< Back\" at the top left takes you back.",
            "• Shift + click posts a recipe in the chat. While the auction house is open, it goes into its search.",
        },
    },
    {
        order = 30,
        key = "overview",
        title = "|TInterface\\AddOns\\Fieldkit\\Fieldkit_logo:18|t  Overview",
        text = {
            "Your professions at a glance. Open it with the FieldKit button, a left-click on the minimap button or /fk. It also opens with the profession window.",
            "• Page 1: one badge for each profession, the two main professions at the top, First Aid, Fishing and Cooking below. Every badge shows rank, skill, bar and one line: |cffff8040Cap reached|r, |cffffff00Close to the cap|r, |cff40ff40recipes to learn|r or all fine.",
            "• At the bottom of the badge is the trainer who fits your skill right now, with the distance. Shortly before the cap it is the trainer for the next rank. A click sets the arrow.",
            "• Professions you have not learned are grey badges (for example \"Fishing not learned\"). For secondary professions the button sets the arrow to the nearest trainer.",
            "• Page 2 (click on a badge, the game's profession window switches along, not in combat): the next rank with the way to the trainer, and what you can learn next, sorted into Learn now, Soon learnable and After the next rank. Recipes from vendors, drops and quests unfold with a click. A click on a recipe sets the arrow, a right-click removes it.",
            "• Skinning, Herbalism, Mining and Fishing first show \"Where do I find it?\": on the left everything the profession gathers, in the middle the animal in 3D or the map of the zone with glowing spots (click the picture to switch), on the right what it leaves and which of your characters needs it, below the five best places for your skill and level. The recipes are under \"Learn\".",
            "• \"Big map\" opens the hunting map (also /fk hunt): the best spots as a numbered round. Click a number to set the arrow.",
            "• Cooking, Tailoring and First Aid have the same page for ingredients and cloth that enemies drop. On the left is what you need now: from the gathering lists, for your training and for recipes that still give skill points. \"Show all\" adds the rest.",
            "• \"Take me there\" and \"Start the round\" open the small window for the way: the arrow leads you from spot to spot, the window counts how much you get per hour and how long it still takes, and tells you when something is complete. If you set the arrow to something else, \"Lead me\" goes on with the round. The x ends it.",
            "• The places are Classic data from CMaNGOS, for herbs and ore also GatherMate2_Data if you have it. Fieldkit adds everything you find yourself, and from 10 animals you skinned on, your own numbers count.",
            "• At the bottom: the workbench with this profession, for Mining and Herbalism the ore or herb arrow.",
        },
    },
    {
        order = 40,
        key = "workbench",
        title = "|TInterface\\Icons\\Trade_BlackSmithing:18|t  Workbench",
        text = {
            "What you should make right now. Open it with the anvil icon in the title bar (right after FieldKit) or /fk workbench.",
            "• |cffffd100Most profit|r, once at a vendor and once at the auction house: one product each from all your professions that brings the most profit per craft. If nothing brings a profit right now, the one that comes closest is shown in orange. Materials count at the cheapest way to get them (vendor, AH or made yourself); what you own counts at what selling it would bring. For the auction house the 5 % cut is taken off, and armor, weapons and bags offered at more than ten times the vendor's price do not count. The mouse on the field shows the calculation.",
            "• Below them |cffffd100Cheapest skill point|r and |cffffd100Easiest|r. All four are worked out again all the time. A click shows the recipe on the right, a double-click opens it in the profession window. That works in the list below too.",
            "• Choose the profession at the top, the game's profession window switches along (not in combat). If you change the profession in the profession window, the workbench follows, except with \"All\". If only the overview is open, the workbench opens with that profession. The tab \"Professions\" in the profession window takes you back to the overview. The row below chooses the view. |cffffd100Recommended|r: skill points first, at the net price (materials to buy minus profit from selling), then what makes gold. |cffffd100Skill up|r: cheapest point first. |cffffd100Gold|r: profit after the 5 % AH cut. |cffffd100Easy|r: fewest missing materials, everything in your bags first.",
            "• On the right are the materials as icons with \"have/need\" and where they come from: bags, gather yourself (free, the AH price in grey beside it), vendor or AH. A click on a vendor material sets the arrow to the nearest vendor, Shift + click searches for it at the auction house.",
            "• At the auction house Fieldkit checks the materials you have to buy live: how many are on offer and what the amount you need really costs. \"not in the AH\" is red, recipes with missing goods move down.",
            "• A right-click on a recipe or \"To gathering list\" puts it on the gathering list.",
            "• |cffffd100All|r (before your professions): all professions in one list, every line has the profession's icon.",
            "• |cffffd100Materials|r: herbs, ore, stone, leather, fish and cloth in your bags with their AH value. On the right is what processing brings for each piece and whether selling or processing pays more. Orange value = processing pays more.",
        },
    },
    {
        order = 45,
        key = "upgrades",
        title = "|TInterface\\Icons\\INV_Chest_Leather_08:18|t  Upgrades",
        text = {
            "Which armor and weapons you can make or buy from a vendor would make one of your characters stronger? Open it with the icon beside the workbench, the button in the workbench or /fk upgrades.",
            "• Start page: all characters who can wear such gear, the one you are logged in with first. |cff33ff33Green|r is wearable right now and better. With \"+1\" to \"+5\" you also see in |cffffb84dorange|r what gets better within that many levels.",
            "• A click on an upgrade opens the recipe in the profession window, a right-click puts it with its materials on the gathering list (star) or takes it off again.",
            "• Click on a character: you see every slot, and beside it what is worn and what you can make, with the differences and the materials.",
            "• |cffffd100Talents|r: Fieldkit judges by the tree with the most points. A click on another tree judges by that one.",
            "• The bar shows how far it is to the next level (blue = rested). The time is estimated playing time, based on the experience the character earned lately.",
            "• Weapons a character first has to learn from a weapon master are orange with \"learn first\". The tooltip names the weapon master. Also orange: a two-handed weapon for someone with something in the off-hand, because that would have to go.",
            "• Every character remembers what it wears, its weapon skills, talents and experience while you are logged in with it. So log in once with each of them.",
            "• Switch |cffffd100Recipes I could learn|r: shows in |cff7cc0ffblue|r with a book icon what trainers and vendors could teach you, up to 10 skill points ahead and only if it beats everything you can make already. A click sets the arrow to the nearest trainer or vendor and opens the trainer or vendor window with everyone who has the recipe. Price and skill needed are in the tooltip.",
            "• Switch |cffffd100Also for Merchant's Favor|r (below it): off means that recipes which vendors sell only for Merchant's Favor stay out. The next best recipe from a trainer or for gold takes their place.",
            "• Switch |cffffd100Buy from a vendor|r: shows in |cffffd100gold|r with a coin what vendors sell ready-made for gold, with the price below it. Only if it is clearly better than what is worn and beats everything you can make. A click sets the arrow to the nearest vendor and opens the list of everyone who has it. A right-click puts it on the gathering list for that character: it stays there, for all your characters to see, until that character has it. Some vendors have only one or two of a thing: then Fieldkit warns you before you go, and what was sold out when you were there is not suggested at that vendor for a day. What needs reputation or another currency stays out. The first time, the game loads the items, that takes a few seconds.",
            "• Without the switch |cffffd100Recipes I could learn|r only learned recipes count. What becomes soulbound when made only shows up for yourself. Fieldkit cannot always judge special effects (\"Equip: ...\", \"Chance on hit: ...\"), look at the tooltip for those.",
            "• Hidden characters (professions of all characters) and the other faction do not show up here.",
            "• |cffffd100Better in your bags|r: if something in your bags is at least 5 % better than what you wear, a small window shows the differences, with \"Equip\" and \"Leave in the bag\". Not in combat, every item only once, no trinkets. What becomes soulbound when you equip it is confirmed one by one, \"Equip all\" leaves it out. All at once: /fk bags. Switch in the setup under General.",
        },
    },
    {
        order = 46,
        key = "training",
        title = "|TInterface\\Icons\\INV_Scroll_03:18|t  Training",
        text = {
            "The whole way of a profession from your skill to a goal (75, 150, 225 or 300), step by step. For every crafting profession, Cooking and First Aid. Open it with the Training button on the profession in the overview, the icon beside Upgrades or /fk training. The icons at the top left switch the profession, also to one you have not learned yet.",
            "• |cffffd100On the left|r are the steps: yellow = make, |cff7cc0ffblue|r = learn from a trainer or vendor, |cffffb84dorange|r = something stops you, a missing level for example. Grey = done lately. A click opens the recipe or sets the arrow.",
            "• |cffffd100Useful|r takes first what is worth having, then what sells for more than it costs. Tailoring: bags, then good cloth gear. Alchemy: mana potions, then elixirs and other potions (healing potions belong to First Aid in Forever). Blacksmithing: good armor and weapons, then stones for weapons. Leatherworking: good armor, then armor kits. The tooltip of the button tells you the order of every profession. |cffffd100Cheap|r takes the cheapest materials, whatever comes out of it.",
            "• Only recipes from trainers and those vendors sell for money are suggested. When you learn a new one, the plan is made anew. Recipes that need a specialization are left out.",
            "• Bolts of cloth, grinding stones, cured hides, oils and parts come first: they give skill points and later steps need them. Tools like the rods of enchanters are in the plan once, if you do not have them yet.",
            "• |cffffd100On the right|r is the shopping list for the whole way. What is in your bags, your bank and with your other characters counts, and it says who has what. Green = you have it yourself, |cff7cc0ffblue|r = enough together with the others. Every character has to log in once for that, and its bank counts as it was seen last.",
            "• At a vendor a button above the window buys everything this vendor has for your training that you still miss, several stacks at once. Price and amounts are shown. For that, this character must have opened the training window once.",
            "• A * at the costs means that an auction house price is missing and was guessed.",
            "• All amounts are averages. Plan about a tenth more.",
        },
    },
    {
        order = 60,
        key = "chars",
        title = "|TInterface\\Icons\\INV_Misc_GroupNeedMore:18|t  Professions of all characters",
        image = IMG .. "Fieldkit_eye", size = 32,
        text = {
            "Ctrl + click on the minimap button, the title bar or /fk chars. All characters of your account with class, level, professions, skill and recipes. The search answers: who knows this recipe?",
            "• |cffffd100Letter icon|r: chooses who you want to send materials to, for each profession or beside the name for all of them. Bright = on. Only professions that make something have one. What fits from your bags is then in the |cffffd100send list|r at the mailbox and beside your bags, whatever the skill is.",
            "• Send list at the mailbox: \"Into letter\" attaches everything important for a character and fills in the name, a click on an item attaches only that one. Sending is up to you. What is pale under \"[Name] could also use\" is needed for only a few recipes of that profession, or it is a potion, elixir, finished food or drink: that only goes into the letter if you click it. Orange dot = you need this yourself too. The tooltip names the recipes. A click on the title folds the list. Switches are in the setup under General, to have a look anywhere: /fk send.",
            "• Hiding: move the mouse over a character, then click the eye. It disappears from this list and from the gathering list. Tooltips still count it.",
            "• Showing again: click \"+ N hidden\" at the bottom, then the crossed-out eye.",
            "• Right-click on a character: Hide, Show again or |cffff6060Forget character|r.",
            "• Forgetting is for deleted characters: Fieldkit asks first, then deletes all their data. This cannot be undone. If the character logs in again, it is added anew. You can neither hide nor forget the character you are logged in with.",
        },
    },
    {
        order = 140,
        title = "Tooltips",
        text = {
            "Everything Fieldkit adds to a tooltip starts with \"Fieldkit\".",
            "• Items show which of your characters can make or gather them.",
            "• Armor and weapons from recipes: for each character |cff33ff33better (+)|r or |cffff4d4dworse|r than what it wears, and in how many levels it can wear it.",
            "• \"Gathering list needs N (you have M)\" right in the item (can be switched off).",
            "• Auction prices always come with their date, so you know how current they are.",
        },
    },
    {
        order = 120,
        title = "Arrow, loot text and leylines",
        text = {
            "• Fieldkit arrow: shows the way with distance and sounds. Higher = turn right, lower = turn left, click = on course, bell = arrived. A right-click removes the target. On the world map a round icon with a gold rim marks it. Without a target a pale round icon stays, so you can always open its menu (not in combat, in dungeons, on a flight path or while you are dead). As a ghost it shows the way to your corpse. All three have a switch in the setup under Guide. Shift + drag moves it (while the setup is open also without Shift). Shift + right-click opens a menu: gather herbs and ore (only with the profession), arrow to the nearest repair, to a mailbox, an auction house, a forge, an anvil, a cooking fire or a trainer, vendor list, trainer list, workbench, recipe book, gathering list, overview, professions of all characters, setup.",
            "• Loot text: what you get floats up above your character, with the number in your bags. Green = for this character's professions, yellow = for another of your characters, grey = the rest. Looted money shows up too, with what you carry now; on a gathering round it counts towards the worth. You can move it while the setup is open. Switch in the setup under Guide.",
            "• Herb and ore arrow: to the nearest herb or ore for your skill. A right-click skips a spot for 2 minutes. It is off while you are dead. The spots come from NexusDB and your own finds, with GatherMate2_Data from there.",
            "• Leylines and convergences (Skyborne): High Order to the nearest leyline, Windshaper to the nearest convergence. It stays on while your long buff is still running, because you can recharge it at any time. A left-click casts your racial, a right-click skips the place for 10 minutes, Shift + drag moves it. Places you just used are skipped for 30 minutes.",
            "• At login and after death Fieldkit switches on Find Herbs and Find Minerals as well as class and profession trainers in the minimap tracking.",
        },
    },
    {
        order = 80,
        key = "vendors",
        title = "|TInterface\\GossipFrame\\VendorGossipIcon:18|t  Vendors",
        text = {
            "The bag icon in the title bar of the profession window opens the vendor window (also /fk vendors).",
            "• Zone, Around or Continent: which vendors the list shows, the nearest at the top, with the distance.",
            "• Green: the vendor sells something for this character's professions (a material or a recipe it does not know yet). Grey: all others.",
            "• A click on a vendor unfolds what he sells, with prices. The arrow icon on the right or a right-click sets the arrow.",
            "• Search: name of a vendor or an item, for example \"Coarse Thread\". It searches everywhere, the nearest at the top.",
            "• Repair icon: this vendor repairs. Pale = probably (going by the title), full = seen on a visit. \"Arrow to the nearest repair\" (also /fk repair).",
            "• In the recipe list, vendor materials have a small arrow icon: a click sets the arrow to the nearest vendor.",
            "• Mailbox and auction house: in the menu of the arrow (Shift + right-click) or with /fk mail and /fk ah. Neutral auction houses only count when you are already in that town. Fieldkit remembers what the data lacks as soon as you use it.",
            "• Forge, anvil, cooking fire: if a recipe needs one of them and none is near, the recipe page has a button with the distance, a click sets the arrow. Also in the menu of the arrow (Shift + right-click) and with /fk forge, /fk anvil, /fk fire. Places come from Classic data (CMaNGOS), and Fieldkit adds the places where you craft in Forever.",
        },
    },
    {
        order = 70,
        key = "teachers",
        title = "|TInterface\\Spellbook\\Spellbook-Icon:18|t  Trainers",
        text = {
            "The spellbook icon in the title bar of the profession window opens the trainer window (also /fk trainer).",
            "• Zone, Around or Continent: which trainers the list shows, the nearest at the top, with the distance.",
            "• Green: the trainer has something this character can still learn in its professions. \"3 new\" = that many right now.",
            "• The number after \"up to\" is the highest rank the trainer really teaches. The title under the name does not tell you: a Journeyman Alchemist only teaches up to 75.",
            "• A click on a trainer unfolds ranks and recipes with skill and cost. The arrow icon on the right or a right-click sets the arrow.",
            "• The profession icons show only one profession, \"My professions\" only your own. The search finds trainers, professions and recipes, everywhere.",
        },
    },
    {
        order = 130,
        title = "Auction house, mailbox and vendors",
        text = {
            "• At the auction house: \"Fieldkit: scan prices\". One run saves the cheapest price of each item for your realm and faction, for all your characters. The button fills up with the progress. If you like, it runs by itself (auto scan in the setup), at most every 2 hours; the button is locked then, there is nothing to click.",
            "• At the mailbox your bags open too and close again when you leave. Can be switched off.",
            "• At a vendor Fieldkit sells grey items and repairs, if you want it to. A line in the chat says what it brought or cost.",
        },
    },
    {
        order = 100,
        key = "settings",
        title = "|TInterface\\Buttons\\UI-OptionsButton:18|t  Setup",
        text = {
            "Open it with /fk config, the gear in the title bar or Shift + click on the minimap button. Every area has a tab, every switch a tooltip. At the bottom of every tab: gathering list, info and \"Reset windows\" (all Fieldkit windows to the middle of the screen).",
        },
        rows = {
            { "General", "Open with the profession window, buttons, minimap button, sell junk and repair, bags at the mailbox, better gear in the bags" },
            { "Prices", "Price source (automatic, Fieldkit or Auctionator) and automatic scan" },
            { "Learning", "Reminder to visit the trainer and how far \"Soon\" looks ahead" },
            { "Guide", "Size of the arrow, meters or yards, sounds, loot text, minimap tracking" },
            { "Gathering list", "Show it, also in combat, count the bank, intermediate products, amount to make" },
            { "Professions", "For each profession: whether the gathering list shows what is missing and what you already have, herb and ore arrow, minimap tracking" },
            { "Skyborne", "Leyline and convergence arrow (only for Skyborne)" },
        },
        labelW = 120,
    },
    {
        order = 150,
        title = "Optional addons",
        text = {
            "Beyond NexusDB, Fieldkit needs no other addon. A few functions only come with an extra addon.",
        },
        rows = {
            { "NexusDB", "|cffff6060Needed.|r The shared database with recipes, trainers, vendors and places. The short info window shows at the bottom which version is running." },
            { "GatherMate2", "|cff8fbf5aOptional.|r The herb and ore arrow then uses your finds in GatherMate2 as well." },
            { "GatherMate2_Data", "|cff8fbf5aOptional.|r Spots from Forever, also in the new zones. Fieldkit then takes them instead of the Classic ones in NexusDB." },
            { "Skyborne Leyline &\nConvergence Marker", "|cffff6060Needed|r for the leyline and convergence arrow (by tr0tsky)." },
            { "TomTom", "|cff8fbf5aOptional.|r Fieldkit also sets a TomTom waypoint on the world map and minimap." },
            { "Auctionator", "|cff8fbf5aOptional.|r Second price source; Fieldkit reads along during a full scan. Tip: Auctionator is enough on the character who trades." },
            { "Squared Away", "|cff8fbf5aOptional.|r Also sells junk, repairs and has the leyline arrow. If one of these is on there, its switch in Fieldkit is grey." },
        },
        labelW = 160,
    },
    {
        order = 160,
        key = "commands",
        title = "Chat commands",
        text = {
            "All commands start with /fk or /fieldkit.",
        },
        rows = {
            { "/fk", "Overview on or off" },
            { "/fk workbench", "Workbench" },
            { "/fk upgrades", "Upgrades" },
            { "/fk bags", "Everything better in your bags" },
            { "/fk training", "Training: the way of a profession" },
            { "/fk config", "Setup" },
            { "/fk help", "The short info window" },
            { "/fk list", "Gathering list on or off" },
            { "/fk book", "Recipe book with shopping list" },
            { "/fk chars", "Professions of all characters" },
            { "/fk send", "Send list" },
            { "/fk hunt", "Hunting map for your gathering profession" },
            { "/fk vendors", "Vendor window" },
            { "/fk vendors thread", "Vendor window with a search for a vendor or an item" },
            { "/fk repair", "Arrow to the nearest vendor who repairs" },
            { "/fk loot", "Test line of the loot text" },
            { "/fk mail, /fk ah", "Arrow to the nearest mailbox or auction house" },
            { "/fk forge, /fk anvil, /fk fire", "Arrow to the nearest forge, anvil or cooking fire" },
            { "/fk trainer", "Trainer window" },
            { "/fk trainer alchemy", "Arrow to the nearest trainer of a profession (also without the profession)" },
            { "/fk recipes", "Fieldkit's recipe list in the profession window off and on again" },
            { "/fk herbs, /fk ore", "Herb or ore arrow on or off" },
            { "/fk ley reset", "Bring back all leylines and convergences marked as \"not there\"" },
            { "/fk auto", "Open with the profession window on or off" },
            { "/fk reset", "All Fieldkit windows to the middle of the screen" },
            { "/fk x 10", "Docked window 10 pixels to the right (negative = left)" },
            { "Troubleshooting", "/fk food, /fk foodraw, /fk api, /fk name" },
        },
        labelW = 140,
    },
    {
        order = 170,
        title = "Where does the data come from?",
        text = {
            "• Recipes, trainers, vendors and places are in NexusDB. They come from ForeverDB, completed with Classic data from CMaNGOS where needed. Thanks to the ForeverDB team!",
            "• What you discover in the game, for example at a trainer or vendor, improves the data. That counts right away for all your characters, new ones too.",
            "• Fieldkit gets no data from other players and sends nothing away. Everything stays on your computer.",
            "• Prices come from the Fieldkit scan or from Auctionator, always with their date.",
        },
    },
}

local HELP = { de = HELP_DE, en = HELP_EN }

------------------------------------------------------------
-- Window (same flat look as the setup window)
------------------------------------------------------------
local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"
local W, MAX_H = 840, 620       -- window width, highest window height (scrolls beyond)
local CARD_W = W - 28           -- width of an Abschnitt
local PAD, GAP = 12, 10         -- inner margin of an Abschnitt, space between Abschnitte

local win, content, sf, flags
local pages = {} -- language -> its frame, built when first needed
local sectionY = {} -- key -> scroll position of its Abschnitt (13 Dec 2026: help opens at the right place)

-- 29 Dec 2026 (Andreas): the language of the two info windows, "de" or "en". Without a click on a
-- flag it is the game's language.
function ns.InfoLang()
    local s = FieldkitDB and FieldkitDB.settings
    local l = s and s.infoLang
    if l == "de" or l == "en" then return l end
    return GetLocale() == "deDE" and "de" or "en"
end

-- Union Jack and German flag side by side; the chosen one bright with a blue frame
function ns.FlagButtons(parent, w, h)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(2 * w + 12, h)
    local list = {}
    for i, l in ipairs({ "en", "de" }) do
        local b = CreateFrame("Button", nil, box)
        b:SetSize(w, h)
        b:SetPoint("LEFT", (i - 1) * (w + 12), 0)
        b.edge = b:CreateTexture(nil, "BACKGROUND")
        b.edge:SetPoint("TOPLEFT", -2, 2)
        b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
        b.flag = b:CreateTexture(nil, "ARTWORK")
        b.flag:SetAllPoints()
        b.flag:SetTexture(IMG .. "Fieldkit_flag_" .. l)
        b:SetScript("OnEnter", function(self)
            self.flag:SetAlpha(1)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(l == "de" and "Deutsch" or "English", 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            GameTooltip:Hide()
            box.Update()
        end)
        b:SetScript("OnClick", function()
            FieldkitDB.settings.infoLang = l
            ns.RefreshHelp()
            ns.Info.Refresh()
        end)
        list[l] = b
    end
    function box.Update()
        local now = ns.InfoLang()
        for l, b in pairs(list) do
            b.flag:SetAlpha(l == now and 1 or 0.5)
            if l == now then
                b.edge:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
            else
                b.edge:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
            end
        end
    end
    return box
end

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
    title:SetText("Fieldkit [Forever] " .. Version() .. ": Details")
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER")
    x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)
    local home = ns.HomeButton(f)
    home:SetPoint("RIGHT", x, "LEFT", -4, 0)
    flags = ns.FlagButtons(f, 25, 15)
    flags:SetPoint("RIGHT", home, "LEFT", -12, 0)

    -- scroll area (mouse wheel) for when the Abschnitte are taller than the window
    sf = CreateFrame("ScrollFrame", nil, f)
    sf:SetPoint("TOPLEFT", 14, -36)
    sf:SetPoint("BOTTOMRIGHT", -14, 12)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, content:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 60)))
    end)

    f:Hide()
    f:SetScript("OnShow", function(self)
        -- opened from the setup: above it, else in line with the other windows
        self:SetFrameStrata(ns.SetupOpen() and "FULLSCREEN" or "HIGH")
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
            Text(left, top - ty, 10, "|cff8fbf5a•|r")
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

-- the Abschnitte in the chosen language
local function UseLang()
    local lang = ns.InfoLang()
    flags.Update()
    local p = pages[lang]
    if p and content == p.frame then return end
    if content then content:Hide() end
    if not p then
        p = { y = {}, tops = {} }
        p.frame = CreateFrame("Frame", nil, sf)
        p.frame:SetSize(CARD_W, 10)
        pages[lang] = p
        content = p.frame -- MakeSection builds into it
        local list = {}
        for i, s in ipairs(HELP[lang]) do list[#list + 1] = { s = s, i = i } end
        table.sort(list, function(a, b)
            local oa, ob = a.s.order or 0, b.s.order or 0
            if oa ~= ob then return oa < ob end
            return a.i < b.i
        end)
        local y = 0
        for n, e in ipairs(list) do
            if e.s.key then p.y[e.s.key] = -y end
            p.tops[n] = -y
            y = y - MakeSection(e.s, y) - (n < #list and GAP or 0)
        end
        content:SetHeight(-y)
    end
    content, sectionY = p.frame, p.y
    sf:SetScrollChild(content)
    content:Show()
    win:SetHeight(math.min(MAX_H, content:GetHeight() + 36 + 12))
end

local function ScrollTo(y)
    sf:SetVerticalScroll(math.min(math.max(0, content:GetHeight() - (win:GetHeight() - 48)), y))
end

-- a flag was clicked: the same Abschnitt in the other language
function ns.RefreshHelp()
    if not (win and win:IsShown()) then return end
    local old, at = nil, sf:GetVerticalScroll()
    for _, p in pairs(pages) do if p.frame == content then old = p end end
    UseLang()
    local new, n = pages[ns.InfoLang()], 1
    if not old or old == new then return end
    for i, top in ipairs(old.tops) do if top <= at + 1 then n = i end end
    ScrollTo(new.tops[n] or 0)
end

-- key (optional): open at that Abschnitt, e.g. "book" from the recipe book's "?" (13 Dec 2026).
-- Open with the same key again: close. Open with another key: jump there.
-- 23 Dec 2026 (Andreas): a window that was opened from another one closes with it. Not while the
-- game only hides its whole interface (Alt + Z): then the parent is still "shown".
local parentHooked = {}
function ns.ChildOf(child, parent)
    local name = parent and parent.GetName and parent:GetName()
    if not (name and name:find("^Fieldkit")) or parent == child then child.fkFrom = nil return end
    child.fkFrom = parent
    if parentHooked[parent] then return end
    parentHooked[parent] = true
    parent:HookScript("OnHide", function(self)
        if self:IsShown() then return end
        for _, n in ipairs({ "FieldkitHelp", "FieldkitSourceWindow" }) do
            local w = _G[n]
            if w and w.fkFrom == self and w:IsShown() then w:Hide() end
        end
    end)
end

function ns.ToggleHelp(key, parent)
    if not win then win = MakeWindow() end
    ns.ChildOf(win, parent)
    -- "?" in the setup while the info window lies dimmed under it: bring it up over the setup
    if win:IsShown() and ns.SetupOpen() and win:GetFrameStrata() ~= "FULLSCREEN" then win:Hide() end
    if win:IsShown() and win.key == key then win:Hide(); return end
    win.key = key
    UseLang()
    win:Show()
    win:Raise()
    ScrollTo((key and sectionY[key]) or 0)
end

-- the button "Details" of the short window: from the top, never closes
function ns.ShowHelp()
    if win and win:IsShown() then win:Hide() end
    ns.ToggleHelp()
end

------------------------------------------------------------
-- 15 Dec 2026 (Andreas): every Fieldkit window that opens while another one is open lies right
-- below the title bar of the window under it and is moved to the right by the same number of
-- pixels. The number is the height of that window's title bar. The first window keeps its own
-- place (beside the profession window or where you left it). If the screen ends, the whole stack
-- moves a little; with only its first window left, that one goes back to its place.
------------------------------------------------------------
local BAR = { FieldkitOverview = 40, FieldkitWorkbench = 40, FieldkitUpgrades = 40, FieldkitTraining = 40, FieldkitHunt = 40, FieldkitBook = 40, FieldkitChars = 40,
    FieldkitVendors = 40, FieldkitTeachers = 40, FieldkitSourceWindow = 24,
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
-- 29 Dec 2026 (Andreas): the setup always lies on top and is modal: a dark sheet over the whole
-- screen takes every click beside it. In a fight the sheet goes away, so nothing is blocked.
function ns.MakeModal(w)
    local sheet = CreateFrame("Frame", nil, UIParent)
    sheet:SetAllPoints(UIParent)
    sheet:SetFrameStrata("FULLSCREEN")
    sheet:EnableMouse(true)
    sheet:EnableMouseWheel(true)
    sheet:SetScript("OnMouseWheel", function() end)
    local dark = sheet:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints()
    dark:SetColorTexture(0, 0, 0, 0.35)
    sheet:Hide()
    local function Put()
        w:SetFrameStrata("FULLSCREEN")
        w:SetFrameLevel(50)
        w:SetToplevel(true)
        w:Raise()
        sheet:SetFrameLevel(math.max(1, w:GetFrameLevel() - 2))
        sheet:SetShown(not InCombatLockdown())
    end
    w:HookScript("OnShow", Put)
    w:HookScript("OnHide", function() sheet:Hide() end)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, e)
        if e == "PLAYER_REGEN_DISABLED" then sheet:Hide() elseif w:IsShown() then Put() end
    end)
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
local CLOSE = { "FieldkitBook", "FieldkitWorkbench", "FieldkitUpgrades", "FieldkitTraining", "FieldkitHunt", "FieldkitChars", "FieldkitCharsMenu", "FieldkitVendors",
    "FieldkitTeachers", "FieldkitSourceWindow", "FieldkitSettings", "FieldkitInfo", "FieldkitHelp", "FieldkitArrowMenu", "FieldkitGatherMenu" }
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

-- Blizzard's profession window opens if it is closed and goes to its "Berufe" tab (15 and 29 Dec 2026, Andreas).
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
    GameTooltip:AddLine(de and "Schließt alle Fieldkit-Fenster, auch die Sammelliste, und öffnet die Übersicht. Das Berufefenster geht mit auf und zeigt \"Berufe\" (nicht im Kampf)."
        or "Closes every Fieldkit window, the gathering list too, and opens the overview. The profession window opens too, on its first tab (not in combat).", 1, 0.82, 0, true)
    GameTooltip:Show()
end
local function NeedTab()
    if not (_G.ProfessionMicroButton and ProfessionMicroButton:IsEnabled() and HideUIPanel) then return false end
    local PF = _G.ProfessionsFrame
    -- 29 Dec 2026 (Andreas): closed, or not even loaded yet: the icon opens it too
    if not PF then return true end
    if not (PF.BookPage and PF.CraftingPage and PF.SelectBookPage) then return false end
    return not PF:IsShown() or not PF.BookPage:IsShown()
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
            if not PF then return end -- the game loads it and opens it on its first tab
            if PF:IsShown() then HideUIPanel(PF) end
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
    b:SetScript("OnClick", function() ns.ToggleHelp(key, parent) end)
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
