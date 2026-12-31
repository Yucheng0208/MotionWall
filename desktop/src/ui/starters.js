// Wallpapers drawn by the app itself. Every motion completes whole cycles within `loop`,
// so the last frame leads back into the first. Mirrors Sources/MotionWall/Starter.swift.
export const starters = ['aurora', 'ocean', 'night', 'pastel']
export const loop = 12

const { PI, sin, cos, abs, max } = Math

export function drawStarter(c, name, w, h, seconds) {
  const turn = seconds / loop * 2 * PI
  c.save()
  // Drawn with y pointing up, as on the Mac.
  c.translate(0, h)
  c.scale(1, -1)
  if (name === 'aurora') {
    vertical(c, w, h, [[0, 0x05060f], [1, 0x0b1533]])
    blobs(c, w, h, turn, 0.75, [0x19e3b1, 0x2b6bff, 0x8a3dff, 0x12b5e5, 0xe14bc4])
  } else if (name === 'pastel') {
    vertical(c, w, h, [[0, 0xffd9e8], [1, 0xdce9ff]])
    blobs(c, w, h, turn, 0.9, [0xffb38a, 0xff8fc2, 0xb79bff, 0x8fd3ff, 0xffe08f])
  } else if (name === 'ocean') ocean(c, w, h, turn)
  else night(c, w, h, turn, seconds / loop)
  c.restore()
}

function ocean(c, w, h, turn) {
  vertical(c, w, h, [[0.3, 0xffb36b], [0.62, 0xff6f91], [1, 0x3b2a78]])
  const y = h * (0.5 + 0.012 * sin(turn))
  glow(c, w, h, w * 0.5, y, h * 0.5, 0xffe7a8, 0.75)
  circle(c, w * 0.5, y, h * 0.075, color(0xfff1c9))
  const layers = [[0.46, 0.012, 3, 1, 0xc2557f], [0.39, 0.018, 2, -1, 0x8a3f86], [0.30, 0.024, 2, 1, 0x553283],
    [0.20, 0.028, 1, -1, 0x34246b], [0.10, 0.030, 1, 1, 0x1b1649]]
  layers.forEach(([level, height, waves, speed, hue], index) => {
    ground(c, w, h, 120, hue, x => {
      const phase = x * waves * 2 * PI + index * 1.7
      return level + height * (sin(phase + speed * turn) + 0.4 * sin(2 * phase - speed * turn))
    })
  })
}

function night(c, w, h, turn, progress) {
  vertical(c, w, h, [[0, 0x2a2f6b], [0.45, 0x141a45], [1, 0x060818]])
  glow(c, w, h, w * 0.35, h * 0.62, h * 0.7, 0x5b49c9, 0.30 + 0.06 * sin(turn))
  const random = seeded(7)
  for (let i = 0; i < 220; i++) {
    const x = random() * w, y = (0.22 + 0.78 * random()) * h, size = (0.0006 + 0.0016 * random() * random()) * h
    const cycles = 1 + Math.floor(random() * 3), offset = random() * 2 * PI
    circle(c, x, y, size, color(0xffffff, 0.55 + 0.4 * sin(turn * cycles + offset)))
  }
  // One shooting star per loop.
  const flight = (progress - 0.35) / 0.07
  if (flight > 0 && flight < 1) {
    const x = w * (0.78 - 0.34 * flight), y = h * (0.92 - 0.22 * flight), tail = 0.012 * h
    c.lineCap = 'round'
    for (let part = 0; part < 14; part++) {
      const k = part / 14
      c.strokeStyle = color(0xffffff, (1 - k) * sin(flight * PI))
      c.lineWidth = 0.003 * h * (1 - k * 0.7)
      c.beginPath()
      c.moveTo(x + part * tail, y + part * tail * 0.4)
      c.lineTo(x + (part + 1) * tail, y + (part + 1) * tail * 0.4)
      c.stroke()
    }
  }
  glow(c, w, h, w * 0.76, h * 0.76, h * 0.26, 0xdde4ff, 0.45)
  circle(c, w * 0.76, h * 0.76, h * 0.055, color(0xf4f2ff))
  for (const [base, height, hue, seed] of [[0.24, 0.16, 0x20285e, 3], [0.14, 0.14, 0x151b44, 11], [0.05, 0.11, 0x0a0d24, 23]]) {
    ground(c, w, h, 160, hue, x =>
      base + height * (0.5 * abs(sin(x * 5.3 + seed)) + 0.3 * abs(sin(x * 11.9 + seed * 2)) + 0.2 * abs(sin(x * 27.1 + seed))))
  }
}

/** Large soft lights drifting on closed curves. */
function blobs(c, w, h, turn, alpha, colors) {
  colors.forEach((hue, i) => {
    const offset = i * 1.9
    const x = 0.5 + 0.36 * sin(turn + offset) * cos(i * 0.8) + 0.18 * cos(offset * 2)
    const y = 0.5 + 0.30 * cos(turn * (i % 2 ? -1 : 1) + offset) + 0.14 * sin(offset * 3)
    glow(c, w, h, x * w, y * h, max(w, h) * (0.42 + 0.05 * sin(turn + i)), hue, alpha)
  })
}

function glow(c, w, h, x, y, radius, hue, alpha) {
  const gradient = c.createRadialGradient(x, y, 0, x, y, radius)
  // Eased stops: a plain two-stop gradient shows a visible edge.
  for (const [at, share] of [[0, 1], [0.25, 0.74], [0.5, 0.36], [0.75, 0.09], [1, 0]]) gradient.addColorStop(at, color(hue, alpha * share))
  c.fillStyle = gradient
  c.fillRect(0, 0, w, h)
}

/** Stops run from the bottom (0) to the top (1). */
function vertical(c, w, h, stops) {
  const gradient = c.createLinearGradient(0, 0, 0, h)
  for (const [at, hue] of stops) gradient.addColorStop(at, color(hue))
  c.fillStyle = gradient
  c.fillRect(0, 0, w, h)
}

function ground(c, w, h, steps, hue, height) {
  c.beginPath()
  c.moveTo(0, 0)
  for (let i = 0; i <= steps; i++) c.lineTo(i / steps * w, height(i / steps) * h)
  c.lineTo(w, 0)
  c.closePath()
  c.fillStyle = color(hue)
  c.fill()
}

function circle(c, x, y, radius, style) {
  c.fillStyle = style
  c.beginPath()
  c.arc(x, y, radius, 0, 2 * PI)
  c.fill()
}

const color = (hex, alpha = 1) => `rgba(${hex >> 16 & 255},${hex >> 8 & 255},${hex & 255},${Math.min(max(alpha, 0), 1).toFixed(4)})`

/** The same stars in every frame, and on every system. */
function seeded(seed) {
  let value = BigInt(seed)
  return () => {
    value = BigInt.asUintN(64, value * 6364136223846793005n + 1442695040888963407n)
    return Number(value >> 33n) / 2 ** 31
  }
}
