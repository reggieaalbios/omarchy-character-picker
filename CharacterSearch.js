function normalize(text) {
  return text.toLowerCase().trim().replace(/\s+/g, " ")
}

function parseCatalog(raw) {
  var data = JSON.parse(raw)
  var byGlyph = Object.create(null)
  var entries = data.characters.map(function(row) {
    var entry = {
      glyph: row[0],
      name: row[1],
      aliases: row[2] ? row[2].split("|") : []
    }
    byGlyph[entry.glyph] = entry
    return entry
  })
  return { entries: entries, byGlyph: byGlyph, featured: data.featured }
}

function parseRecents(raw, limit) {
  try {
    var values = JSON.parse(raw)
    if (!Array.isArray(values)) return []
    return Array.from(new Set(values.filter(function(glyph) {
      return typeof glyph === "string" && Array.from(glyph).length === 1
    }))).slice(0, limit)
  } catch (_) {
    return []
  }
}

function search(catalog, recents, query) {
  if (!catalog) return []
  var raw = query.trim()
  if (!raw) {
    var pinned = new Set(recents.concat(catalog.featured))
    return Array.from(pinned)
      .map(function(glyph) { return catalog.byGlyph[glyph] })
      .filter(Boolean)
      .concat(catalog.entries.filter(function(entry) { return !pinned.has(entry.glyph) }))
  }

  var code = /^(?:u\+|0x)([0-9a-f]{1,6})$/i.exec(raw)
  if (code) {
    var point = parseInt(code[1], 16)
    var glyph = point <= 0x10ffff ? String.fromCodePoint(point) : ""
    return catalog.byGlyph[glyph] ? [catalog.byGlyph[glyph]] : []
  }

  var needle = normalize(raw)
  var terms = needle.split(" ")
  var exact = []
  var prefix = []
  var partial = []

  for (var entry of catalog.entries) {
    if (entry.glyph === raw || entry.name === needle || entry.aliases.includes(needle)) {
      exact.push(entry)
      continue
    }

    var labels = [entry.name].concat(entry.aliases)
    if (labels.some(function(label) { return label.startsWith(needle) })) {
      prefix.push(entry)
    } else if (terms.every(function(term) {
      return labels.some(function(label) { return label.includes(term) })
    })) {
      partial.push(entry)
    }
  }

  return exact.concat(prefix, partial)
}

if (typeof module !== "undefined") {
  module.exports = { parseCatalog, parseRecents, search }
}
