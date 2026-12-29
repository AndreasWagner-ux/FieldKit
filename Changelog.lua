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
    {
        version = "0.6.17",
        de = {
            date = "26. Dezember 2026",
            points = {
                { "Neu", "In Upgrades lassen sich Rezepte für Händlergunst ausschalten, dann rückt das nächstbeste Rezept nach" },
            },
        },
        en = {
            date = "26 December 2026",
            points = {
                { "New", "in Upgrades, recipes for Merchant's Favor can be switched off, then the next best recipe takes their place" },
            },
        },
    },
    {
        version = "0.6.16",
        de = {
            date = "25. Dezember 2026",
            points = {
                { "Neu", "\"Wo finde ich was?\" in der Übersicht: Tiere, Kräuter, Erz, Fische und Stoffe mit den fünf besten Orten für deinen Skill" },
                { "Neu", "die Jagdkarte mit den besten Stellen als Runde, auch mit /fk jagd" },
                { "Neu", "der Begleiter führt dich von Stelle zu Stelle und zählt mit, was du pro Stunde schaffst" },
                { "Neu", "Die Ausbildung gibt es jetzt für alle Herstellungsberufe, Kochkunst und Erste Hilfe" },
                { "Neu", "Ein Icon an jedem Material zeigt, wohin ein Klick führt: Jagdkarte, Händler, Rezept oder Auktionshaus" },
                { "Geändert", "Der Kräuter- und Erz-Richtungspfeil braucht GatherMate2 nicht mehr" },
                { "Behoben", "Der Richtungspfeil führte manchmal zu einem Händler auf einem anderen Kontinent" },
            },
        },
        en = {
            date = "25 December 2026",
            points = {
                { "New", "\"Where do I find it?\" in the overview: animals, herbs, ore, fish and cloth with the five best places for your skill" },
                { "New", "the hunting map with the best spots as a round, also with /fk hunt" },
                { "New", "a small window leads you from spot to spot and counts how much you get per hour" },
                { "New", "the training is now there for every crafting profession, Cooking and First Aid" },
                { "New", "an icon at every material shows where a click leads: hunting map, vendor, recipe or auction house" },
                { "Changed", "the herb and ore arrow no longer needs GatherMate2" },
                { "Fixed", "the arrow sometimes led to a vendor on another continent" },
            },
        },
    },
}
