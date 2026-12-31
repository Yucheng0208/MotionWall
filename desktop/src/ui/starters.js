// Wallpapers drawn by the app itself. Every motion completes whole cycles within `loop`,
// so the last frame leads back into the first. Mirrors Sources/MotionWall/Starter.swift.
export const starters = ['aurora', 'ocean', 'night', 'pastel', 'galaxy', 'rain', 'snow', 'fireflies', 'sakura', 'neon']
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
  } else scenes[name](c, w, h, turn, seconds / loop)
  c.restore()
}

const scenes = { ocean, night, galaxy, rain, snow, fireflies, sakura, neon }

function ocean(c, w, h, turn) {
  vertical(c, w, h, [[0.3, 0xffb36b], [0.62, 0xff6f91], [1, 0x3b2a78]])
  const y = h * (0.5 + 0.012 * sin(turn))
  glow(c, w * 0.5, y, h * 0.5, 0xffe7a8, 0.75)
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
  glow(c, w * 0.35, h * 0.62, h * 0.7, 0x5b49c9, 0.30 + 0.06 * sin(turn))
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
  glow(c, w * 0.76, h * 0.76, h * 0.26, 0xdde4ff, 0.45)
  circle(c, w * 0.76, h * 0.76, h * 0.055, color(0xf4f2ff))
  for (const [base, height, hue, seed] of [[0.24, 0.16, 0x20285e, 3], [0.14, 0.14, 0x151b44, 11], [0.05, 0.11, 0x0a0d24, 23]]) {
    ground(c, w, h, 160, hue, x =>
      base + height * (0.5 * abs(sin(x * 5.3 + seed)) + 0.3 * abs(sin(x * 11.9 + seed * 2)) + 0.2 * abs(sin(x * 27.1 + seed))))
  }
}

const { floor, min, pow } = Math
const fraction = v => v - floor(v)

/** Four equal arms, so a quarter turn leads back to the start. */
function galaxy(c, w, h, turn, progress) {
  vertical(c, w, h, [[0, 0x0b0620], [1, 0x05030f]])
  glow(c, w * 0.5, h * 0.5, h * 0.8, 0x5b2fb8, 0.55)
  const hues = [0xffffff, 0xbfd4ff, 0xffc9e8, 0xffe3b8], random = seeded(21)
  for (let i = 0; i < 320; i++) {
    const distance = pow(random(), 0.6), spread = (random() - 0.5) * (1.2 - distance), size = (0.0008 + 0.0020 * random()) * h
    const alpha = (0.35 + 0.6 * random()) * (1 - 0.5 * distance), style = color(hues[floor(random() * 4)], alpha)
    for (let arm = 0; arm < 4; arm++) {
      const angle = (arm - progress) * PI / 2 - distance * 4.2 + spread
      circle(c, w * 0.5 + cos(angle) * distance * h * 0.85, h * 0.5 + sin(angle) * distance * h * 0.46, size, style)
    }
  }
  glow(c, w * 0.5, h * 0.5, h * 0.26, 0xffd9b0, 0.85)
}

function rain(c, w, h, turn, progress) {
  vertical(c, w, h, [[0, 0x1b2440], [0.5, 0x141b33], [1, 0x0a0e1e]])
  const hues = [0xffb45e, 0xff6f91, 0x5ecbff, 0xffe3a3, 0x9d7bff], lights = seeded(5), random = seeded(9)
  for (let i = 0; i < 30; i++) {
    const x = lights() * w, y = (0.04 + 0.42 * lights()) * h, radius = (0.05 + 0.09 * lights()) * h, hue = hues[floor(lights() * 5)]
    glow(c, x, y, radius, hue, 0.45 + 0.12 * sin(turn + lights() * 2 * PI))
  }
  c.lineCap = 'round'
  c.lineWidth = 0.0016 * h
  for (let i = 0; i < 260; i++) {
    const x = random() * 1.1 * w, start = random(), cycles = 8 + floor(random() * 6)
    const length = (0.03 + 0.05 * random()) * h, alpha = 0.12 + 0.35 * random()
    const y = (1.05 - 1.15 * fraction(start + cycles * progress)) * h
    c.strokeStyle = color(0xbfd9ff, alpha)
    line(c, x, y, x + length * 0.12, y + length)
  }
}

function snow(c, w, h, turn, progress) {
  vertical(c, w, h, [[0, 0xdce8f7], [0.45, 0x8fa9d6], [1, 0x35487f]])
  glow(c, w * 0.22, h * 0.78, h * 0.3, 0xffffff, 0.5)
  circle(c, w * 0.22, h * 0.78, h * 0.045, color(0xfdfbf2))
  const hill = (x, base, seed) => base + 0.05 * sin(x * 4.1 + seed) + 0.02 * sin(x * 9.7 + seed * 2)
  ground(c, w, h, 160, 0x8da3cc, x => hill(x, 0.32, 5))
  ground(c, w, h, 160, 0xb8c8e6, x => hill(x, 0.21, 17))
  const trees = seeded(31), random = seeded(13)
  c.fillStyle = color(0x2f4a6d)
  for (let i = 0; i < 16; i++) {
    const x = trees(), height = (0.09 + 0.08 * trees()) * h, bottom = (hill(x, 0.21, 17) - 0.02) * h
    c.beginPath()
    for (let part = 0; part < 3; part++) {
      const y = bottom + height * 0.26 * part, half = height * (0.26 - 0.06 * part)
      c.moveTo(x * w - half, y)
      c.lineTo(x * w + half, y)
      c.lineTo(x * w, y + height * 0.48)
      c.closePath()
    }
    c.fill()
  }
  ground(c, w, h, 160, 0xf1f5fc, x => hill(x, 0.10, 29))
  for (let i = 0; i < 240; i++) {
    const x = random(), start = random(), cycles = 1 + floor(random() * 2)
    const phase = random() * 2 * PI, radius = (0.0015 + 0.0035 * random()) * h, alpha = 0.5 + 0.5 * random()
    circle(c, (x + 0.015 * sin(turn * cycles + phase)) * w, (1.05 - 1.1 * fraction(start + cycles * progress)) * h, radius, color(0xffffff, alpha))
  }
}

function fireflies(c, w, h, turn) {
  vertical(c, w, h, [[0, 0x06140f], [0.5, 0x0d2b25], [1, 0x123a3a]])
  glow(c, w * 0.5, h * 0.7, h * 0.75, 0x3f8f6b, 0.45)
  const trunks = seeded(3), random = seeded(17)
  c.fillStyle = color(0x081a14)
  for (let i = 0; i < 11; i++) {
    const x = trunks() * w
    c.fillRect(x, 0, (0.015 + 0.035 * trunks()) * h, h)
  }
  ground(c, w, h, 160, 0x0a2019, x => 0.20 + 0.04 * sin(x * 6.1 + 2) + 0.01 * sin(x * 31))
  ground(c, w, h, 160, 0x050f0b, x => 0.10 + 0.03 * sin(x * 5.3 + 5) + 0.01 * sin(x * 43))
  for (let i = 0; i < 46; i++) {
    const x = random(), y = 0.1 + 0.6 * random(), reachX = 0.03 + 0.05 * random(), reachY = 0.03 + 0.06 * random()
    const laps = 1 + floor(random() * 2), phase = random() * 2 * PI, blinks = 1 + floor(random() * 3)
    const light = max(0, sin(turn * blinks + phase * 3))
    const atX = (x + reachX * sin(turn * laps + phase)) * w, atY = (y + reachY * cos(turn + phase)) * h
    glow(c, atX, atY, h * 0.045, 0xd8ff7a, 0.8 * light)
    circle(c, atX, atY, h * 0.0032, color(0xf8ffd0, light))
  }
}

function sakura(c, w, h, turn, progress) {
  vertical(c, w, h, [[0, 0xfff3f6], [0.55, 0xffd3e2], [1, 0xbfd8f5]])
  glow(c, w * 0.8, h * 0.8, h * 0.6, 0xffffff, 0.7)
  ground(c, w, h, 160, 0xf6b9cf, x => 0.27 + 0.05 * sin(x * 5.1 + 4) + 0.02 * sin(x * 12.3))
  ground(c, w, h, 160, 0xec96b8, x => 0.17 + 0.04 * sin(x * 4.3 + 9) + 0.02 * sin(x * 10.1))
  ground(c, w, h, 160, 0xd5709d, x => 0.07 + 0.03 * sin(x * 5.7 + 19) + 0.01 * sin(x * 14.9))
  const hues = [0xffb7cf, 0xff9bbd, 0xffe9f0], random = seeded(23)
  for (let i = 0; i < 130; i++) {
    const x = random() * 1.3, start = random(), cycles = 1 + floor(random() * 2), radius = (0.007 + 0.011 * random()) * h
    const phase = random() * 2 * PI, spins = 1 + floor(random() * 2), hue = hues[floor(random() * 3)]
    const fall = fraction(start + cycles * progress), angle = phase + turn * spins
    c.fillStyle = color(hue, 0.92)
    c.beginPath()
    c.ellipse((x - 0.25 * fall + 0.02 * sin(turn + phase)) * w, (1.06 - 1.12 * fall) * h, radius, radius * (0.25 + 0.4 * abs(cos(angle))), angle, 0, 2 * PI)
    c.fill()
  }
}

function neon(c, w, h, turn, progress) {
  const horizon = h * 0.42, random = seeded(41)
  vertical(c, w, h, [[0.42, 0xb02a8f], [0.62, 0x4a1580], [1, 0x0b0524]])
  for (let i = 0; i < 110; i++) {
    const x = random() * w, y = (0.6 + 0.4 * random()) * h, radius = (0.0007 + 0.0014 * random()) * h
    const cycles = 1 + floor(random() * 3), phase = random() * 2 * PI
    circle(c, x, y, radius, color(0xffffff, 0.5 + 0.4 * sin(turn * cycles + phase)))
  }
  glow(c, w * 0.5, h * 0.58, h * 0.5, 0xff5fa8, 0.75 + 0.1 * sin(turn))
  circle(c, w * 0.5, h * 0.58, h * 0.2, color(0xffd76b))
  c.fillStyle = color(0xc23a93)
  for (let bar = 0; bar < 5; bar++) c.fillRect(w * 0.5 - h * 0.21, horizon + (0.004 + 0.034 * bar) * h, h * 0.42, (0.015 - 0.0024 * bar) * h)
  c.fillStyle = color(0x14062e)
  c.fillRect(0, 0, w, horizon)
  c.lineWidth = 0.0025 * h
  c.strokeStyle = color(0x38e8ff, 0.6)
  for (let k = -24; k <= 24; k++) line(c, w * 0.5 + k * 0.05 * h, horizon, w * 0.5 + k * 0.32 * h, 0)
  // Rows come closer; after a whole number of rows the picture is the same again.
  for (let row = 0; row < 24; row++) {
    const depth = 1 + row - fraction(progress * 9), y = horizon - horizon / depth
    c.strokeStyle = color(0x38e8ff, min(0.9, 2.4 / depth))
    line(c, 0, y, w, y)
  }
  glow(c, w * 0.5, horizon, h * 0.35, 0xff8ad0, 0.35)
}

function line(c, x1, y1, x2, y2) {
  c.beginPath()
  c.moveTo(x1, y1)
  c.lineTo(x2, y2)
  c.stroke()
}

/** Large soft lights drifting on closed curves. */
function blobs(c, w, h, turn, alpha, colors) {
  colors.forEach((hue, i) => {
    const offset = i * 1.9
    const x = 0.5 + 0.36 * sin(turn + offset) * cos(i * 0.8) + 0.18 * cos(offset * 2)
    const y = 0.5 + 0.30 * cos(turn * (i % 2 ? -1 : 1) + offset) + 0.14 * sin(offset * 3)
    glow(c, x * w, y * h, max(w, h) * (0.42 + 0.05 * sin(turn + i)), hue, alpha)
  })
}

function glow(c, x, y, radius, hue, alpha) {
  const gradient = c.createRadialGradient(x, y, 0, x, y, radius)
  // Eased stops: a plain two-stop gradient shows a visible edge.
  for (const [at, share] of [[0, 1], [0.25, 0.74], [0.5, 0.36], [0.75, 0.09], [1, 0]]) gradient.addColorStop(at, color(hue, alpha * share))
  c.fillStyle = gradient
  c.fillRect(x - radius, y - radius, radius * 2, radius * 2)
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
