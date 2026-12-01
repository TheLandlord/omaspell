# Ideas

Features considered after 0.3.1 and put off until the plugin has seen some use.
None is started.

## Features, most useful first

1. **Reverse mode**, for when someone spells to you. Type the words heard
   (`oscar mike alfa romeo`) and read off the word (OMAR), using the same
   alphabet files.
   - Behind a key, such as Ctrl+R, rather than guessed: a word like "mike" may
     be meant as a word.
   - A word not in the alphabet, or fitting several letters, needs an answer.
2. **Email domains as one tile.** After an `@`, a well-known domain such as
   `gmail.com` becomes a single tile ("gmail punto com"). Clicking it spells it
   out.
3. **Saved phrases.** Pin a name, email or address, and spell it with one click
   while the field is empty. Cap at about six.
   - Stored unencrypted in `shell.json`, so never for passwords. It would be the
     one exception to "what you type is never saved".
4. **Your own words.** Replace a code word from inside the panel, kept in
   `shell.json` so that plugin updates do not overwrite it.
5. **More alphabets**, such as French, German or Portuguese, taken from published
   sources. Only those that would be used.
6. **Bigger tiles.** A size setting, for reading from a distance.

## Considered, and not recommended

- **Copy as text** ("Oscar, Mike, Alfa, Romeo"). The plugin is for speaking, and
  the text would stay in the clipboard history.
- **Pronunciation hints** on the NATO tiles. They add text to every tile for
  words that are mostly familiar.

## Before sharing the plugin

- [x] Add a screenshot to the README.
- [ ] Test a clean install with `omarchy plugin add`. It has only been run from a
      linked working copy, so the README's install steps are untested.
- [x] Point the README's install address at a public repository.
