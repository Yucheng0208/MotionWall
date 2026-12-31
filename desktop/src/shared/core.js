// Rules shared by the main process and the pages. No Electron, Node or DOM here.
// Mirrors Sources/MotionWallCore.

export const scalings = ['fill', 'fit', 'stretch', 'center']
export const full = { x: 0, y: 0, width: 1, height: 1 }
export const minimumCellSide = 0.05

const finite = (value, fallback) => Number.isFinite(value) ? value : fallback
export const limit = (value, low, high) => Math.min(Math.max(value, low), high)

export const newID = () => globalThis.crypto.randomUUID()

// MARK: State

export function defaultState() {
  return {
    wallpapers: [],
    /** Used by every display without its own entry in `perDisplay`. */
    defaultWallpaper: null,
    perDisplay: {},
    power: { saveInLowPowerMode: true, saveOnBattery: false, saveBelowThreshold: true, batteryThreshold: 20, pauseWhenCovered: true },
    lockMode: 'off', lockWallpaper: null, lockFrame: 0,
    appearance: 'system', language: 'system',
    latitude: null, longitude: null,
  }
}

/** Fills in settings that an older version did not have. Throws when the file is not ours. */
export function readState(data) {
  const base = defaultState()
  if (!data || typeof data !== 'object' || !Array.isArray(data.wallpapers)) throw new Error('Not a settings file')
  for (const w of data.wallpapers) if (!w?.id || !sourceFiles(w).every(f => f?.kind)) throw new Error('Not a settings file')
  return { ...base, ...data, perDisplay: { ...data.perDisplay }, power: { ...base.power, ...data.power } }
}

export const mediaWallpaper = (name, file) =>
  ({ id: newID(), name, source: { type: 'media', file }, scaling: 'fill', powerStill: { type: 'current' } })
export const collageWallpaper = name =>
  ({ id: newID(), name, source: { type: 'collage', cells: [], background: '#000000' }, scaling: 'fill', powerStill: { type: 'current' } })

export const sourceFiles = w => w.source.type === 'media' ? [w.source.file] : w.source.cells.map(c => c.media)
export const webPage = w => w?.source.type === 'media' && w.source.file.kind === 'web' ? w.source.file : null
export const isSingleHEIC = w => w.source.type === 'media' && w.source.file.kind === 'dynamicHEIC'
export const category = w => w.source.type === 'collage' ? 'collage' : w.source.file.kind

export const findWallpaper = (state, id) => state.wallpapers.find(w => w.id === id) ?? null
export const wallpaperFor = (state, display) =>
  findWallpaper(state, state.perDisplay[display]) ?? findWallpaper(state, state.defaultWallpaper)

export function referencedFiles(state) {
  const files = state.wallpapers.flatMap(w => [...sourceFiles(w), ...(w.powerStill.type === 'photo' ? [w.powerStill.photo] : [])])
  return new Set(files.map(f => f.fileName).filter(Boolean))
}

/** These change the state they are given. */
export function removeWallpaper(state, id) {
  state.wallpapers = state.wallpapers.filter(w => w.id !== id)
  if (state.defaultWallpaper === id) state.defaultWallpaper = null
  for (const [display, chosen] of Object.entries(state.perDisplay)) if (chosen === id) delete state.perDisplay[display]
  if (state.lockWallpaper === id) state.lockWallpaper = null
}
export function setEverywhere(state, id) {
  state.defaultWallpaper = id
  state.perDisplay = {}
}

/** Where the sun-following HEICs think they are. */
export function coordinate(state, date = new Date()) {
  return { latitude: state.latitude ?? 25, longitude: state.longitude ?? limit(-date.getTimezoneOffset() / 4, -180, 180) }
}

// MARK: Geometry

/** Where `content` goes inside `container`; both are [width, height]. */
export function contentRect([cw, ch], [w, h], scaling) {
  if (!(cw > 0 && ch > 0 && w > 0 && h > 0)) return { x: 0, y: 0, width: w, height: h }
  let size = [w, h]
  if (scaling === 'center') size = [cw, ch]
  if (scaling === 'fill' || scaling === 'fit') {
    const s = (scaling === 'fill' ? Math.max : Math.min)(w / cw, h / ch)
    size = [cw * s, ch * s]
  }
  return { x: (w - size[0]) / 2, y: (h - size[1]) / 2, width: size[0], height: size[1] }
}

/** Keeps a collage cell usable: a minimum size, never larger than the canvas, fully inside it. */
export function clampCell(r) {
  const width = limit(finite(r.width, 0.3), minimumCellSide, 1)
  const height = limit(finite(r.height, 0.3), minimumCellSide, 1)
  return { x: limit(finite(r.x, 0), 0, 1 - width), y: limit(finite(r.y, 0), 0, 1 - height), width, height }
}

/** Splits the canvas into rows with the given column counts. */
export function grid(rows, gap = 0) {
  rows = rows.filter(n => n > 0)
  const height = (1 - gap * (rows.length + 1)) / rows.length
  return rows.flatMap((columns, row) => {
    const width = (1 - gap * (columns + 1)) / columns
    return Array.from({ length: columns }, (_, column) =>
      ({ x: gap + column * (width + gap), y: gap + row * (height + gap), width, height }))
  })
}

/** A balanced grid for `count` items; wide canvases get more columns, tall ones more rows. */
export function autoRows(count, aspect) {
  if (count <= 0) return []
  const rows = limit(Math.round(Math.sqrt(count / Math.max(aspect, 0.1))), 1, count)
  return Array.from({ length: rows }, (_, i) => Math.floor(count / rows) + (i < count % rows ? 1 : 0))
}

/** Pixel size for encoders: aspect kept, longest side capped, both sides even. */
export function encodeSize([w, h], longest = 2560) {
  if (!(w > 0 && h > 0)) return [1920, 1080]
  const s = Math.min(1, longest / Math.max(w, h))
  return [w, h].map(v => Math.max(2, Math.round(v * s / 2) * 2))
}

/** True when the rectangles together hide `area`. A few pixels of tolerance absorb rounding by the window system. */
export function isCovered(area, rects, tolerance = 2) {
  let open = [{ x: area.x + tolerance, y: area.y + tolerance, width: area.width - 2 * tolerance, height: area.height - 2 * tolerance }]
  for (const r of rects) {
    open = open.flatMap(o => {
      const left = Math.max(o.x, r.x), top = Math.max(o.y, r.y)
      const right = Math.min(o.x + o.width, r.x + r.width), bottom = Math.min(o.y + o.height, r.y + r.height)
      if (left >= right || top >= bottom) return [o]
      return [
        { x: o.x, y: o.y, width: o.width, height: top - o.y },
        { x: o.x, y: bottom, width: o.width, height: o.y + o.height - bottom },
        { x: o.x, y: top, width: left - o.x, height: bottom - top },
        { x: right, y: top, width: o.x + o.width - right, height: bottom - top },
      ].filter(p => p.width > 0 && p.height > 0)
    })
    if (!open.length) return true
  }
  return false
}

// MARK: Power

/** Returns 'play', 'pause' or 'powerSave'. */
export function decide(conditions, covered, settings) {
  const c = conditions, s = settings
  if (s.saveInLowPowerMode && c.lowPowerMode) return 'powerSave'
  if (c.onBattery) {
    if (s.saveOnBattery) return 'powerSave'
    if (s.saveBelowThreshold && c.batteryPercent != null && c.batteryPercent <= s.batteryThreshold) return 'powerSave'
  }
  return c.inactive || (covered && s.pauseWhenCovered) ? 'pause' : 'play'
}

// MARK: Collage templates

const slot = (frame, rotation = 0, cornerRadius = 0) => ({ frame, rotation, cornerRadius })
const box = (x, y, width, height) => ({ x, y, width, height })

/** Slots are ordered back to front, like collage cells. */
export const templates = {
  split: { title: 'templateSplit', background: '#000000', slots: grid([2]).map(f => slot(f)) },
  trio: {
    title: 'templateTrio', background: '#171426',
    slots: [box(0.02, 0.03, 0.60, 0.94), box(0.64, 0.03, 0.34, 0.455), box(0.64, 0.515, 0.34, 0.455)].map(f => slot(f, 0, 0.05)),
  },
  grid: { title: 'templateGrid', background: '#171426', slots: grid([2, 2], 0.03).map(f => slot(f, 0, 0.08)) },
  wall: {
    title: 'templateWall', background: '#ede3d4',
    slots: [[0.05, 0.08, -7], [0.36, 0.05, 4], [0.66, 0.10, -3], [0.16, 0.50, 5], [0.52, 0.48, -6]]
      .map(([x, y, turn]) => slot(box(x, y, 0.29, 0.42), turn, 0.04)),
  },
  cinema: { title: 'templateCinema', background: '#000000', slots: [0.06, 0.36, 0.66].map(y => slot(box(0, y, 1, 0.28))) },
  spotlight: { title: 'templateSpotlight', background: '#000000', slots: [slot(full), slot(box(0.66, 0.62, 0.30, 0.32), 0, 0.1)] },
}

export const templateSlots = name => templates[name].slots.map(s => ({ ...s, id: newID() }))
export const newCell = (media, place) =>
  ({ id: place.id ?? newID(), media, frame: place.frame, rotation: place.rotation ?? 0, cornerRadius: place.cornerRadius ?? 0, scaling: 'fill' })

/** Where a filled slot goes, so that filling slots in any order keeps the template's layers. */
export function insertionIndex(id, order, cells) {
  const position = order.indexOf(id)
  if (position < 0) return cells.length
  const later = new Set(order.slice(position + 1))
  const index = cells.findIndex(c => later.has(c.id))
  return index < 0 ? cells.length : index
}

// MARK: Web addresses

/** Accepts what people type: "example.com" becomes https. Only http and https are allowed. */
export function parseAddress(text) {
  text = text.trim()
  if (!text || /\s/.test(text)) return null
  try {
    // "localhost:3000" has a colon but no scheme.
    const url = new URL(text.includes('://') ? text : 'https://' + text)
    return ['http:', 'https:'].includes(url.protocol) && url.hostname ? url.href : null
  } catch { return null }
}
export function addressTitle(address) {
  const url = new URL(address)
  if (url.protocol !== 'file:') return url.hostname
  return decodeURIComponent(url.pathname.split('/').pop()).replace(/\.html?$/i, '')
}

// MARK: Updates

export const releasePage = 'https://github.com/Yucheng0208/MotionWall/releases/latest'

/** Where to download a file of a GitHub release and its SHA-256, or null unless it is ours and can be checked. */
export function releaseFile(release, name, from = 'https://github.com/Yucheng0208/MotionWall/releases/download/') {
  const asset = release.assets?.find(a => a.name === name)
  const sha256 = /^sha256:([0-9a-f]{64})$/.exec(asset?.digest)?.[1]
  return sha256 && asset.browser_download_url.startsWith(from) ? { url: asset.browser_download_url, sha256 } : null
}

/** Compares versions such as 0.10.0 and 0.9 number by number. Anything else is never newer. */
export function isNewer(version, current) {
  if (![version, current].every(v => /^\d+(\.\d+)*$/.test(v))) return false
  const a = version.split('.').map(Number), b = current.split('.').map(Number)
  for (let i = 0; i < Math.max(a.length, b.length); i++) if ((a[i] ?? 0) !== (b[i] ?? 0)) return (a[i] ?? 0) > (b[i] ?? 0)
  return false
}
