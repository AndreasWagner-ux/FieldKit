# Fieldkit [Forever]

A small profession helper for WoW Forever. It shows your professions and skill, which of your recipes are useful to your character, which recipe to learn next and where, what you still need for the recipes you want to make, where to find it on a hunting map, and it shows you the way: an arrow to trainers, vendors, herbs and ore.

Fieldkit opens next to the profession window automatically.

## Installation

1. Copy the folder `Fieldkit` from the zip into `World of Warcraft\_forever_\Interface\AddOns`.
2. **Fieldkit also needs NexusDB**, the shared database with the game data. It is a separate download and not in this zip: get `NexusDB-x.y.z.zip` from the [NexusDB releases](https://github.com/AndreasWagner-ux/NexusDB/releases) and copy all its folders into the same AddOns folder. Without NexusDB, Fieldkit does not load.
3. Restart the game.

## Optional addons

Beyond NexusDB, Fieldkit needs no other addon. These add to it if you have them:

- **GatherMate2** with its data package **GatherMate2_Data**: herb and ore spots from Forever, also in the new zones, for the arrow and the hunting map. Without it Fieldkit uses the Classic spots of NexusDB and what you find yourself. Fieldkit loads the data package itself.
- **TomTom**: Fieldkit also sets TomTom waypoints, for its pins on the world map and minimap.
- **Auctionator**: optional second price source (settings: automatic, Fieldkit scan or Auctionator).
- **Skyborne Leyline & Convergence Marker** (Skyborne only): needed for the leyline / convergence arrow. Fieldkit uses its locations and adds only the arrow.
- **Squared Away**: also sells junk, repairs and has the leyline arrow. While one of these is on in Squared Away, Fieldkit keeps its own switch off, so nothing runs twice.

## Commands

- `/fk` or `/fieldkit` show or hide the overview
- `/fk werkbank` (or `/fk workbench`, `/fk wb`) show or hide the workbench
- `/fk training` (or `/fk ausbildung`) show or hide the training window, `/fk training <profession>` for that profession
- `/fk hunt` (or `/fk jagd`) hunting map for your gathering profession
- `/fk config` settings window
- `/fk list` show or hide the gathering list
- `/fk book` (or `/fk buch`) show or hide the recipe book
- `/fk chars` show or hide "Professions of all characters"
- `/fk send` (or `/fk versand`) show or hide the send list
- `/fk trainer` (or `/fk lehrer`) show or hide the trainer window
- `/fk trainer <profession>` (or `/fk lehrer`) arrow to the nearest trainer of that profession, also without the profession
- `/fk vendors` (or `/fk haendler`) show or hide the vendor window, `/fk vendors <text>` with a search for a vendor or an item
- `/fk repair` (or `/fk reparatur`) arrow to the nearest vendor who repairs
- `/fk forge`, `/fk anvil`, `/fk fire` (or `/fk schmiede`, `/fk amboss`, `/fk feuer`) arrow to the nearest forge, anvil or cooking fire
- `/fk mail`, `/fk ah` (or `/fk post`, `/fk auktionshaus`) arrow to the nearest mailbox or auction house
- `/fk loot` (or `/fk beute`) test line of the loot text
- `/fk rezepte` switch Fieldkit's recipe list in the profession window off and on again
- `/fk ley reset` bring back all skipped leyline spots
- `/fk kraut` herb arrow on or off
- `/fk erz` ore arrow on or off
- `/fk auto` open together with the profession window on or off
- `/fk reset` all Fieldkit windows back to the middle of the screen
- `/fk bags` (or `/fk tasche`) everything in your bags that is better than what you wear
- `/fk help` (or `/fk hilfe`) info window, with the changelog and all details
- `/fk x 10` move the docked window 10 pixels further right (negative = left)
- `/fk api` show which profession functions this client offers

## Version 0.6.23

1 January 2027 / 1. Januar 2027

**Please restart the game once,** a /reload is not enough: every character now has its own file for the settings. NexusDB 0.1.13 is recommended.

### English

- **Better in your bags is faster:** "Equip" puts the item on right away, and the row disappears at once. Before it took about a second. If equipping fails, the item comes back to the list.
- **New buttons** in this window, with icons: green for equipping, dark for leaving the item in the bag, grey when it is not possible.
- **Every character has its own settings.** Your settings so far are taken over for every character.

### Deutsch

**Bitte das Spiel einmal neu starten,** ein /reload reicht nicht: Jeder Charakter hat jetzt eine eigene Datei für die Einstellungen. NexusDB 0.1.13 wird empfohlen.

- **Besseres in der Tasche ist schneller:** "Anziehen" wirkt sofort, und die Zeile verschwindet gleich. Vorher dauerte es etwa eine Sekunde. Klappt das Anziehen nicht, kommt das Teil in die Liste zurück.
- **Neue Buttons** in diesem Fenster, mit Icons: grün zum Anziehen, dunkel zum Liegenlassen, grau, wenn es nicht geht.
- **Jeder Charakter hat seine eigenen Einstellungen.** Deine bisherigen Einstellungen werden für jeden Charakter übernommen.

## Version 0.6.22

31 December 2026 / 31. Dezember 2026

No new files: a /reload is enough. NexusDB 0.1.12 is recommended.

### English

- **Better in your bags:** what becomes soulbound when you equip it has to be confirmed one by one. "Equip all" now leaves these items out and says so. If all of them become soulbound, the button is grey.

### Deutsch

Keine neuen Dateien: ein /reload reicht. NexusDB 0.1.12 wird empfohlen.

- **Besseres in der Tasche:** Was beim Anziehen seelengebunden wird, musst du einzeln bestätigen. "Alle anziehen" lässt diese Teile jetzt aus und sagt es auch. Werden alle seelengebunden, ist der Button grau.

## Version 0.6.21

30 December 2026 / 30. Dezember 2026

No new files: a /reload is enough. NexusDB 0.1.11 is recommended.

### English

- **New: looted money.** The loot text also shows the money you loot, in golden yellow, with your total. The window "On the way" of the hunting map counts it too.
- **New: the target on the world map.** Where the direction arrow leads, a round icon with a gold rim stands on the world map. Switch in the setup under "Guide".
- **New: put a vendor upgrade on the gathering list.** Right-click a golden item in Upgrades. It stays on the list for that character, with the price, until he owns it, and every character sees it. A click sets the arrow to the vendor.
- **Sold-out goods.** If a vendor did not have an item with limited stock on your visit, Fieldkit does not send you there for it for one day. For limited stock it warns you beforehand.
- **Better in your bags:** for an empty slot every piece of armor now counts, also grey ones. A piece that is at least half as good again as the one you wear counts too, even if it is only a few points.
- **Gathering list:** what you already have from herbs, ore, leather and fish is shown again, in one block for each gathering profession.
- The loot text has a black outline and stays a little longer, so it is easier to read.
- Fixed: the tooltip of the loot text also appeared outside the setup.
- The whole code is tidied up. Bag changes, looting and the open profession window need clearly less computing.
- The recipe suggestions of the gathering list, which had not been visible for a while, are gone, with their switch.

### Deutsch

Keine neuen Dateien: ein /reload reicht. NexusDB 0.1.11 wird empfohlen.

- **Neu: erbeutetes Geld.** Der Beute-Text zeigt auch das Geld, das du lootest, in Goldgelb und mit deinem Gesamtstand. Das Fenster "Unterwegs" der Jagdkarte zählt es ebenfalls mit.
- **Neu: das Ziel auf der Weltkarte.** Wohin der Richtungspfeil führt, steht auf der Weltkarte ein rundes Icon mit Goldrand. Schalter im Setup unter "Wegweiser".
- **Neu: ein Upgrade vom Händler auf die Sammelliste setzen.** Rechtsklick auf ein goldenes Teil in Upgrades. Es bleibt für diesen Charakter auf der Liste, mit Preis, bis er es besitzt, und alle Charaktere sehen es. Ein Klick setzt den Richtungspfeil zum Händler.
- **Ausverkaufte Ware.** Hatte ein Händler ein Teil mit begrenztem Vorrat bei deinem Besuch nicht, schickt dich Fieldkit dafür einen Tag lang nicht mehr hin. Bei begrenztem Vorrat warnt es dich vorher.
- **Besseres in der Tasche:** Für einen leeren Platz zählt jetzt jedes Rüstungsteil, auch graue. Ein Teil, das mindestens um die Hälfte besser ist als das getragene, zählt ebenfalls, auch wenn es nur wenige Punkte sind.
- **Sammelliste:** Was du an Kräutern, Erz, Leder und Fisch schon hast, wird wieder angezeigt, in einem Abschnitt je Sammelberuf.
- Der Beute-Text ist schwarz umrandet und bleibt etwas länger stehen, damit man ihn besser lesen kann.
- Behoben: Der Tooltip am Beute-Text kam auch außerhalb des Setups.
- Der ganze Code ist aufgeräumt. Änderungen in den Taschen, Looten und das offene Berufefenster brauchen deutlich weniger Rechenarbeit.
- Die Rezeptvorschläge der Sammelliste, die schon länger nicht mehr zu sehen waren, sind mit ihrem Schalter weg.

## Version 0.6.20

29 December 2026 / 29. Dezember 2026

**New files: please restart the game,** a /reload is not enough. NexusDB 0.1.10 is recommended.

### English

- **New: better in your bags.** If something in your bags is at least 5 % better than what you wear, a small window shows what changes in plus and minus, with "Equip" and "Leave in the bag".
  - It looks after looting, quests, shopping, mail and a new level, never in combat. Several items stand below each other, only the best one for each slot.
  - Items that become soulbound when equipped are marked, and "Equip all" leaves them out. If one of your other characters could use such an item more, the window says so.
  - Every item is asked about once. `/fk bags` shows all of them again. Trinkets stay out, because their effects cannot be judged. Switch in the setup under "General".
- **New in Upgrades: "Buy from a vendor".** Shows in gold what vendors sell ready-made for gold, for you and all your alts, with the price. A click sets the arrow to the nearest vendor. It only counts if it is clearly better than what is worn and beats everything you can make.
- **New: a short info window,** in English and German, with flags to choose the language. It opens once after the first login. The long help is behind the button "Details".
- **New: changelog in the game.** It opens once after every update and shows the last five versions.
- The Fieldkit icon in the title bar of every window opens the profession window along with the overview (not in combat).
- **The setup always lies on top.** While it is open, the rest of the screen is slightly dark and takes no clicks. In combat this goes away by itself. The field for the loot text has a tooltip that explains it.
- Thrown weapons are no upgrade for hunters any more. Items that only certain classes can wear are only suggested to them.
- Fixed: the leyline arrow (Skyborne) casts your racial like the action bar does, so also while the buff is still running.

### Deutsch

**Neue Dateien: bitte das Spiel neu starten,** ein /reload reicht nicht. NexusDB 0.1.10 wird empfohlen.

- **Neu: Besseres in der Tasche.** Liegt in deinen Taschen etwas, das mindestens 5 % besser ist als das, was du trägst, zeigt ein kleines Fenster die Änderungen in Plus und Minus, mit "Anziehen" und "In der Tasche lassen".
  - Es schaut nach dem Looten, nach Quests, Einkäufen, Post und einer neuen Stufe nach, nie im Kampf. Mehrere Teile stehen untereinander, für jeden Platz nur das beste.
  - Teile, die beim Anziehen seelengebunden werden, sind markiert, und "Alle anziehen" lässt sie aus. Bringt so ein Teil einem anderen deiner Charaktere mehr, steht das dabei.
  - Jedes Teil wird einmal gefragt. `/fk tasche` zeigt alle noch einmal. Schmuckstücke fehlen, weil sich ihre Effekte nicht bewerten lassen. Schalter im Setup unter "Allgemein".
- **Neu in Upgrades: "Beim Händler kaufen".** Zeigt in Gold, was es bei Händlern fertig für Gold gibt, für dich und alle deine Twinks, mit Preis. Ein Klick setzt den Richtungspfeil zum nächsten Händler. Es zählt nur, wenn es deutlich besser ist als das, was getragen wird, und besser als alles, was du herstellen kannst.
- **Neu: ein kurzes Info-Fenster,** auf Deutsch und Englisch, mit Flaggen für die Sprache. Es öffnet sich einmal nach dem ersten Login. Die ausführliche Hilfe steht hinter dem Button "Details".
- **Neu: Changelog im Spiel.** Er öffnet sich einmal nach jedem Update und zeigt die letzten fünf Versionen.
- Das Fieldkit-Icon in der Titelleiste jedes Fensters öffnet neben der Übersicht auch das Berufefenster (nicht im Kampf).
- **Das Setup liegt immer ganz oben.** Solange es offen ist, wird der Rest des Bildschirms leicht dunkel und nimmt keine Klicks an. Im Kampf verschwindet das von selbst. Das Feld für den Beute-Text hat einen Tooltip, der es erklärt.
- Wurfwaffen sind für Jäger kein Upgrade mehr. Was nur bestimmte Klassen tragen können, wird nur ihnen vorgeschlagen.
- Behoben: Der Leylinien-Pfeil (Skyborne) wirkt deine Volksfähigkeit wie die Aktionsleiste, also auch, solange der Buff noch läuft.

## Version 0.6.19

28 December 2026 / 28. Dezember 2026

No new files: a /reload is enough.

### English

- **New in the workbench: "Most profit", once at a vendor and once at the auction house.** Two fields at the top each show the one product from all your professions that brings the most profit right now.
  - Materials count at the cheapest way to get them: vendor, auction house or made yourself. What you own counts at what selling it would bring.
  - For the auction house the 5 % cut is taken off. Armor, weapons and bags offered at more than ten times the vendor's price do not count. The price is what sellers ask, so it is a hint and no promise.
  - The mouse on a field shows the whole calculation. "Open recipe" opens the recipe in the profession window, "Make" makes as many as your bags allow.
  - If nothing brings a profit, the field shows in orange what comes closest.
- The two fields replace "Most gold" at the top. The "Gold" view stays.
- The button for the gathering list is now called "To gathering list". The button "Search in AH" is gone: Shift + click on a material searches for it.
- Fixed: **the loot text sometimes counted one too few,** because the item was not in the bag yet. It now waits for the bags and corrects itself.
- Fixed: **the right trainer.** For the crafting main professions a trainer who has already shown you a recipe comes first, and high trainers come last until your skill is high enough.

### Deutsch

Keine neuen Dateien: ein /reload reicht.

- **Neu in der Werkbank: "Am meisten Gewinn", einmal beim Händler und einmal im Auktionshaus.** Zwei Felder ganz oben zeigen je ein Produkt aus allen deinen Berufen, das gerade den meisten Gewinn bringt.
  - Material zählt mit dem billigsten Weg: Händler, Auktionshaus oder selbst hergestellt. Was du schon hast, zählt mit dem, was es beim Verkauf bringen würde.
  - Beim Auktionshaus sind 5 % Gebühr abgezogen. Rüstung, Waffen und Taschen, die mehr als das Zehnfache des Händlerpreises kosten sollen, zählen nicht. Der Preis ist, was Verkäufer verlangen, also ein Hinweis und kein Versprechen.
  - Die Maus auf dem Feld zeigt die ganze Rechnung. "Rezept öffnen" öffnet das Rezept im Berufefenster, "Herstellen" stellt so viele her, wie deine Taschen hergeben.
  - Bringt nichts Gewinn, steht in Orange, was am nächsten herankommt.
- Die zwei Felder ersetzen oben "Meistes Gold". Die Ansicht "Gold" bleibt.
- Der Button für die Sammelliste heißt jetzt "Auf Sammelliste". Der Button "Im AH suchen" ist weg: Umschalt + Klick auf ein Material sucht danach.
- Behoben: **Der Beute-Text zählte manchmal eins zu wenig,** weil der Gegenstand noch nicht in der Tasche war. Er wartet jetzt auf die Taschen und korrigiert sich selbst.
- Behoben: **der richtige Lehrer.** Bei den Haupt-Handwerksberufen kommt ein Lehrer zuerst, der dir ein Rezept schon gezeigt hat, und hohe Lehrer kommen zuletzt, solange dein Skill nicht reicht.

## Version 0.6.18

27 December 2026 / 27. Dezember 2026

No new files: a /reload is enough. Please update NexusDB to 0.1.8 as well: it has the mailboxes and auction houses.

### English

- **New: an icon bar for your standard recipes,** above the recipe list in the profession window: bolts of cloth, bars and other things many recipes need. The number says how many you can make from your bags.
  - A click makes all of them, Shift + click makes one.
  - Right-click on any recipe you know pins it to the bar. For pinned recipes a click makes one and Shift + click all of them.
  - Right-click on an icon takes it off the bar. Each character has its own bar for each profession.
- **New: the way to the nearest mailbox and auction house,** in the menu of the direction arrow (Shift + right-click), or with `/fk mail` and `/fk ah`.
- **Workbench: a double-click on a recipe opens it in the profession window,** also when it belongs to another of your professions.
- **Upgrades:** the slots of the character now show the item you could make, not the one you are wearing.

### Deutsch

Keine neuen Dateien: ein /reload reicht. Bitte auch NexusDB auf 0.1.8 aktualisieren, dort stehen die Briefkästen und Auktionshäuser.

- **Neu: eine Icon-Leiste für deine Standardrezepte,** über der Rezeptliste im Berufefenster: Stoffballen, Barren und anderes, was viele Rezepte brauchen. Die Zahl sagt, wie viele du aus deinen Taschen herstellen kannst.
  - Ein Klick stellt alle her, Umschalt + Klick eins.
  - Rechtsklick auf ein gelerntes Rezept heftet es an die Leiste an. Bei angehefteten Rezepten stellt ein Klick eins her und Umschalt + Klick alle.
  - Rechtsklick auf ein Icon nimmt es von der Leiste. Jeder Charakter hat für jeden Beruf seine eigene Leiste.
- **Neu: der Weg zum nächsten Briefkasten und Auktionshaus,** im Menü am Richtungspfeil (Umschalt + Rechtsklick) oder mit `/fk post` und `/fk ah`.
- **Werkbank: Ein Doppelklick auf ein Rezept öffnet es im Berufefenster,** auch wenn es zu einem anderen deiner Berufe gehört.
- **Upgrades:** Die Plätze am Charakter zeigen jetzt den Gegenstand, den du herstellen könntest, nicht den, den du gerade trägst.

## Version 0.6.17

26 December 2026 / 26. Dezember 2026

No new files: a /reload is enough. Please update NexusDB to 0.1.7 as well: it has corrected skills for 32 recipes.

### English

- **Upgrades: recipes for Merchant's Favor can be switched off.** The new switch "Also for Merchant's Favor" is below "Recipes I could learn". When it is off, recipes that vendors sell only for Merchant's Favor stay out, and the next best recipe from a trainer or for gold takes their place. Recipes you already know always count. On by default, as before.

### Deutsch

Keine neuen Dateien: ein /reload reicht. Bitte auch NexusDB auf 0.1.7 aktualisieren, dort sind die Skillwerte von 32 Rezepten berichtigt.

- **Upgrades: Rezepte für Händlergunst lassen sich ausschalten.** Der neue Schalter "Auch für Händlergunst" steht unter "Rezepte, die ich lernen könnte". Ist er aus, bleiben Rezepte weg, die es bei Händlern nur für Händlergunst gibt, und das nächstbeste Rezept vom Lehrer oder für Gold rückt nach. Was du schon gelernt hast, zählt immer. Standardmäßig an, also wie bisher.

## Version 0.6.16

25 December 2026 / 25. Dezember 2026

New files: restart the game once, a /reload is not enough. **Please update NexusDB to 0.1.6 as well**: the places of the hunting map are in it.

### English

- New: **Where do I find it?** Skinning, Herbalism, Mining and Fishing open with a new page in the overview: everything the profession gathers, the animal in 3D or the map of the zone with glowing spots, what it leaves, which of your characters needs it, and the five best places for your skill and level. Cooking, Tailoring and First Aid have it too, for ingredients and cloth that enemies drop; there it shows what you need now, "Show all" adds the rest.
- New: **hunting map.** The zone in big with the best spots as a numbered round. Click a number to set the arrow. Also with `/fk hunt`.
- New: **on the way.** "Take me there" starts a round: the arrow leads you from spot to spot, a small window counts what you pick up, how much per hour, what it is worth and how long it still takes, and tells you when something is complete.
- New: **every material leads somewhere.** In the gathering list, the workbench and the training window an icon shows where a click goes: pin = hunting map, coin = arrow to the vendor, hammer = recipe in the workbench, scales = no good place known, better buy it.
- **Training for all crafting professions:** Alchemy, Blacksmithing, Leatherworking, Engineering, Enchanting, Cooking and First Aid join Tailoring. Open it with the new "Training" button at each profession in the overview.
- The **herb and ore arrow no longer needs GatherMate2.** Fieldkit also remembers every place where you find something yourself.
- Fixed: the arrow led to a trainer who does not teach the recipe at all.
- Fixed: the arrow led to a vendor on another continent although there was one on yours. If there is none, a line in the chat says so.
- The places are Classic data: in the new zones of Forever only your own finds and GatherMate2_Data are known, and single places can differ.

### Deutsch

Neue Dateien: Spiel einmal ganz neu starten, ein /reload reicht nicht. **Bitte auch NexusDB auf 0.1.6 aktualisieren**, dort stehen die Orte der Jagdkarte.

- Neu: **Wo finde ich was?** Kürschnerei, Kräuterkunde, Bergbau und Angeln öffnen in der Übersicht mit einer neuen Seite: alles, was der Beruf sammelt, das Tier in 3D oder die Karte des Gebiets mit leuchtenden Stellen, was es lässt, wer von deinen Charakteren es braucht, und die fünf besten Orte für deinen Skill und deine Stufe. Kochkunst, Schneiderei und Erste Hilfe haben die Seite auch, für Zutaten und Stoffe, die Gegner fallen lassen; dort steht, was du jetzt brauchst, "Alle zeigen" zeigt den Rest.
- Neu: **Jagdkarte.** Das Gebiet in groß mit den besten Stellen als nummerierte Runde. Klick auf eine Zahl setzt den Richtungspfeil. Auch mit `/fk jagd`.
- Neu: **Begleiter.** "Führ mich hin" startet eine Runde: Der Richtungspfeil führt dich von Stelle zu Stelle, ein kleines Fenster zählt mit, was du aufsammelst, wie viel pro Stunde, was es wert ist und wie lange es noch dauert, und meldet sich, wenn etwas komplett ist.
- Neu: **Jedes Material führt irgendwohin.** In Sammelliste, Werkbank und Ausbildung zeigt ein Icon, wohin ein Klick geht: Nadel = Jagdkarte, Münze = Richtungspfeil zum Händler, Hammer = Rezept in der Werkbank, Waage = keine gute Stelle bekannt, besser kaufen.
- **Ausbildung für alle Herstellungsberufe:** Alchemie, Schmiedekunst, Lederverarbeitung, Ingenieurskunst, Verzauberkunst, Kochkunst und Erste Hilfe kommen zur Schneiderei dazu. Öffnen mit dem neuen Button "Ausbildung" bei jedem Beruf in der Übersicht.
- Der **Kräuter- und Erz-Richtungspfeil braucht GatherMate2 nicht mehr.** Fieldkit merkt sich außerdem jede Stelle, an der du selbst etwas findest.
- Behoben: Der Richtungspfeil führte zu einem Lehrer, der das Rezept gar nicht lehrt.
- Behoben: Der Richtungspfeil führte zu einem Händler auf einem anderen Kontinent, obwohl es auf deinem einen gab. Gibt es keinen, steht das im Chat.
- Die Orte sind Classic-Daten: In den neuen Gebieten von Forever kennt Fieldkit nur deine eigenen Funde und GatherMate2_Data, und einzelne Stellen können abweichen.

## Version 0.6.15

A new file: restart the game once, a /reload is not enough. Please update NexusDB to 0.1.5 as well: it has the prices in Favor.

### English

- New: **Training.** The whole way of a profession from your skill to a goal (75, 150, 225 or 300): what to make and how many, what to learn from whom, and one shopping list for all of it. Tailoring for now, other professions follow. "Useful" makes bags first, then good cloth gear, then what sells; "Cheap" takes the cheapest materials. Only recipes from trainers and from vendors who take gold. The plan is made anew as you go. Open it with the new icon in the title bar, the button in the overview of Tailoring or `/fk training`.
- The shopping list counts your bags, your bank and your other characters, and says who has what. Every character has to log in once for that.
- At a vendor, a button buys what your training still needs, several stacks at once.
- Gathering list: a recipe you still have to buy is on the list itself, in blue, also under "For ..." of another character. A click sets the arrow to the vendor.
- Recipes sold for **Favor** say so, with the price, in Upgrades, the gathering list and the vendor window.
- "Learn next" and the trainer window tell you when a trainer will probably send beginners away, and name one who teaches you.
- Fixed: the arrow for cooking led to campfires that were long gone. Only fixed fires count now.
- Fixed: Upgrades compared items for your other characters with what the character you are playing wears.

### Deutsch

Eine neue Datei: Spiel einmal ganz neu starten, ein /reload reicht nicht. Bitte auch NexusDB auf 0.1.5 aktualisieren, dort stehen die Preise in Händlergunst.

- Neu: **Ausbildung.** Der ganze Weg eines Berufs von deinem Skill bis zu einem Ziel (75, 150, 225 oder 300): was du herstellst und wie viel, was du bei wem lernst, und eine Einkaufsliste für alles. Vorerst Schneiderei, andere Berufe folgen. "Nützlich" macht zuerst Taschen, dann gute Stoffsachen, dann was sich verkauft; "Billig" nimmt die billigsten Materialien. Nur Rezepte vom Lehrer und von Händlern, die Gold nehmen. Der Plan rechnet unterwegs mit. Öffnen mit dem neuen Icon in der Titelleiste, dem Button in der Übersicht der Schneiderei oder `/fk ausbildung`.
- Die Einkaufsliste zählt deine Taschen, deine Bank und deine anderen Charaktere mit und sagt, wer was hat. Jeder Charakter muss sich dafür einmal einloggen.
- Beim Händler kauft ein Button, was für die Ausbildung noch fehlt, auch mehrere Stapel auf einmal.
- Sammelliste: Ein Rezept, das du erst kaufen musst, steht jetzt selbst darauf, in Blau, auch unter "Für ..." bei einem anderen Charakter. Ein Klick setzt den Richtungspfeil zum Händler.
- Rezepte für **Händlergunst** sind so gekennzeichnet, mit Preis, in Upgrades, Sammelliste und Händlerfenster.
- "Als Nächstes lernen" und das Lehrerfenster sagen dir, wenn ein Lehrer Anfänger wahrscheinlich wegschickt, und nennen einen, der dich unterrichtet.
- Behoben: Der Richtungspfeil zur Kochstelle führte zu längst erloschenen Lagerfeuern. Jetzt zählen nur feste Kochstellen.
- Behoben: Upgrades verglich Gegenstände für andere Charaktere mit dem, was der eingeloggte Charakter trägt.

## Version 0.6.14

New files: restart the game once, a /reload is not enough. **NexusDB is no longer in the zip.** If you already have it, there is nothing to do; otherwise install it separately (see Installation).

### English

- New: **Upgrades.** Which gear your professions can make would improve your characters? Every character with a figure and its slots, rated by talent tree, green for now, orange for the next levels (0 to 5, your choice). Only recipes you know; a switch also shows recipes you could learn next, in blue. Weapon skills count too: a weapon you have not learned yet says so and names the weapon master. Click opens the recipe, right-click puts the materials on the gathering list. Open it with the icon in the title bar, the button in the workbench or `/fk upgrades`.
- The green + in the recipe list now judges like the Upgrades window.
- The info window is available in English; before it was German only.
- The direction arrow and the gathering list always stay on top of other windows.
- Closing the overview closes Fieldkit's other windows too; help and source lists close with the window they were opened from. The gathering list stays.
- Fixed: errors in dungeons, where the game hides who a creature is.
- Fixed: reputation was shown as a number ("#529") instead of its name.
- Fixed: "What to learn next" stayed empty at some skill levels (Engineering 225 and 290, Leatherworking 290).
- Fixed: a few texts in the wrong language, windows that would not close in combat, amounts on the gathering list after a language switch.
- The old Fieldkit window (`/fk alt`) is gone. Crafting many items in a row takes less computing.

### Deutsch

Neue Dateien: Spiel einmal ganz neu starten, ein /reload reicht nicht. **NexusDB ist nicht mehr in der Zip.** Wer es schon hat, muss nichts tun; sonst extra installieren (siehe Installation).

- Neu: **Upgrades.** Welche Ausrüstung aus deinen Berufen macht deine Charaktere besser? Jeder Charakter mit Figur und Plätzen, bewertet nach Talentbaum, grün für jetzt, orange für die nächsten Stufen (0 bis 5, einstellbar). Nur gelernte Rezepte; ein Schalter zeigt in Blau auch Rezepte, die du als Nächstes lernen könntest. Waffenfertigkeiten zählen mit: Bei einer Waffe, die du noch nicht gelernt hast, steht das dabei, samt Waffenmeister. Klick öffnet das Rezept, Rechtsklick setzt die Materialien auf die Sammelliste. Öffnen über das Icon in der Titelleiste, den Button in der Werkbank oder `/fk upgrades`.
- Das grüne + in der Rezeptliste urteilt jetzt wie das Upgrades-Fenster.
- Das Info-Fenster gibt es jetzt auch auf Englisch.
- Richtungspfeil und Sammelliste liegen immer über anderen Fenstern.
- Schließen der Übersicht schließt auch die anderen Fieldkit-Fenster; Hilfe und Quellenlisten schließen mit dem Fenster, aus dem sie geöffnet wurden. Die Sammelliste bleibt.
- Behoben: Fehler in Dungeons, wo das Spiel verbirgt, wer eine Kreatur ist.
- Behoben: Ruf stand als Nummer ("#529") statt mit Namen da.
- Behoben: "Als Nächstes lernen" blieb bei manchen Skillwerten leer (Ingenieurskunst 225 und 290, Lederverarbeitung 290).
- Behoben: einzelne Texte in der falschen Sprache, Fenster, die sich im Kampf nicht schließen ließen, Mengen der Sammelliste nach einem Sprachwechsel.
- Das alte Fieldkit-Fenster (`/fk alt`) gibt es nicht mehr. Wenn du viele Items hintereinander herstellst, rechnet Fieldkit weniger.

## Version 0.6.13

Coming from 0.6.10 or newer, a /reload is enough. From an older version, restart the game once.

### English

- Fixed: after switching the client language, recipes showed up twice in the workbench and the lists (once in each language). Recipes are now matched by their ID; existing doubles are removed at login, for every character.
- Closing the profession window closes Fieldkit's windows too (overview, workbench, setup, send list and the others). The collect list, the arrows and the loot text stay.
- The close button of the overview closes the profession window as well (not in combat).

### Deutsch

- Behoben: Nach einem Wechsel der Spielsprache standen Rezepte doppelt in der Werkbank und den Listen (je einmal pro Sprache). Rezepte werden jetzt über ihre ID erkannt; vorhandene Doppelte verschwinden beim Login, für alle Charaktere.
- Schließen des Berufefensters schließt auch die Fieldkit-Fenster (Übersicht, Werkbank, Setup, Versandliste und die anderen). Sammelliste, Pfeile und Beute-Text bleiben.
- Das Schließen-Kreuz der Übersicht schließt auch das Berufefenster (nicht im Kampf).

## Version 0.6.12

Coming from 0.6.10 or 0.6.11, a /reload is enough. From an older version, restart the game once.

### English

- Fixed: the send list and the junk selling skipped the fifth bag (reagent bag, for example a leatherworking pouch).

### Deutsch

- Behoben: Die Versandliste und der Ramsch-Verkauf haben die fünfte Tasche ausgelassen (Reagenzientasche, zum Beispiel ein Kürschnersäckchen).

## Version 0.6.11

Coming from 0.6.10, a /reload is enough. From an older version, restart the game once.

### English

- Fixed: with Baganator, the send list could lie on top of the bags. It now always stands beside the whole bag window and moves to a side where there is room.

### Deutsch

- Behoben: Mit Baganator konnte die Versandliste auf der Tasche liegen. Jetzt steht sie immer neben dem ganzen Taschenfenster und weicht auf eine Seite aus, auf der Platz ist.

## Version 0.6.10

New file: restart the game once, a /reload is not enough. Coming from 0.6.8 or older, copy all folders from the zip.

### English

- New: **send list.** In "Professions of all characters", a letter icon at a profession chooses who gets materials. At the mailbox, and beside your open bags, a list then shows what fits which character, whatever their skill is. "Into letter" attaches it and fills in the name, sending is always your own click.
- The tooltip in the send list names the recipes an item is needed for. An orange dot means one of your own professions uses it too. Potions, elixirs, food and drink only go into a letter if you click them.
- Both lists have a switch in the setup under General. `/fk send` opens the list anywhere.
- New: **the overview, the workbench and Blizzard's profession window follow each other**, in both directions: choose a profession in one, and the others change too.
- New in the setup: the size of the arrow back to 100 % with one click, and a button that brings a lost arrow back.
- Changed: metres or yards is one switch now.
- Fixed: at a size other than 100 %, the arrow did not stay where you dropped it.

### Deutsch

- Neu: **Versandliste.** In "Berufe aller Charaktere" wählst du mit dem Brief-Icon an einem Beruf, wer Materialien bekommt. Am Briefkasten und neben deinen offenen Taschen zeigt dann eine Liste, was zu welchem Charakter passt, egal wie hoch sein Skill ist. "In den Brief" legt alles hinein und trägt den Namen ein, abschicken musst du immer selbst.
- Der Tooltip in der Versandliste nennt die Rezepte, für die ein Item gebraucht wird. Ein oranger Punkt heißt: Das braucht auch einer deiner eigenen Berufe. Tränke, Elixiere, Essen und Getränke kommen nur in den Brief, wenn du sie anklickst.
- Beide Listen haben einen Schalter im Setup unter Allgemein. `/fk versand` öffnet die Liste überall.
- Neu: **Übersicht, Werkbank und Blizzards Berufefenster folgen einander**, in beide Richtungen: Wählst du in einem einen Beruf, wechseln die anderen mit.
- Neu im Setup: Größe des Richtungspfeils mit einem Klick auf 100 %, und ein Button, der einen verlorenen Richtungspfeil wiederherstellt.
- Geändert: Meter oder Yards ist jetzt ein einziger Schalter.
- Behoben: Bei einer anderen Größe als 100 % blieb der Richtungspfeil nicht dort, wo du ihn losgelassen hast.

## Version 0.6.9

New folders: restart the game once, a /reload is not enough. When you update, you can delete `RecipeData.lua`, `TrainerData.lua`, `RankData.lua`, `VendorData.lua`, `StationData.lua` and `Fixes.lua` from the folder `Fieldkit`, they are no longer used.

### English

- New: the game data now comes from **NexusDB**, a shared database that is in the same zip. What you see at trainers and vendors counts for every addon that uses it. What Fieldkit already remembered moves over by itself at the first login.
- New: **the arrow is always there.** Without a target a pale round icon stays, so you can always open its menu (Shift + right-click). Without a target it goes away in combat, in dungeons, raids and battlegrounds and on a flight path.
- New: **as a ghost, the arrow leads to your corpse.** Afterwards your last target is back. Both have a switch in the setup under Guide.
- Data: recipes and trainers of game version 1.60.1.71542, with more trainers and corrected skills, most of them in Tailoring.
- Changed: a vendor price with a reputation discount no longer replaces the full price.

### Deutsch

- Neu: Die Spieldaten kommen jetzt aus **NexusDB**, einer gemeinsamen Datenbank, die in derselben Zip liegt. Was du bei Lehrern und Händlern siehst, gilt für alle Addons, die sie benutzen. Was sich Fieldkit schon gemerkt hat, wird beim ersten Login von selbst übernommen.
- Neu: **Der Richtungspfeil ist immer da.** Ohne Ziel bleibt ein blasses rundes Icon stehen, damit du sein Menü immer öffnen kannst (Umschalt + Rechtsklick). Ohne Ziel verschwindet es im Kampf, in Dungeons, Schlachtzügen und Schlachtfeldern und auf dem Flugmeister.
- Neu: **Als Geist zeigt der Richtungspfeil zu deiner Leiche.** Danach gilt dein voriges Ziel wieder. Beides hat einen Schalter im Setup unter Wegweiser.
- Daten: Rezepte und Lehrer der Spielversion 1.60.1.71542, mit mehr Lehrern und korrigierten Skills, die meisten in Schneiderei.
- Geändert: Ein Händlerpreis mit Ruf-Rabatt ersetzt nicht mehr den vollen Preis.

## Version 0.6.8

No new files: a /reload is enough. If the version number still shows 0.6.7, restart the game once.

- New: the tooltip of a recipe you have not learned says whether the recipe is tradeable or binds when picked up. Before, only the overview showed it.
- New: recipes that need a completed quest say so. The 18 leg recipes of Aisarra Nightmeadow in Mount Hyjal need "Friendly Advice".
- Data: eight cooking recipes (for example Flank au Poivre and Swiftstrike Steak) and Formula: Enchant Bracer - Agility are tradeable since the hotfixes of December 17.

## Version 0.6.7

No new files: a /reload is enough. If the version number still shows 0.6.6, restart the game once.

- New: the **setup has tabs**: General, Prices, Learning, Guide, Gathering list, Professions and Skyborne (only with the racial). The window is much lower and keeps its size when you change tabs. The buttons Gathering list, Info and Reset windows are at the bottom of every tab.
- Changed: **"Reset windows"** (was "Reset positions") puts every Fieldkit window back in the middle of the screen, the closed ones too. Before, it was only the old Fieldkit window and the gathering list.
- Changed: crafting and gathering professions share one tab, and every profession is there only once. The switches now say what they do: "Gathering list shows what is missing" and "Gathering list shows what you have".
- Changed: the **workbench** has two rows of buttons: your professions with their names, and the five views below them.
- Changed: "Raw goods" in the workbench is now called "Materials".
- Fixed: on a character with many professions, "Recommended" covered the First Aid button in the workbench.
- Data: 7 vendors updated from the game (repairs or not, position).

## Version 0.6.6

No new files: a /reload is enough. If the version number still shows 0.6.5, restart the game once.

- New: the **scan button at the auction house** fills up while the prices are read and counts the seconds while it waits for the server. It is locked while a scan runs, while the automatic scan is switched on, and while the game does not allow a full scan yet (once every 15 minutes). Its text and tooltip say why.
- New: **delete from the gathering list**: one material, everything of one character, or the whole list. Use the x at the end of a row, the trash can in the title bar, or the right-click menu. Fieldkit asks first before it deletes a character or the whole list.
- New: **left-click on the leyline arrow casts your racial** (Skyborne).
- Changed: the automatic scan also starts while the auction house is already open, as soon as its 2 hours are over.
- Changed: the overview and the recipe book are as big as the workbench. A window that opens over another one lies below its title bar, so every title bar stays visible.
- Changed: the setup always opens in the center. The other Fieldkit windows are dimmed and locked while it is open.
- Changed: "Workbench" in the overview leaves the overview open.
- Changed: the info window (still German only) is corrected and complete, in the same order and with the same icons as the title bar.
- Changed: the German texts say "Richtungspfeil" everywhere.
- Fixed: the price scan skipped the first auction of the list.
- Fixed: the price scan could wait longer than needed before it started to read.
- Data: Fixes.lua now carries 123 corrections from the game, 9 more vendors are updated (repairs or not, position).

## Version 0.6.5

**New files: restart the game once** (a /reload is not enough).

- New: **vendor window** (bag button in the title bar of the profession window, or `/fk vendors`): 1,103 vendors with what they sell and their prices, nearest first with the distance, for your zone, the area around you or the whole continent. Green = sells something for this character's professions. A click unfolds the goods, a search finds a vendor or an item anywhere. Vendors who repair are marked, with an arrow to the nearest one.
- New: **trainer window** (spellbook button, or `/fk trainer`): every profession trainer around you with the ranks and recipes they teach, skill and cost. Green = this character can still learn something there, "3 new" = right now. "up to 150" is the rank a trainer really teaches. Filter by profession, search by trainer, profession or recipe, and an arrow to the nearest trainer with something new for you.
- New: **loot text**: what you get floats up above your character with the count in your bags. Green = for this character's professions, yellow = for another of your characters, grey = the rest (switch in the setup).
- New: **arrow to the nearest forge, anvil or cooking fire**. When a recipe needs one and none is close, a button on the recipe page shows the distance and sets the arrow.
- New: **menu on the arrow**: Shift + right-click. Herbs and ore on or off, the nearest repair, trainers, forge, anvil and fire, and all Fieldkit windows. Shift + drag moves the arrow at any time.
- New: **Fieldkit icon in every window**: closes all Fieldkit windows and brings back the overview. The profession window stays open and goes back to its first tab (not in combat).
- New: every badge in the overview shows the right trainer for your skill with the distance; a click sets the arrow.
- New: a small arrow behind vendor materials in the recipe list and the recipe book leads to the nearest vendor, with name, distance and price in the tooltip.
- Changed: trainers are chosen by the rank they really teach, not by their highest recipe.
- Changed: the title of the profession window is no longer covered by Fieldkit's buttons.
- Changed: the German texts say "Lehrer" everywhere.
- Fixed: "Open recipe" in the workbench did nothing when another profession was open.
- Data: Fixes.lua now carries 117 corrections from the game, 16 vendors are confirmed to repair or not.

## Version 0.6.4

**New files: restart the game once** (a /reload is not enough).

- New: **Workbench** (anvil button in the title bar, right after FieldKit, or `/fk werkbank`): what to make right now. Three recommendations on top (cheapest skill point, most gold, easiest), a list with item icons and five views: Recommended, Skill up, Gold, Easy and Raw goods. On the right the recipe with every material as an icon (have / need, where it comes from, price) and the buttons "Search in AH", "Open recipe" and "On the list". "All" shows every profession in one list.
- New: at the auction house the workbench checks the materials you must buy **live**: how many are on offer and what the amount you need really costs. Missing goods turn red and the recipe moves down.
- New: **Raw goods** in the workbench: herbs, ore, stone, gems, leather, fish and cloth in your bags with their AH value, and whether crafting them pays more than selling.
- New: "Open recipe" switches the profession window to the right profession first (e.g. Mining open, a Tailoring recipe chosen).
- New: **Overview** replaces the old window (FieldKit button, minimap button, `/fk`): one badge per profession, always two main and three secondary ones, an empty badge for each one you have not learned. A click on a badge shows what you can learn next for it: learn now, soon (with the exact skill points to the next one), after the next rank, and the next rank with a trainer Arrow.
- New: **bags open at the mailbox** and close again when you leave it (switch in the setup, on by default). Works with Baganator too.
- New: Fieldkit learns the names of NPCs the data knows only by number (point at or target them).
- Changed: the leyline arrow stays on while the long buff runs (it can be charged again at any time) and skips the leyline you just used.
- Changed: the herb and ore arrow goes away while you are dead or a ghost.
- Data: recipes updated from ForeverDB.net (build 1.60.1.71346): 217 recipes need different material amounts. Fixes.lua now carries 83 corrections from the game.
- Fixed: the corrections in Fixes.lua were loaded but never used.
- Fixed: the price scan read the auction list before it was filled (0 prices, and then no automatic scan for 2 hours). It now waits for the full list, knows the 15 minutes between full scans (also from other addons, the button shows the minutes) and gives up after 60 seconds instead of waiting forever.

## Version 0.6.3

A big update: Fieldkit moves into the profession window. **New files: restart the game once** (a /reload is not enough).

- New: **Fieldkit's own recipe list** covers the left half of the profession window and follows the profession tabs. It lists every recipe of the profession, learned ones in their skill colours, the others in the quality colour of their item. Search by name and material, skill from / to, a filter menu (known, unknown, trainer, vendor, quest, loot, only my faction, still gives skill points, can make now, new in Forever, makes me stronger) and "Sort" (by group, by skill, known / unknown, "In this zone"), both with "Apply". A star marks recipes on the gathering list. A click on a recipe you do not know yet shows its materials and where to learn it.
- New: **from material to recipe in the profession window.** "your recipe >" behind a material jumps to the recipe that makes it. A "< Back" button under the recipe's icon brings you back to where you were.
- New: **Fieldkit block on the recipe page** above "Track recipe": profit, sale price, material cost, skill bar and skill-up chance. Below it the buttons Vendor and Trainer (nearest first, a click sets the Arrow) and the amount for the gathering list. The old profit drawer under the window is gone.
- New: Fieldkit lines in **Blizzard's own tooltips** on the recipe page (product and materials). Every Fieldkit line starts with "Fieldkit", every auction price shows its age.
- New: **buttons in the title bar** of the profession window: FieldKit, gathering list, professions of all characters, recipe book, Info and Setup.
- New: **Professions of all characters** (`/fk chars`, Ctrl + click on the minimap button): every character with surname, level, professions, skill and recipes, a search "who knows it?". Hide a character with the eye, right-click to forget one (with a question first). Item tooltips say which of your characters can make or gather an item.
- New: **one gathering list for the whole account**, grouped by character: your own needs on top, then "For <character>" with what the others still lack and a green "you have N" when you can send it. Each material shows one number: what is still missing (orange, red when you have none). Have and need are in its tooltip. Materials you can make yourself appear indented as "or ...".
- New: **Info window** with all help in sections, a quick start on top. The "?" in the recipe book, the gathering list and "Professions of all characters" opens it right at the part for that window.
- New: **"Learn (n)" tab:** the number says how many recipes a trainer teaches you right now. Overview rows show a ">" and light up: a click leads to that profession.
- New in the **recipe book**: button "Trainers" (every trainer of the chosen profession, also without the profession), "recipe >" behind materials you can make (click jumps there, "< Back" returns, also from the shopping list), a short note after + ("On the shopping list: ...").
- New: **Shift + click on a material** (gathering list, recipe book, shopping list) puts it into the auction house search when the auction house is open, else into the chat.
- New: Fieldkit **learns from the game**: skills shown by trainers and the skill colours of your recipes correct the data at once, for all your characters (Fixes.lua carries 71 such corrections for everyone). Learning skills for Leatherworking trainer recipes now come from ForeverDB.
- Changed: the "Useful" tab is gone, its functions are in the new recipe list. Tabs: Overview, Learn, Skill up, Gold. Gold always shows all your professions, one list or by profession.
- Changed: the window opened last lies on top (recipe book, professions of all characters, source lists).
- Removed: the green dot in Blizzard's recipe list and `/fk punkt`.

## Version 0.6.2

- New: learning Mining or Herbalism switches on the ore or herb arrow by itself (once, with a line in the chat). Without GatherMate2 the line says to install it.

## Version 0.6.1

- New: **recipe book.** Every recipe of every profession with materials and prices, also for characters without the profession (a bank character shopping for others). Search all recipes and materials, one tab per profession or all. Click a recipe for its materials and where to learn it; + puts it on a **shopping list** with the amount to make, what you have, what you need and the total to buy. Shift + click posts a recipe in the general, party or guild chat. Button in the settings, or `/fk book`.
- New: **"Skill up" tab** (fifth tab): what to make right now for skill points, cheapest point first. Cost = the materials you still lack, at vendor or auction price; what is in your bags is free. Views "Buy everything (fast)" or "Gather what I can myself", filters for "materials all in my bags" and "only with known prices". The profit drawer at the profession window got a second row with the skill-up chance, cost per point and free crafts from your bags.
- New: **at a vendor** Fieldkit sells your grey junk and repairs your gear by itself (two switches, a line in the chat says what it brought or cost).
- New: **class trainer and profession trainer** ticked in the minimap tracking menu by itself, at login and after death (two switches).
- New for **Skyborne**: round **leyline / convergence arrow** with your racial's icon to the nearest leyline (High Order) or elemental convergence (Windshaper), recently seen ones first. Hidden while your long buff has more than 10 minutes left. Needs the addon Skyborne Leyline & Convergence Marker.
- Changed: junk selling, repair and the leyline arrow also exist in Squared Away. While one of them is on there, its switch in Fieldkit is grey with a note, and a click says to switch it off in Squared Away first.
- Fix: the tooltip of the "Fieldkit: scan prices" button no longer covers the button. It opens above it, or below when there is no room above.
- Fix: price lines in item tooltips use Blizzard's coin display again.
- Better: longer tooltips in the settings have paragraphs.
- New files (Book.lua, Ley.lua): restart the game once (a /reload is not enough).

## Version 0.6.0

- New: **search and filter** in the Fieldkit window, below the tabs. The search finds recipes by name and by material ("Peacebloom" shows every recipe that needs it). Level and skill ranges. A filter menu per tab: Useful (can make now, gives skill points, makes me stronger, gathering list first), Learn (trainer, vendor, drop, quest, chest, BoE or BoP, only new in Forever), Gold (only with profit, sort by profit, profit in % or sale price). The button shows how many filters are on.
- New: **bigger window**, as tall as the profession window, four equal tabs.
- New: **opens with the profession window and follows it.** Clicking a profession shows "Useful" for it, the "Professions" tab at the top of the profession window shows the overview. Without a profession window every tab shows all professions.
- New: **overview rebuilt**: Crafting and Gathering under gold headings, skill centred in its own column, a skill bar per profession (gold at the cap), one info line (recipes known, possible now, to learn now, cap reached). A click leads to Useful (gathering professions: Gold).
- New in Useful: the number "Possible" (how many you can make from your bags) is coloured by the skill-up chance: orange for sure, yellow likely, green maybe, grey none. A green + after the name: makes you stronger now.
- New: **foldable profession headings** in Useful, Learn and Gold (remembered per character), with a gold line under each heading.
- New in Learn: section **"Already learned"** per profession.
- New: **from material to recipe.** Click a recipe in Useful to open its materials (have / need, where each comes from). "your recipe >" jumps to the recipe that makes the material (also selected in the profession window), "recipe to learn >" shows where to learn it. A "Back" button returns.
- New in Gold: view **"Cost per skill point"** (filter menu): material cost divided by the skill-up chance, cheapest first. Own gathered materials are free.
- New: **Fishing** as a gathering profession: 26 fish and fishing materials, a block with your fish in the gathering list (switch in the settings), fish you can catch count as gathered for Cooking, fish prices in Gold with Cooking.
- New: **Forever recipes of the gathering professions** (Herbalism, Skinning, Fishing camping recipes): in Learn with a trainer chip, in Useful, Gold and the gathering list once learned.
- New: **welcome page** on the first start (three steps), and a "?" button in the title bar that brings it back.
- New: **- and + buttons** for the amount in the gathering list (shift: 5 at a time).
- New: tooltips on the tabs, search, filter, range boxes and buttons; the info window is rewritten around the tabs; empty lists say what to do next.
- Fix: the auction house scan no longer starts over at 100 %.

- New: **Fieldkit's own recipe database** (RecipeData.lua): all 2,494 recipes of every profession with materials, product, skill colours, recipe item and where it comes from (trainer, vendor with price and limited stock, drops with chance, quests, objects). Fieldkit now knows every recipe your character has learned without opening the profession window, and the skill colour follows your skill.
- New: **own auction house scan.** At the auction house a button "Fieldkit: scan prices" (top right) reads every auction once and keeps the cheapest price per piece, account-wide for this realm and faction: a bank character scans, all your characters see the prices. Optional: scan by itself when the auction house opens (at most every 2 hours). Settings "Prices": automatic (the newer price), Fieldkit scan or Auctionator. Fieldkit no longer needs Auctionator. Without Auctionator, item tooltips get a line "Auction (Fieldkit)" with the price and how old the scan is (with Auctionator installed, its own line stays alone).
- New: **settings window rebuilt** in landscape as cards in two columns: left Window, Prices, Learning, Guide; right Gathering list, Professions in the list, Gatherers. One switch per row (no cut-off labels), small status badges on the cards.
- New: **profit drawer at the profession window.** A drawer under the recipe page in Blizzard's frame style, sliding out when you pick a recipe: product icon and name, the profit in big numbers with coin icons, sells for (after the 5 % AH cut), materials (what you gather yourself is free), stack price, and a bar of what the materials eat from the sale. Point at it for every material. Also for recipes you have not learned yet. Switch in the settings under Window. The Gold tab stays as the ranking, now one line per recipe.
- New: **gathering professions in the gathering list.** Herbalism, Skinning and Mining each get a block with what you carry (herbs, leather, ore, stone, gems), with the count and what it is worth at the auction house (after the 5 % cut). Switch per profession in the settings: "Show in the gathering list" (the same switch now also stands at the crafting professions). The old switch "Count as gather" is gone: gathered materials always count as gathered.
- New: **German window texts.** Tabs (Übersicht, Nützlich, Lernen, Gold), help lines, Learn next and the tooltips follow the game language.
- New: **skill colour bar** under each recipe in "Useful now" and "Learn next": orange, yellow, green and grey ranges, the white line is your skill.
- New: **source chips** in "Learn next": Trainer, Vendor, Drop, Quest, Chest, each with the zone of the nearest one. Point at a chip for all trainers, vendors (price, limited stock) or creatures (level, drop chance, zone); click it for the Fieldkit arrow. A small Alliance or Horde icon marks recipes only one faction gets.
- New: **recipes from vendors, drops and quests** in "Learn next", in their own section per profession that opens with a click (only recipes that are still yellow or better for you). Tooltips say whether the recipe binds, which reputation it needs and whether it is new in Forever.
- New: **star** in front of recipes ("Useful now", Gold tab): the same as Blizzard's "Track recipe" box. A click ticks or unticks the box in the profession window, and ticking the box there lights the star in Fieldkit. A click on a recipe line in the gathering list takes it off everywhere. (Shift + right-click still works.)
- Better: tooltips show label and value in two columns (learn skill, cost, skill-up values; sells for, after AH cut, stack, profit).
- New in the Gold tab: **stack prices.** Leather, herbs, ore and everything else that stacks shows the price per piece and per full stack in one column, for example 39c/7s80c, piece in green and stack in yellow (stack size read from the game). New block **Cloth** (Linen, Wool, Silk, Mageweave, Runecloth, Felcloth), shown for all characters and with Tailoring or First Aid selected. Crafted products show their stack price in the tooltip.
- Changed: **minimap button** left-click opens the Fieldkit window, right-click the gathering list, shift + click the settings.
- New files (RecipeData.lua, Prices.lua): restart the game once (a /reload is not enough).
- Data: ForeverDB.net (build 1.60.1.71309); Classic fallback from the CMaNGOS Classic DB (GPL-3.0) for recipe item binding, missing drop chances and where drop creatures stand.

## Version 0.5.1

- New: **Gold tab.** Which recipe earns the most at the auction house, best first. Materials you gather yourself count as free, vendor materials at the vendor price, everything else at its AH price; the profit is after the 5 % AH cut. For comparison the tooltip also shows the profit if you bought every material at the AH. Gathering professions show what the gathered goods fetch, per piece and per stack of 20, from which skill. Grey: price older than 3 days. Needs Auctionator (any of your characters scanning counts). Click opens the recipe in the profession window, shift + right-click puts it on the gathering list.
- New: **Find Herbs and Find Minerals switch on by themselves** in the minimap tracking menu when the character has the profession, also again after death. Switch per gathering profession in the settings under Gatherers ("Show on the minimap"). The game shows only one search at a time; Fieldkit says so once.
- Better: clicking a recipe while the profession window is open selects it in Blizzard's list (and clears a search text that would hide it).

## Version 0.5.0

- New: **Fieldkit arrow.** Click a trainer (or a recipe) in "Learn next", or a vendor line in the gathering list, and a small arrow shows the way: the round icon of the target (profession or item) with an arrow circling it, the distance and the name; the tooltip names the zone. Green on course, yellow a bit off, red the wrong way. Short sounds when you turn away (higher: turn right, lower: turn left), a click when you are back on course, a chime on arrival; then it clears itself. Right-click removes it. Move it while the settings are open. Meters or yards, and its size, in the settings.
- New: **herb arrow and ore arrow** (needs GatherMate2). The arrow points to the nearest herb or ore vein you can gather with your skill, with its icon and name. Within 15 yards a spot is skipped for two minutes and the next one is taken; right-click skips one. A trainer or vendor you click comes first. Per character, and only for professions the character knows. Optional: also in cities (then the nearest spot in another zone of the continent).
- New: **vendors for the gathering list.** 512 vendors that sell 105 crafting materials, from ForeverDB, plus every vendor you open yourself. The tooltip of a vendor line shows the nearest vendor; a click shows the way.
- New: **trainer next to each recipe** in "Learn next", and the nearest trainer on your continent comes first (no more trainers on another continent). A click shows the way.
- New: **green dot in the Blizzard recipe list** in front of every recipe on the gathering list, and a green check in Fieldkit's list.
- New: the material tooltip in the gathering list lists every recipe with its amount and the total.
- New: **settings window rebuilt** with switches in SquaredAway's style and the sections Window, Gathering list, Professions (crafting), Gatherers (with "count as gather" per gathering profession), Guide and Learning. Gear button in the Fieldkit window.
- Better: trainer recipes you cannot learn yet are now read at the trainer too, so estimated skill values ("~") are replaced by the real ones. Estimates without data now use the yellow skill value.
- Data: trainer recipes refreshed (ForeverDB build 1.60.1.71309), new VendorData.lua.
- Fixes: tooltip error on recipe lines, waypoint arrow across zones with TomTom.
- New files: restart the game once (a /reload is not enough).

## Version 0.4.0

- New: gathering list. A small window that stays on screen with one block per profession: the target recipe and amount, then every material you still need, marked Gather (you can gather it with your own gathering profession and skill), Vendor (thread, flux, vials, spices; prices are remembered at vendors), Make (you make it yourself, for example bars, and its materials are listed too) or AH (auction house or loot). What is in your bags (and bank, if switched on) is subtracted; complete lines disappear.
- Which recipes: the ones you tick with the Blizzard "Track recipe" box in the profession window (right-click a recipe line in the list to untick it). A profession without a chosen recipe shows one grey suggestion, the best recipe for your character (gear upgrade first, then the best consumable, otherwise a recipe that still gives skill points); a click puts it on the list. Shift + right-click in "Useful now" works as well. Mouse wheel on a recipe line changes the amount.
- The list can be moved (title bar) and resized (corner). Click a profession name to fold it in, the box in front of it takes it off the list. Hidden in combat unless switched on.
- New: settings window (/fk config, right-click the FK button or the minimap button, Esc > Options > AddOns) with tooltips on every switch: open with the profession window, FK button, minimap button, gathering list options, professions on the list, trainer reminder at the skill cap, note in item tooltips, how far "Soon" looks ahead.
- New: minimap button. Left-click shows or hides the gathering list, right-click opens the settings, drag moves it.
- New: info window explaining the list and the buttons.
- Texts of the new parts in English and German.
- New files: restart the game once (a /reload is not enough).

## Version 0.3.0

- New: "Learn next" tab. For each of your professions it shows the trainer recipes you can learn now, the ones coming in the next 25 skill points, and the ones that need the next rank. The number on the right is the skill needed.
- Point at a recipe for the cost, the skill-up colours, the trainers that teach it (your zone and the capital cities first, with map coordinates) and whether the item makes your character stronger.
- Next rank (Journeyman, Expert, Artisan): skill and level needed and where to train it. Expert Cooking and First Aid come from a book, Artisan from a quest.
- At a trainer Fieldkit remembers what that trainer really teaches (skill, cost) and uses it instead of the bundled data. Values marked "~" are estimates until then.
- Trainer data from ForeverDB.net (https://foreverdb.net), see TrainerData.lua. A new file: restart the game once (a /reload is not enough).

## Version 0.2.4

- Click a recipe line to open that recipe in the Blizzard profession window.
- Shift+click a recipe line to put the item link into the chat.

## Version 0.2.3

- Food rating recognises every buff in the tooltip: stats (English and German) and experience bonus, not only "Well Fed".
- `/fk food` shows how Fieldkit reads each food; `/fk foodraw` also prints the tooltip text.

## Version 0.2.2

- Food, potions and bandages are compared with each other. The best one you can make stays green, weaker ones get a yellow number.
- Tooltip shows the effect (health, mana, Well Fed) and names the better recipe.

## Version 0.2.1

- The number is now counted by Fieldkit itself from the reagents in your bags, so it is always the real amount you can make right now.
- Tooltip lists each reagent with "in bags / needed".

## Version 0.2.0

- Useful now: each recipe shows how many you can make from your bags. Green number = makes you stronger right now, red = no bonus right now.
- Tooltip on each recipe line: the item plus what it changes compared with what you wear (stat by stat), or why it does not help.
- Simple stat weights per class (paladin tuned for tanking). Gear checks armor type, weapon type, shields and level.
- Counts update when your bags change.

## Version 0.1.7

- Profession icons removed from the Fieldkit window. The tabs of the Blizzard profession window already switch Fieldkit to the matching profession.

## Version 0.1.6

- Docks to the right of the tabs on the right side of the profession window (measured automatically).
- `/fk x <pixels>` fine-tunes the distance.

## Version 0.1.5

- Clicking a profession icon opens that profession and shows only its recipes under "Useful now". The selected icon is marked.
- Fieldkit follows the profession that is open in the Blizzard window.

## Version 0.1.4

- Fix: every profession showed all recipes. Each recipe is now sorted to its own profession. Old mixed lists are cleared once.

## Version 0.1.3

- Window now docks exactly at the top right corner of the profession window (no overlap).
- Campfire (Lagerfeuer) only appears under Cooking, not under every profession.

## Version 0.1.2

- Window background is now fully opaque.

## Version 0.1.1

- Fix: load error "unknown event TRADE_SKILL_UPDATE" on Forever. Events are now registered safely.
- Recipe scan also works with the newer profession interface (C_TradeSkillUI).
- `/fk api` shows more details.

## Version 0.1.0

- Overview: professions, skill, gathering marker, trainer reminder at the skill cap
- Recipes are read whenever a profession window opens and saved per character
- Useful now: all known recipes with skill-up colour and how many you can make
- Learn next: placeholder
- FK button on the profession window to show or hide Fieldkit
- Hidden in combat

## Data

The data is in NexusDB. Trainer recipes, ranks, trainer locations and vendors: Data from ForeverDB.net (https://foreverdb.net).
Forges, anvils and cooking fires: Classic positions from the CMaNGOS Classic DB (https://github.com/cmangos/classic-db, GPL-3.0), plus the ones you use in the game.
Animals, herbs, ore and what enemies drop: Classic places from the CMaNGOS Classic DB (GPL-3.0) in NexusDB, plus everything you find yourself. Herb and ore spots come from GatherMate2 and GatherMate2_Data instead if you have them installed.

## License

GPL-3.0-or-later. Author: Andreaswagner-ux.
