.pragma library

// Alphabets on offer, in dropdown order. To add one: drop <id>.json into
// alphabets/ and add its id here.
var alphabetIds = ["en", "es-nato", "es"]

function parse(raw) {
  try {
    var a = JSON.parse(raw)
    return a && a.id && a.name && a.letters ? a : null
  } catch (e) {
    return null
  }
}

function find(alphabets, id) {
  for (var i = 0; i < alphabets.length; i++) if (alphabets[i].id === id) return alphabets[i]
  return null
}

// Own keys only: a typed character must never reach Object.prototype.
function lookup(map, key) {
  return map && Object.prototype.hasOwnProperty.call(map, key) ? String(map[key]) : ""
}

function isUpper(ch) { return ch !== ch.toLowerCase() && ch === ch.toUpperCase() }
function isLower(ch) { return ch !== ch.toUpperCase() && ch === ch.toLowerCase() }

// What a character is, for its color: "upper", "lower", "digit", "space" or
// "symbol". Accented letters count as letters.
function kind(ch) {
  if (/^[0-9]$/.test(ch)) return "digit"
  if (/^\s$/.test(ch)) return "space"
  if (isUpper(ch)) return "upper"
  if (isLower(ch)) return "lower"
  return "symbol"
}

// Combining accents, which belong to the character before them.
function isMark(ch) { return /^[̀-ͯ]$/.test(ch) }

// Text as typed -> runs of one kind, { start, text, kind }, start counted in
// UTF-16 units as the text field counts cursor positions.
function runs(text) {
  var out = [], start = 0
  Array.from(String(text || "")).forEach(function(ch) {
    var last = out[out.length - 1]
    var k = last && isMark(ch) ? last.kind : kind(ch)
    if (last && last.kind === k) last.text += ch
    else out.push({ start: start, text: ch, kind: k })
    start += ch.length
  })
  return out
}

// A theme's colors.toml -> { name: "#rrggbb" }.
function parsePalette(raw) {
  var palette = {}
  String(raw || "").split("\n").forEach(function(line) {
    var m = line.match(/^\s*([A-Za-z0-9_]+)\s*=\s*["']?(#[0-9A-Fa-f]{6})\b/)
    if (m) palette[m[1].toLowerCase()] = m[2]
  })
  return palette
}

// A color setting -> a color: "#hex" as is, or a theme color by name ("yellow").
// Empty or unknown gives the fallback.
function resolveColor(value, palette, fallback) {
  var v = String(value || "").trim()
  if (/^#([0-9A-Fa-f]{3}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test(v)) return v
  var named = lookup(palette, v.toLowerCase())
  return named || fallback
}

// One character -> { symbol, word, notes, kind }, the symbol as typed. An empty word
// means the alphabet has no name for it, and the character is shown on its own.
function spellCharacter(alphabet, ch) {
  var upper = ch.toUpperCase()
  if (upper.length !== ch.length) upper = ch

  if (/^[0-9]$/.test(ch)) return { symbol: ch, word: (alphabet.digits || [])[Number(ch)] || "", notes: [], kind: "digit" }

  var notes = alphabet.capital && isUpper(ch) ? [String(alphabet.capital)] : []
  var word = lookup(alphabet.letters, upper) || lookup(alphabet.symbols, ch)
  if (word) return { symbol: ch, word: word, notes: notes, kind: kind(ch) }

  // Accented: the base letter's word, plus the accent where it has a name.
  var parts = upper.normalize("NFD")
  var base = lookup(alphabet.letters, parts.charAt(0))
  if (parts.length > 1 && base) {
    for (var i = 1; i < parts.length; i++) {
      var note = lookup(alphabet.marks, parts.charAt(i))
      if (note) notes.push(note)
    }
    return { symbol: ch, word: base, notes: notes, kind: kind(ch) }
  }
  return { symbol: ch, word: "", notes: notes, kind: kind(ch) }
}

// Text -> list of words, each a list of spelled characters.
function spell(alphabet, text) {
  if (!alphabet) return []
  var words = String(text || "").normalize("NFC").split(/\s+/)
  var out = []
  for (var i = 0; i < words.length; i++) {
    if (words[i] === "") continue
    out.push(Array.from(words[i]).map(function(ch) { return spellCharacter(alphabet, ch) }))
  }
  return out
}

// Packs spelled words into rows of { characters, offset }, offset being how many
// characters come before the word. Words share a row while they fit; one wider
// than a row gets its own, to wrap in.
function pack(words, width, tileWidth, gap, wordGap) {
  var rows = [], room = 0, offset = 0
  for (var i = 0; i < words.length; i++) {
    var needs = words[i].length * (tileWidth + gap) - gap
    if (rows.length === 0 || wordGap + needs > room) {
      rows.push([])
      room = width - needs
    } else {
      room -= wordGap + needs
    }
    rows[rows.length - 1].push({ characters: words[i], offset: offset })
    offset += words[i].length
  }
  return rows
}

// The characters spell() makes tiles of, across all words.
function characters(text) {
  return Array.from(String(text || "").normalize("NFC").replace(/\s+/g, ""))
}

// Where the follow-along highlight belongs after an edit: it stays while
// everything up to it is unchanged, and is dropped (-1) otherwise.
function keepPlace(before, after, index) {
  if (index < 0 || index >= after.length) return -1
  for (var i = 0; i <= index; i++) if (before[i] !== after[i]) return -1
  return index
}

// One step along, from -1 (nothing highlighted) through the characters and
// back to -1 past either end.
function step(index, count, delta) {
  if (count === 0) return -1
  if (index < 0) return delta > 0 ? 0 : count - 1
  var next = index + delta
  return next >= 0 && next < count ? next : -1
}

// The alphabet after this one, round to the first.
function nextId(alphabets, id) {
  for (var i = 0; i < alphabets.length; i++)
    if (alphabets[i].id === id) return alphabets[(i + 1) % alphabets.length].id
  return id
}

// The whole alphabet, in the shape spell() returns.
function reference(alphabet) {
  if (!alphabet) return []
  return [Object.keys(alphabet.letters).map(function(letter) {
    return { symbol: letter, word: String(alphabet.letters[letter]), notes: [], kind: "upper" }
  })]
}
