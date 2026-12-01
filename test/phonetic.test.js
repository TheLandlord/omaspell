// node --test test/
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm")
const dir = path.join(__dirname, "..")
const P = vm.createContext({ Array, JSON, String, Number, Object })
vm.runInContext(fs.readFileSync(path.join(dir, "Phonetic.js"), "utf8").replace(/^\.pragma.*$/m, ""), P)
const load = id => P.parse(fs.readFileSync(path.join(dir, "alphabets", id + ".json"), "utf8"))
const en = load("en"), es = load("es"), esNato = load("es-nato")
const says = (a, t) => P.spell(a, t).map(w => w.map(c => [c.word, ...c.notes].filter(Boolean).join(" ")).join("|")).join(" / ")

test("every listed alphabet loads, with its id, uppercase letters and ten digits", () => {
  for (const id of P.alphabetIds) {
    const a = load(id)
    assert.equal(a.id, id)
    assert.ok(Object.keys(a.letters).length > 0, id)
    for (const [l, w] of Object.entries(a.letters)) {
      assert.equal(Array.from(l).length, 1, id + " " + l)
      assert.equal(l, l.toUpperCase(), id + " " + l)
      assert.ok(w, id + " " + l)
    }
    assert.equal(a.digits.length, 10)
  }
})
test("the NATO alphabets have exactly the 26 NATO code words, and only they claim it", () => {
  const nato = "Alfa Bravo Charlie Delta Echo Foxtrot Golf Hotel India Juliett Kilo Lima Mike November Oscar Papa Quebec Romeo Sierra Tango Uniform Victor Whiskey X-ray Yankee Zulu".split(" ")
  const claims = P.alphabetIds.filter(id => load(id).standard === "nato")
  assert.deepEqual([...claims], ["en", "es-nato"])
  for (const a of [en, esNato]) {
    assert.equal(Object.keys(a.letters).join(""), "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    assert.deepEqual(Object.values(a.letters), nato)
  }
})
test("Spanish NATO has no Ñ of its own, and keeps Spanish digits, symbols and accents", () => {
  assert.equal(says(esNato, "ñé2@"), "November con tilde|Echo con acento|Dos|Arroba")
  for (const f of ["digits", "symbols", "marks"]) assert.deepEqual(esNato[f], es[f])
})
test("Spanish Latino has Ñ after N, and words that start with their letter but for X", () => {
  assert.equal(Object.keys(es.letters).join(""), "ABCDEFGHIJKLMNÑOPQRSTUVWXYZ")
  for (const [l, w] of Object.entries(es.letters)) if (l !== "X") assert.equal(l === "Ñ" ? w[0] : w.normalize("NFD")[0], l)
})
test("every translation has the same strings", () => {
  const keys = f => Object.keys(JSON.parse(fs.readFileSync(path.join(dir, "i18n", f), "utf8"))).sort()
  for (const f of fs.readdirSync(path.join(dir, "i18n"))) assert.deepEqual(keys(f), keys("en.json"))
})
test("same word, each language", () => {
  assert.equal(says(en, "omar"), "Oscar|Mike|Alfa|Romeo")
  assert.equal(says(es, "omar"), "Óscar|Mamá|Ana|Roberto")
})
test("words are kept apart and whitespace is dropped", () => assert.equal(says(en, "  ab  c "), "Alfa|Bravo / Charlie"))
test("digits and symbols", () => {
  assert.equal(says(en, "a1@b.c"), "Alfa|One|At|Bravo|Dot|Charlie")
  assert.equal(says(es, "0_@"), "Cero|Guion bajo|Arroba")
})
test("accents, composed or decomposed", () => {
  assert.equal(says(es, "ñ"), "Ñoño")
  assert.equal(says(es, "ñ"), "Ñoño")
  assert.equal(says(es, "áü"), "Ana con acento|Uva con diéresis")
  assert.equal(says(en, "ñé"), "November|Echo")
})
test("unknown characters show on their own", () => {
  assert.deepEqual(JSON.parse(JSON.stringify(P.spell(en, "日😀ß"))),
    [[["日", "symbol"], ["😀", "symbol"], ["ß", "lower"]].map(([symbol, kind]) => ({ symbol, word: "", notes: [], kind }))])
})
test("nothing typed spells nothing; the reference is the alphabet", () => {
  assert.equal(P.spell(en, "  ").length, 0)
  assert.equal(P.reference(en)[0].length, 26)
  assert.equal(P.reference(es)[0].length, 27)
})
test("letters show as typed", () => {
  assert.equal(P.spell(en, "aB3ñ")[0].map(c => c.symbol).join(""), "aB3ñ")
})
test("every capital is read out, wherever it is in the word, and nothing else is", () => {
  assert.equal(says(en, "Omar"), "Oscar capital|Mike|Alfa|Romeo")
  assert.equal(says(en, "aB3"), "Alfa|Bravo capital|Three")
  assert.equal(says(en, "J AB"), "Juliett capital / Alfa capital|Bravo capital")
  assert.equal(says(es, "Ñá"), "Ñoño mayúscula|Ana con acento")
  assert.equal(says(es, "aÁ"), "Ana|Ana mayúscula con acento")
  assert.equal(says(esNato, "Ñ"), "November mayúscula con tilde")
  assert.ok(!says(en, "omar 3@.").includes("capital"))
})
test("the alphabet itself carries no capital notes", () => {
  for (const id of P.alphabetIds) assert.ok(P.reference(load(id))[0].every(c => c.notes.length === 0), id)
})
test("the highlight steps through the characters and off either end", () => {
  assert.deepEqual([P.step(-1, 3, 1), P.step(0, 3, 1), P.step(2, 3, 1)], [0, 1, -1])
  assert.deepEqual([P.step(-1, 3, -1), P.step(2, 3, -1), P.step(0, 3, -1)], [2, 1, -1])
  assert.equal(P.step(-1, 0, 1), -1)
})
test("the highlight survives edits after it, and no others", () => {
  const keep = (a, b, i) => P.keepPlace(P.characters(a), P.characters(b), i)
  assert.equal(keep("omar", "omar f", 2), 2)
  assert.equal(keep("om ar", "omar", 2), 2)
  assert.equal(keep("omar", "mar", 2), -1)
  assert.equal(keep("omar", "om", 2), -1)
  assert.equal(keep("omar", "omax", -1), -1)
})
test("highlight counting matches the tiles", () => {
  for (const t of [" ab  c ", "n\u0303 😀x", "José a!"]) assert.deepEqual([...P.characters(t)], [...P.spell(en, t).flat().map(c => c.symbol)])
})
test("short words share a row, and a long one gets its own", () => {
  // Tiles 10 wide, 2 apart, 6 between words, 7 to a row with two word gaps.
  const rows = t => P.pack(P.spell(en, t), 90, 10, 2, 6).map(r => r.map(w => w.characters.map(c => c.symbol).join("") + w.offset).join(" "))
  assert.deepEqual([...rows("J R Smith")], ["J0 R1 Smith2"])
  assert.deepEqual([...rows("abcd efgh i")], ["abcd0", "efgh4 i8"])
  assert.deepEqual([...rows("a bcdefghijk l")], ["a0", "bcdefghijk1", "l11"])
  assert.equal(rows("").length, 0)
})
// Over whatever alphabets are listed, so adding one does not break it.
test("the next alphabet goes round", () => {
  const ids = [...P.alphabetIds], all = ids.map(load)
  ids.forEach((id, i) => assert.equal(P.nextId(all, id), ids[(i + 1) % ids.length], id))
  assert.equal(P.nextId(all, "unknown"), "unknown")
})
test("bad alphabet data is refused", () => { assert.equal(P.parse("{"), null); assert.equal(P.parse("{}"), null) })
test("each character has a kind, for its color", () => {
  const kinds = t => P.spell(es, t).flat().map(c => c.kind).join(" ")
  assert.equal(kinds("aB3@ñÁ_"), "lower upper digit symbol lower upper symbol")
  assert.ok(P.reference(es)[0].every(c => c.kind === "upper"))
})
test("the text is colored in runs of one kind, at text field positions", () => {
  const runs = t => P.runs(t).map(r => r.start + ":" + r.text + ":" + r.kind).join(" ")
  assert.equal(runs("Omar 42!"), "0:O:upper 1:mar:lower 4: :space 5:42:digit 7:!:symbol")
  assert.equal(runs("A\u0301b"), "0:A\u0301:upper 2:b:lower")
  assert.equal(runs("😀a"), "0:😀:symbol 2:a:lower")
  assert.equal(P.runs("").length, 0)
})
test("color settings take a hex color or a theme color name", () => {
  const palette = P.parsePalette('accent = "#e31b23"\nyellow = "#E8A04A" # warm\nbad = "red"\n[x]\n  cyan="#7aa0b8"')
  assert.deepEqual({ ...palette }, { accent: "#e31b23", yellow: "#E8A04A", cyan: "#7aa0b8" })
  assert.equal(P.resolveColor("#abc", palette, "F"), "#abc")
  assert.equal(P.resolveColor(" #11223344 ", palette, "F"), "#11223344")
  assert.equal(P.resolveColor("Yellow", palette, "F"), "#E8A04A")
  for (const v of ["", null, undefined, "#12", "purple", "toString", "__proto__"]) assert.equal(P.resolveColor(v, palette, "F"), "F", String(v))
})
