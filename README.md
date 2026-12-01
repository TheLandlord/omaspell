![Omaspell: Oscar, Mike, Alfa, Sierra, Papa, Echo, Lima, Lima](docs/banner.svg)

**Omaspell** is an [Omarchy](https://omarchy.org/) bar plugin for spelling words
over the phone. Type a word and read it out, letter by letter, in a phonetic
alphabet.

![Typing Ada.Lovelace1815 into the panel: each character becomes a NATO code word tile, capitals, lowercase letters, numbers and symbols in their own colors, then Enter highlights one tile after another](docs/demo.gif)

Built and tested on Omarchy 4.5.0.

## Features

- Hides with the other indicators left of the clock until you hover there.
- Shows the whole alphabet until you type, then one tile per character.
  Short words share a row, and words of 8 or more characters are numbered.
- Three alphabets, one at a time, picked from a dropdown: English (NATO),
  Español (OTAN) and Español (Latino).
- One favorite language, which the panel always opens on.
- Enter highlights one character after another, to keep your place as you read.
- Digits and common symbols, for emails and confirmation codes.
- Spanish accents: á reads as "Ana, con acento".
- Capitals, lowercase and numbers in their own colors, in the text and on the
  tiles, with a legend. The colors follow the theme, or can be set.
- What you type is never saved, and is cleared when the panel closes.

## Install

```bash
omarchy plugin add https://github.com/TheLandlord/omaspell.git
omarchy-shell shell rescanPlugins
omarchy plugin enable ofrancisco.omaspell --section centerBegin --index 0
```

To remove it, take it off the bar and delete it:

```bash
omarchy plugin disable ofrancisco.omaspell
omarchy plugin remove ofrancisco.omaspell
```

If you added the keyboard shortcut below, delete its line from
`~/.config/hypr/bindings.lua` too.

## Use

Move the pointer onto the bar, left of the clock, and click the **abc** icon
that appears. Or run:

```bash
omarchy-shell shell toggle ofrancisco.omaspell
```

| Key           | Action                                                     |
|---------------|------------------------------------------------------------|
| Enter         | In the text: highlight the next character, to follow along |
| Shift + Enter | In the text: highlight the previous character              |
| Ctrl + L      | Next alphabet                                              |
| Tab           | Move from the text to the dropdown and star                |
| Enter         | On the dropdown or star: open or press it                  |
| Esc           | Close the dropdown, or the panel                           |

Click a tile to highlight it, and again to clear it. Stepping past either end
clears it too.

Letters show as typed, and capitals are noted to read out: `Omar` is "Oscar
capital, Mike, Alfa, Romeo".

The star makes the current language the favorite, replacing the previous one.

### Colors

As you type, capitals, lowercase letters and numbers each get their own color,
in the text and on the tiles, so that O and 0 or l, I and 1 are told apart. A
legend under the text says which is which.

By default they follow the theme: capitals in its accent, lowercase in its text
color, numbers and symbols such as `@ . -` in its yellow. To change one, give a
hex color or the name of a color in the theme's `colors.toml`, such as `cyan` or
`bright_green`:

```bash
omarchy bar set ofrancisco.omaspell colorDigit cyan
omarchy bar set ofrancisco.omaspell colorUpper '#ff9f0a'
```

| Setting       | Colors                       | Default           |
|---------------|------------------------------|-------------------|
| `colorUpper`  | Capital letters, Á and Ñ too | Theme accent      |
| `colorLower`  | Lowercase letters            | Theme text        |
| `colorDigit`  | Numbers                      | Theme yellow      |
| `colorSymbol` | Symbols                      | Same as numbers   |

An empty value goes back to the default, as does a color that can't be read.
The change shows the next time the panel opens.

### Icon

The icon is hidden until the pointer is on the bar left of the clock. To keep it
showing, or if you put it in another part of the bar:

```bash
omarchy bar set ofrancisco.omaspell hideUntilHover false --json
```

### Keyboard shortcut

Add to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + CTRL + ALT + P", "Omaspell", { panel = "ofrancisco.omaspell" })
```

## Alphabets

| Dropdown         | File           | Letters                                          |
|------------------|----------------|--------------------------------------------------|
| English (NATO)   | `en.json`      | The 26 NATO code words                           |
| Español (OTAN)   | `es-nato.json` | The 26 NATO code words; Ñ reads as "November, con tilde" |
| Español (Latino) | `es.json`      | Everyday words for Latin America, plus Ñ (Ñoño)  |

The NATO alphabets follow NATO for letters. Digits and symbols are the plain
words of each language.

Español (Latino) is based on the list for Spanish-speaking and Latin American
customers by Denise Anne Alcaraz, published by
[Call Centre Helper](https://www.callcentrehelper.com/spanish-phonetic-alphabet-208627.htm).
Changes from it: Ñ is added, two spellings are corrected (Elefante, Equis),
Susan is Susana, and Coche and Uve doble, which vary by country, are Casa and
Washington.

## Add an alphabet

An alphabet is one JSON file. This adds French as an example.

1. Create `alphabets/fr.json`, most easily from a copy of `alphabets/en.json`:

   ```json
   {
     "id": "fr",
     "name": "Français",
     "letters": { "A": "Anatole", "B": "Berthe", "C": "Célestin" },
     "digits": ["Zéro", "Un", "Deux", "Trois", "Quatre", "Cinq", "Six", "Sept", "Huit", "Neuf"],
     "symbols": { "@": "Arobase", ".": "Point", "-": "Tiret" },
     "capital": "majuscule",
     "marks": { "\u0301": "accent aigu", "\u0300": "accent grave", "\u0327": "cédille" }
   }
   ```

   Continue `letters` through Z. Remove `"standard": "nato"` if you started from
   a copy and the words are not NATO's.

2. Add its id to the list in `Phonetic.js`. The order is the dropdown's:

   ```js
   var alphabetIds = ["en", "es-nato", "es", "fr"]
   ```

3. Check it and load it:

   ```bash
   node --test test/
   omarchy restart shell
   ```

4. Pick it from the dropdown, and press the star to make it the favorite.

| Field      | Required | Content                                                        |
|------------|----------|----------------------------------------------------------------|
| `id`       | Yes      | Same as the file name, without `.json`                         |
| `name`     | Yes      | Shown in the dropdown                                          |
| `letters`  | Yes      | Single uppercase letter to code word, in the order to display  |
| `digits`   | Yes      | Ten names, zero to nine                                        |
| `symbols`  | No       | Character to name; one without a name is shown on its own      |
| `marks`    | No       | Combining accent to its name; without one, an accented letter reads as its base letter |
| `capital`  | No       | What to call a capital letter; without it, capitals are not read out |
| `standard` | No       | `"nato"` if its letters are the NATO code words, which the footer says |

An accented letter that needs its own word, like Ñ, goes in `letters`. A file
that cannot be read is left out of the dropdown, with a warning in the shell log.

### Ask Claude to write one

Claude can write the file for most languages. The prompts below ask for each
country's own published spelling alphabet and for its source. Check the words
against that source before you rely on them.

| Language | Id   | Alphabet asked for                                            |
|----------|------|---------------------------------------------------------------|
| French   | `fr` | France's traditional spelling alphabet: Anatole, Berthe, Célestin… |
| German   | `de` | DIN 5009 of 2022: Aachen, Berlin, Chemnitz… For the older Anton, Berta, Cäsar…, name that instead |
| Italian  | `it` | The Italian city alphabet: Ancona, Bologna, Como…             |

#### With Claude Code

Run one of these in this folder. Claude Code writes the file, adds its id to
`Phonetic.js` and runs the tests. Then run `omarchy restart shell`.

```bash
claude "Add a French alphabet to this plugin, as the Add an alphabet section of README.md describes. Use France's traditional spelling alphabet (Anatole, Berthe, Célestin…) as published, not words you make up, and tell me your source. Give French names for the digits, for the symbols in alphabets/en.json, for a capital letter and for the accents French uses. Save it as alphabets/fr.json, add \"fr\" to alphabetIds in Phonetic.js, and run the tests."

claude "Add a German alphabet to this plugin, as the Add an alphabet section of README.md describes. Use DIN 5009 of 2022 (Aachen, Berlin, Chemnitz…) as published, not words you make up, and tell me your source. Give German names for the digits, for the symbols in alphabets/en.json, for a capital letter and for the accents German uses. Save it as alphabets/de.json, add \"de\" to alphabetIds in Phonetic.js, and run the tests."

claude "Add an Italian alphabet to this plugin, as the Add an alphabet section of README.md describes. Use the Italian city alphabet (Ancona, Bologna, Como…) as published, not words you make up, and tell me your source. Give Italian names for the digits, for the symbols in alphabets/en.json, for a capital letter and for the accents Italian uses. Save it as alphabets/it.json, add \"it\" to alphabetIds in Phonetic.js, and run the tests."
```

#### In any Claude chat

Paste this into a chat such as claude.ai, save the reply as
`alphabets/<id>.json`, and carry on from step 2 above. It is set for French. For
another language, change its first line:

- German: `Language: German. Alphabet: DIN 5009 of 2022 (Aachen, Berlin, Chemnitz…). File id: de.`
- Italian: `Language: Italian. Alphabet: the Italian city alphabet (Ancona, Bologna, Como…). File id: it.`

```text
Language: French. Alphabet: France's traditional spelling alphabet (Anatole, Berthe, Célestin…). File id: fr.

Write a phonetic alphabet file for that language, for a tool that spells words out loud letter by letter. Reply with the JSON only, then one line naming your source.

Use the alphabet named above as published, not words you make up. If it has no word for a letter, use the word most often used for it, and say so after the JSON.

The JSON has these keys:
- "id": the file id above.
- "name": the language's name in that language, as shown in a dropdown, like "Français".
- "letters": each uppercase letter A to Z to its word, in alphabetical order. Letters that alphabet gives a word of their own, like German Ä or Spanish Ñ, go here too, where that alphabet puts them.
- "digits": the names of 0 to 9 in that language, as a list of ten.
- "symbols": the names in that language of @ . - _ / \ : ; , # & + = * % $ € £ ! ? ' ’ " ( ) [ ] { } < > ~ | ^ `
- "capital": the word said after a capital letter, like "majuscule".
- "marks": each combining accent the language uses, written as a \u escape such as "́", to its spoken name, like "accent aigu". Leave out accents on letters that already have a word in "letters".
- "standard": "nato" only if the letters are exactly the NATO code words (Alfa, Bravo, Charlie…). Otherwise leave it out.

Capitalize each word as at the start of a sentence, like "Anatole" and "Arobase".
```

## Develop

```bash
node --test test/
omarchy plugin validate .
```

To run a working copy, link it in place of an installed one:

```bash
ln -s "$PWD" ~/.config/omarchy/plugins/ofrancisco.omaspell
omarchy-shell shell rescanPlugins
omarchy plugin enable ofrancisco.omaspell --section centerBegin --index 0
```

The shell does not watch linked folders, so run `omarchy restart shell` to see
a change.

The banner at the top is drawn by `docs/banner.py`. Change the word, tagline
or colors there, then run `python3 docs/banner.py` to write `docs/banner.svg`.

Features put off for later are in [IDEAS.md](IDEAS.md).

## License

[MIT](LICENSE)
