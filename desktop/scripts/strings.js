// Reads the macOS app's translations, so every platform shares one table.
// Run `npm run strings` after changing Localization.swift or Translations.swift.
import { readFileSync, writeFileSync } from 'node:fs'
import { fileURLToPath, pathToFileURL } from 'node:url'

const core = new URL('../../Sources/MotionWallCore/', import.meta.url)
export const output = new URL('../src/shared/strings.json', import.meta.url)

function rows(file, languages) {
  const text = readFileSync(new URL(file, core), 'utf8')
  const string = '"(?:[^"\\\\]|\\\\.)*"'
  const row = new RegExp(`^\\s+\\.(\\w+): \\((${string}(?:,\\s*${string}){${languages.length - 1}})\\),$`, 'gm')
  return [...text.matchAll(row)].map(([, key, values]) =>
    [key, Object.fromEntries(values.match(new RegExp(string, 'g')).map((v, i) => [languages[i], JSON.parse(v)]))])
}

export function build() {
  const table = Object.fromEntries(rows('Localization.swift', ['zh-Hant', 'en']))
  const more = rows('Translations.swift', ['zh-Hans', 'ja', 'ko', 'ms', 'id', 'vi', 'th'])
  if (!more.length || more.length !== Object.keys(table).length) throw new Error('The Swift tables could not be read.')
  for (const [key, row] of more) Object.assign(table[key], row)
  return JSON.stringify(table, null, 1) + '\n'
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  writeFileSync(output, build())
  console.log('Wrote', fileURLToPath(output))
}
