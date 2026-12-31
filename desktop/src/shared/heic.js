// The schedule inside a dynamic HEIC's `apple_desktop` XMP tag, and the sun it follows.

/** Reads the parts of a binary property list that schedules use: dictionaries, arrays, strings and numbers. */
function readPlist(bytes) {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength)
  if (new TextDecoder('latin1').decode(bytes.subarray(0, 6)) !== 'bplist') throw new Error('Not a binary property list')
  const trailer = bytes.length - 32
  const uint = (at, size) => {
    let value = 0
    for (let i = 0; i < size; i++) value = value * 256 + view.getUint8(at + i)
    return value
  }
  const offsetSize = bytes[trailer + 6], refSize = bytes[trailer + 7]
  const top = uint(trailer + 16, 8), table = uint(trailer + 24, 8)
  const read = (ref, depth = 0) => {
    if (depth > 16) throw new Error('Too deep')
    let at = uint(table + ref * offsetSize, offsetSize)
    const kind = bytes[at] >> 4
    let count = bytes[at++] & 15
    if (kind === 1) return count === 3 ? Number(view.getBigInt64(at)) : uint(at, 1 << count)
    if (kind === 2) return count === 2 ? view.getFloat32(at) : view.getFloat64(at)
    if (count === 15 && kind > 3) {
      const size = 1 << (bytes[at++] & 15)
      count = uint(at, size)
      at += size
    }
    const refs = n => Array.from({ length: n }, (_, i) => uint(at + i * refSize, refSize))
    if (kind === 5) return new TextDecoder('latin1').decode(bytes.subarray(at, at + count))
    if (kind === 10) return refs(count).map(r => read(r, depth + 1))
    if (kind === 13) {
      const all = refs(count * 2)
      return Object.fromEntries(all.slice(0, count).map((k, i) => [read(k, depth + 1), read(all[count + i], depth + 1)]))
    }
    return null
  }
  return read(top)
}

function readXMLPlist(text) {
  // Schedules are flat lists of <key>x</key><integer>1</integer> pairs in <dict>s.
  const pairs = part => Object.fromEntries([...part.matchAll(/<key>(\w+)<\/key>\s*<(?:integer|real)>([^<]+)</g)].map(m => [m[1], Number(m[2])]))
  const root = pairs(text.replace(/<array>[\s\S]*?<\/array>/g, ''))
  for (const m of text.matchAll(/<key>(\w+)<\/key>\s*<array>([\s\S]*?)<\/array>/g)) root[m[1]] = m[2].split('</dict>').map(pairs).filter(d => 'i' in d)
  return root
}

/** `tag` is solar, h24 or apr. Returns null for anything that cannot be used. */
export function parseSchedule(tag, base64) {
  try {
    const bytes = Uint8Array.from(atob(base64.replace(/[^A-Za-z0-9+/=]/g, '')), c => c.charCodeAt(0))
    const root = bytes[0] === 0x62 ? readPlist(bytes) : readXMLPlist(new TextDecoder().decode(bytes))
    const index = v => Number.isFinite(v) && v >= 0 && v < 10_000
    if (tag === 'solar') {
      const items = (root.si ?? []).filter(d => Number.isFinite(d.a) && Number.isFinite(d.z) && index(d.i))
        .map(d => ({ altitude: d.a, azimuth: d.z, index: d.i }))
      return items.length ? { type: 'solar', items } : null
    }
    if (tag === 'h24') {
      const items = (root.ti ?? []).filter(d => Number.isFinite(d.t) && index(d.i))
        .map(d => ({ fraction: d.t, index: d.i })).sort((a, b) => a.fraction - b.fraction)
      return items.length ? { type: 'time', items } : null
    }
    if (tag === 'apr' && index(root.l) && index(root.d)) return { type: 'appearance', light: root.l, dark: root.d }
  } catch { /* Not a schedule. */ }
  return null
}

/** Finds the schedule in a whole HEIC file; its XMP is stored as plain text. */
export function findSchedule(text) {
  for (const m of text.matchAll(/apple_desktop:(solar|h24|apr)\s*(?:=\s*["']|>)([A-Za-z0-9+/=\s]+)/g)) {
    const schedule = parseSchedule(m[1], m[2])
    if (schedule) return schedule
  }
  return null
}

export function scheduledIndex(schedule, date, { latitude, longitude }, isDark) {
  if (schedule.type === 'appearance') return isDark ? schedule.dark : schedule.light
  if (schedule.type === 'time') {
    const now = (date.getHours() * 3600 + date.getMinutes() * 60 + date.getSeconds()) / 86_400
    // Before the first entry, yesterday's last one is still showing.
    return (schedule.items.findLast(i => i.fraction <= now) ?? schedule.items.at(-1)).index
  }
  const sun = sunPosition(date, latitude, longitude)
  return schedule.items.reduce((best, item) => closeness(sun, item) > closeness(sun, best) ? item : best).index
}

const rad = Math.PI / 180

/** Low-precision solar position (about a degree), in degrees; azimuth is clockwise from north. */
export function sunPosition(date, latitude, longitude) {
  const d = date.getTime() / 86_400_000 + 2_440_587.5 - 2_451_545
  const g = (357.529 + 0.98560028 * d) * rad
  const lambda = (280.459 + 0.98564736 * d + 1.915 * Math.sin(g) + 0.020 * Math.sin(2 * g)) * rad
  const e = (23.439 - 0.00000036 * d) * rad
  const ra = Math.atan2(Math.cos(e) * Math.sin(lambda), Math.cos(lambda))
  const dec = Math.asin(Math.sin(e) * Math.sin(lambda))
  const hour = ((18.697374558 + 24.06570982441908 * d) % 24 * 15 + longitude) * rad - ra
  const lat = latitude * rad
  const altitude = Math.asin(Math.sin(lat) * Math.sin(dec) + Math.cos(lat) * Math.cos(dec) * Math.cos(hour)) / rad
  const azimuth = Math.atan2(-Math.sin(hour), Math.tan(dec) * Math.cos(lat) - Math.sin(lat) * Math.cos(hour)) / rad
  return { altitude, azimuth: azimuth < 0 ? azimuth + 360 : azimuth }
}

/** Cosine of the angle between two sky positions. */
function closeness(a, b) {
  return Math.sin(a.altitude * rad) * Math.sin(b.altitude * rad)
    + Math.cos(a.altitude * rad) * Math.cos(b.altitude * rad) * Math.cos((a.azimuth - b.azimuth) * rad)
}
