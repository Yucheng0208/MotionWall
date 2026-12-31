import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import { build, output } from '../scripts/strings.js'
import * as core from '../src/shared/core.js'
import { findSchedule, parseSchedule, scheduledIndex, sunPosition } from '../src/shared/heic.js'
import { languages, own, resolveLanguage, text } from '../src/shared/i18n.js'

test('strings are complete and match the macOS app', () => {
  assert.equal(readFileSync(output, 'utf8'), build(), 'run `npm run strings`')
  const all = { ...JSON.parse(build()), ...own }
  for (const [key, row] of Object.entries(all)) for (const [code] of languages) assert.ok(row[code], `${key} ${code}`)
  assert.equal(text('tagline', 'en', 'Windows'), 'Dynamic wallpapers for Windows')
})

test('every text the pages use exists, and none talks about a Mac', () => {
  const source = ['app.js', 'collage.js'].map(f => readFileSync(new URL(`../src/ui/${f}`, import.meta.url), 'utf8')).join('')
    + readFileSync(new URL('../src/main/main.js', import.meta.url), 'utf8')
  const keys = new Set([...source.matchAll(/\bt\('(\w+)'\)/g)].map(m => m[1]))
  assert.ok(keys.size > 60)
  for (const key of keys) for (const [code] of languages) {
    assert.notEqual(text(key, code, 'Linux'), key, key)
    assert.doesNotMatch(text(key, code, 'Linux'), /Mac|Apple|Aerial|Command/, `${key} ${code}`)
  }
})

test('language follows the system, and unsupported systems get English', () => {
  for (const [code, expected] of [['zh-TW', 'zh-Hant'], ['zh-Hant-HK', 'zh-Hant'], ['zh-CN', 'zh-Hans'], ['zh_HK.UTF-8', 'zh-Hant'], ['ja-JP', 'ja'],
    ['ko', 'ko'], ['ms-MY', 'ms'], ['id-ID', 'id'], ['in', 'id'], ['vi-VN', 'vi'], ['th-TH', 'th'], ['en-GB', 'en'], ['fr-FR', 'en'], ['hi-IN', 'en']]) {
    assert.equal(resolveLanguage('system', [code, 'ja-JP']), expected, code)
  }
  assert.equal(resolveLanguage('system', []), 'en')
  assert.equal(resolveLanguage('ko', ['ja']), 'ko')
})

test('scaling', () => {
  assert.deepEqual(core.contentRect([1920, 1080], [1080, 1920], 'fit'), { x: 0, y: 656.25, width: 1080, height: 607.5 })
  const fill = core.contentRect([500, 900], [3840, 2160], 'fill')
  assert.ok(fill.width >= 3840 && fill.height >= 2160)
  assert.equal(core.contentRect([10, 10], [100, 50], 'center').x, 45)
  assert.deepEqual(core.encodeSize([5120, 2880]), [2560, 1440])
})

test('collage geometry and templates', () => {
  for (let count = 1; count < 10; count++) for (const aspect of [0.56, 1.6, 3.5]) {
    const rows = core.autoRows(count, aspect)
    assert.equal(rows.reduce((a, b) => a + b), count)
    for (const r of core.grid(rows, 0.02)) assert.ok(r.width > 0 && r.x + r.width <= 1.0001 && r.y + r.height <= 1.0001)
  }
  assert.deepEqual(core.clampCell({ x: 2, y: -1, width: 0, height: 5 }), { x: 0.95, y: 0, width: 0.05, height: 1 })
  const slots = core.templateSlots('spotlight'), order = slots.map(s => s.id)
  const cells = [core.newCell({ kind: 'image' }, slots[1])]
  assert.equal(core.insertionIndex(order[0], order, cells), 0)
})

test('covered displays', () => {
  const area = { x: 0, y: 0, width: 1920, height: 1040 }
  assert.ok(!core.isCovered(area, []))
  assert.ok(core.isCovered(area, [{ x: -8, y: -8, width: 1936, height: 1056 }]))
  assert.ok(core.isCovered(area, [{ x: 0, y: 0, width: 960, height: 1040 }, { x: 960, y: 0, width: 960, height: 1040 }]))
  assert.ok(!core.isCovered(area, [{ x: 0, y: 0, width: 960, height: 1040 }, { x: 960, y: 0, width: 960, height: 900 }]))
})

test('power policy', () => {
  const { power } = core.defaultState()
  assert.equal(core.decide({}, false, power), 'play')
  assert.equal(core.decide({}, true, power), 'pause')
  assert.equal(core.decide({ batteryPercent: 10 }, false, power), 'play')
  assert.equal(core.decide({ batteryPercent: 10, onBattery: true }, false, power), 'powerSave')
  assert.equal(core.decide({ batteryPercent: 80, onBattery: true }, false, power), 'play')
  assert.equal(core.decide({ lowPowerMode: true }, true, power), 'powerSave')
  assert.equal(core.decide({ inactive: true }, false, power), 'pause')
})

test('state', () => {
  const state = core.defaultState()
  const one = core.mediaWallpaper('one', { kind: 'video', fileName: 'a.mp4' }), two = core.collageWallpaper('two')
  one.powerStill = { type: 'photo', photo: { kind: 'image', fileName: 'p.jpg' } }
  state.wallpapers = [one, two]
  state.defaultWallpaper = one.id
  state.perDisplay = { D1: two.id }
  assert.equal(core.wallpaperFor(state, 'D1'), two)
  core.removeWallpaper(state, two.id)
  assert.equal(core.wallpaperFor(state, 'D1'), one)
  assert.deepEqual([...core.referencedFiles(state)], ['a.mp4', 'p.jpg'])
  assert.deepEqual(core.readState(JSON.parse(JSON.stringify(state))), state)
  assert.equal(core.readState({ wallpapers: [], power: { saveOnBattery: true } }).power.batteryThreshold, 20)
  assert.throws(() => core.readState([]))
  assert.throws(() => core.readState({ wallpapers: [{}] }))
})

test('web addresses', () => {
  assert.equal(core.parseAddress(' example.com/a?b=1 '), 'https://example.com/a?b=1')
  assert.equal(core.parseAddress('localhost:3000'), 'https://localhost:3000/')
  for (const bad of ['', '  ', 'two words', 'javascript://x', 'file:///etc/hosts', 'https://']) assert.equal(core.parseAddress(bad), null, bad)
  assert.equal(core.addressTitle('file:///a/My%20Page.HTML'), 'My Page')
})

test('HEIC schedules', () => {
  // Made with Python's plistlib.
  const solar = 'YnBsaXN0MDDRAQJSc2mjAwoO0wQFBgcICVFhUWlReiNAVUAAAAAAABAAI0BmgAAAAAAA0wQFBgsMDSPAUYAAAAAAABABIwAAAAAAAAAA0wQFBg8QESNAFAAAAAAAABACI0BWgAAAAAAACAsOEhkbHR8oKjM6Q0VOVV5gAAAAAAAAAQEAAAAAAAAAEgAAAAAAAAAAAAAAAAAAAGk='
  const schedule = findSchedule(`junk <rdf apple_desktop:solar="${solar}" />`)
  assert.equal(schedule?.items.length, 3)
  const at = hour => new Date(Date.UTC(2026, 2, 20, hour))
  assert.deepEqual([12, 0, 6].map(h => scheduledIndex(schedule, at(h), { latitude: 0, longitude: 0 }, false)), [0, 1, 2])
  const xml = btoa('<plist><dict><key>ti</key><array><dict><key>i</key><integer>1</integer><key>t</key><real>0.5</real></dict><dict><key>i</key><integer>0</integer><key>t</key><real>0.25</real></dict></array></dict></plist>')
  const time = parseSchedule('h24', xml)
  assert.deepEqual([1, 7, 13].map(h => scheduledIndex(time, new Date(2026, 1, 1, h), {}, false)), [1, 0, 1])
  assert.equal(scheduledIndex(parseSchedule('apr', btoa('<dict><key>l</key><integer>0</integer><key>d</key><integer>1</integer></dict>')), new Date(), {}, true), 1)
  assert.equal(parseSchedule('solar', 'not a plist'), null)
  assert.ok(Math.abs(sunPosition(new Date('2026-06-21T03:56:00Z'), 25.03, 121.56).altitude - 88.4) < 1)
})

test('updates', () => {
  for (const [a, b, expected] of [['0.3.0', '0.2.1', true], ['0.10', '0.9.9', true], ['1.0', '1', false], ['0.2.1', '0.2.1', false], ['0.2', '0.2.1', false], ['1.0-beta', '0.2', false]]) {
    assert.equal(core.isNewer(a, b), expected, `${a} ${b}`)
  }
  const url = 'https://github.com/Yucheng0208/MotionWall/releases/download/v1/a.deb', sha = 'a'.repeat(64)
  const file = (...asset) => core.releaseFile({ assets: [Object.fromEntries(['name', 'browser_download_url', 'digest'].map((k, i) => [k, asset[i]]))] }, 'a.deb')
  assert.deepEqual(file('a.deb', url, 'sha256:' + sha), { url, sha256: sha })
  for (const bad of [['b.deb', url, 'sha256:' + sha], ['a.deb', url, null], ['a.deb', 'https://example.com/a.deb', 'sha256:' + sha]]) assert.equal(file(...bad), null)
  assert.equal(core.releaseFile({}, 'a.deb'), null)
})

test('all platforms have the same version', () => {
  const read = file => readFileSync(new URL(file, import.meta.url), 'utf8')
  assert.equal(JSON.parse(read('../package.json')).version, /CFBundleShortVersionString<\/key><string>([^<]+)/.exec(read('../../Scripts/build-app.sh'))[1])
})
