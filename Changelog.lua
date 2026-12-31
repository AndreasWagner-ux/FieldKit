-- Fieldkit [Forever] - changelog: only texts, shown by Info.lua (29 Dec 2026, Andreas)
-- An addon cannot read text files in the game, so this is a Lua file.
-- For every release: add a new block at the top (version as in Fieldkit.toc, date, points in both
-- languages and in the same order) and delete the oldest one, so that five stay. The full history
-- is in the README. A new version at the top opens the changelog once by itself after login.
-- One point: { "word in gold", "text" },    A " inside a text is written \".
-- License: GPL-3.0-or-later

local ADDON, ns = ...

ns.Changelog = {
    {
        version = "0.6.22",
        de = {
            date = "31. Dezember 2026",
            points = {
                { "Geändert", "Besseres in der Tasche: \"Alle anziehen\" lässt aus, was beim Anziehen seelengebunden wird. Werden alle Teile seelengebunden, ist der Button grau" },
            },
        },
        en = {
            date = "31 December 2026",
            points = {
                { "Changed", "better in your bags: \"Equip all\" leaves out what becomes soulbound when you equip it. If all items become soulbound, the button is grey" },
            },
        },
    },
    {
        version = "0.6.21",
        de = {
            date = "30. Dezember 2026",
            points = {
                { "Neu", "Der Beute-Text zeigt auch das Geld, das du lootest, und die Jagdkarte zählt es mit" },
                { "Neu", "Auf der Weltkarte steht am Ziel des Richtungspfeils ein rundes Icon mit Goldrand" },
                { "Neu", "Ein Rechtsklick auf ein goldenes Teil in Upgrades setzt es auf die Sammelliste, bis der Charakter es besitzt" },
                { "Neu", "Hatte ein Händler begrenzte Ware bei deinem Besuch nicht, schickt dich Fieldkit dafür einen Tag lang nicht mehr hin" },
                { "Geändert", "Besseres in der Tasche: Für einen leeren Platz zählt jetzt jedes Rüstungsteil, auch graue" },
                { "Geändert", "Der Beute-Text ist schwarz umrandet und bleibt etwas länger stehen" },
                { "Geändert", "Der ganze Code ist aufgeräumt und braucht weniger Rechenarbeit" },
                { "Behoben", "Die Sammelliste zeigt wieder, was du an Kräutern, Erz, Leder und Fisch schon hast" },
                { "Behoben", "Der Tooltip am Beute-Text kam auch außerhalb des Setups" },
            },
        },
        en = {
            date = "30 December 2026",
            points = {
                { "New", "the loot text also shows the money you loot, and the hunting map counts it" },
                { "New", "a round icon with a gold rim stands on the world map where the arrow leads" },
                { "New", "a right-click on a golden item in Upgrades puts it on the gathering list until the character owns it" },
                { "New", "if a vendor did not have limited goods on your visit, Fieldkit does not send you there for them for one day" },
                { "Changed", "better in your bags: for an empty slot every piece of armor now counts, also grey ones" },
                { "Changed", "the loot text has a black outline and stays a little longer" },
                { "Changed", "the whole code is tidied up and needs less computing" },
                { "Fixed", "the gathering list shows again what you already have from herbs, ore, leather and fish" },
                { "Fixed", "the tooltip of the loot text also appeared outside the setup" },
            },
        },
    },
    {
        version = "0.6.20",
        de = {
            date = "29. Dezember 2026",
            points = {
                { "Neu", "Upgrades zeigt jetzt auch, was es beim Händler fertig zu kaufen gibt, für dich und alle deine Twinks, mit Preis und Richtungspfeil" },
                { "Neu", "Besseres in der Tasche: Nach dem Looten zeigt ein kleines Fenster, was du anziehen solltest und was sich ändert, mit \"Anziehen\" oder \"In der Tasche lassen\"" },
                { "Neu", "ein kurzes Info-Fenster. Es öffnet sich einmal nach dem ersten Login, später mit dem \"?\" im Berufefenster oder /fk help" },
                { "Neu", "Deutsch oder Englisch: Die Flaggen oben rechts wechseln die Sprache der Info-Fenster" },
                { "Neu", "Nach jedem Update zeigt sich einmal der Changelog, später mit dem Button \"Changelog\" im Info-Fenster" },
                { "Neu", "unten steht, mit welcher Version von NexusDB Fieldkit verbunden ist" },
                { "Geändert", "Wurfwaffen sind für Jäger kein Upgrade mehr" },
                { "Geändert", "Die ausführliche Hilfe steht jetzt hinter dem Button \"Details\", ihre Texte sind auf dem neuesten Stand" },
                { "Geändert", "Das Fieldkit-Icon in der Titelleiste jedes Fensters öffnet neben der Übersicht auch das Berufefenster (nicht im Kampf)" },
                { "Geändert", "Das Setup liegt jetzt immer ganz oben. Solange es offen ist, nimmt der Rest des Bildschirms keine Klicks an (im Kampf schon)" },
                { "Behoben", "Leylinien-Pfeil: Der Klick wirkt deine Volksfähigkeit jetzt wie die Aktionsleiste, also auch, solange der Buff noch läuft" },
            },
        },
        en = {
            date = "29 December 2026",
            points = {
                { "New", "Upgrades now also shows what you can buy ready-made from vendors, for you and all your alts, with price and arrow" },
                { "New", "better in your bags: after looting a small window shows what to equip and what changes, with \"Equip\" or \"Leave in the bag\"" },
                { "New", "a short info window. It opens once after the first login, later with the \"?\" in the profession window or /fk help" },
                { "New", "German or English: the flags at the top right switch the language of the info windows" },
                { "New", "after every update the changelog shows up once, later with the button \"Changelog\" in the info window" },
                { "New", "at the bottom you see which version of NexusDB Fieldkit is connected to" },
                { "Changed", "thrown weapons are no upgrade for hunters any more" },
                { "Changed", "the long help is now behind the button \"Details\", and its texts are up to date" },
                { "Changed", "the Fieldkit icon in the title bar of every window opens the profession window along with the overview (not in combat)" },
                { "Changed", "the setup now always lies on top. While it is open, the rest of the screen takes no clicks (in combat it does)" },
                { "Fixed", "leyline arrow: a click casts your racial like the action bar does, so also while the buff is still running" },
            },
        },
    },
    {
        version = "0.6.19",
        de = {
            date = "28. Dezember 2026",
            points = {
                { "Neu", "\"Am meisten Gewinn\" in der Werkbank: je ein Produkt aus allen deinen Berufen, das beim Händler und im Auktionshaus gerade am meisten bringt" },
                { "Geändert", "Der Button für die Sammelliste heißt jetzt \"Auf Sammelliste\". Umschalt + Klick auf ein Material sucht es im Auktionshaus" },
                { "Behoben", "Der Beute-Text zählte manchmal eins zu wenig" },
                { "Behoben", "Der Richtungspfeil führt jetzt zu einem Lehrer, der dir das Rezept auch beibringt" },
            },
        },
        en = {
            date = "28 December 2026",
            points = {
                { "New", "\"Most profit\" in the workbench: one product each from all your professions that brings the most at a vendor and at the auction house right now" },
                { "Changed", "the button for the gathering list is now called \"To gathering list\". Shift + click on a material searches for it at the auction house" },
                { "Fixed", "the loot text sometimes counted one too few" },
                { "Fixed", "the arrow now leads to a trainer who really teaches you the recipe" },
            },
        },
    },
    {
        version = "0.6.18",
        de = {
            date = "27. Dezember 2026",
            points = {
                { "Neu", "eine Icon-Leiste für deine Standardrezepte über der Rezeptliste. Ein Klick stellt alle her, Umschalt + Klick eins, Rechtsklick auf ein Rezept heftet es an" },
                { "Neu", "der Weg zum nächsten Briefkasten und Auktionshaus, im Menü am Richtungspfeil oder mit /fk post und /fk ah" },
                { "Neu", "Ein Doppelklick auf ein Rezept in der Werkbank öffnet es im Berufefenster" },
                { "Geändert", "Upgrades zeigt am Charakter jetzt den Gegenstand, den du herstellen könntest" },
            },
        },
        en = {
            date = "27 December 2026",
            points = {
                { "New", "an icon bar for your standard recipes above the recipe list. A click makes all, Shift + click makes one, a right-click on a recipe pins it" },
                { "New", "the way to the nearest mailbox and auction house, in the menu of the arrow or with /fk mail and /fk ah" },
                { "New", "a double-click on a recipe in the workbench opens it in the profession window" },
                { "Changed", "Upgrades now shows the item you could make on the character's slots" },
            },
        },
    },
}
