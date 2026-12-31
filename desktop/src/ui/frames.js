// Decodes pictures and clips, and draws whole wallpapers at one moment.
import { contentRect } from '/shared/core.js'
import { scheduledIndex } from '/shared/heic.js'

export const mediaURL = (file, index = 0) =>
  '/library/' + file.fileName + (file.count ? `/${index}.jpg` : '')

const event = (target, name, ms = 15_000) => new Promise((resolve, reject) => {
  const done = error => { clearTimeout(timer); error ? reject(error) : resolve() }
  const timer = setTimeout(() => done(new Error('Timed out: ' + name)), ms)
  target.addEventListener(name, () => done(), { once: true })
  target.addEventListener('error', () => done(new Error('Cannot be read')), { once: true })
})

export async function loadImage(url) {
  const image = new Image()
  image.src = url
  await image.decode()
  return image
}

export function makeVideo(url) {
  const video = document.createElement('video')
  Object.assign(video, { muted: true, loop: true, playsInline: true, preload: 'auto', src: url, disableRemotePlayback: true })
  return video
}

function release(video) {
  video.pause()
  video.removeAttribute('src')
  video.load() // Frees the decoder.
}
export { release as releaseVideo }

async function decoder(url, type) {
  const response = await fetch(url)
  const result = new ImageDecoder({ data: await response.arrayBuffer(), type: type ?? response.headers.get('content-type') })
  await result.tracks.ready
  await result.completed
  return result
}

/** Checks that a file in the library plays, and says what it is. Throws when it does not. */
export async function inspect(file, type) {
  if (type === 'image/heic') return file
  if (type.startsWith('image/')) {
    const url = mediaURL(file)
    let count = 1
    if (await ImageDecoder.isTypeSupported(type)) {
      const d = await decoder(url, type)
      count = d.tracks.selectedTrack.frameCount
      const { image } = await d.decode({ frameIndex: 0 })
      image.close()
      d.close()
    } else await loadImage(url)
    return { ...file, kind: count > 1 ? 'animatedImage' : 'image' }
  }
  const video = makeVideo(mediaURL(file))
  try {
    await event(video, 'loadeddata')
    if (!video.videoWidth) throw new Error('No picture') // Sound only.
  } finally { release(video) }
  return { ...file, kind: 'video' }
}

/** Frames of one animated picture. */
export class Animation {
  constructor(file) { this.ready = decoder(mediaURL(file)).then(d => { this.decoder = d; this.count = d.tracks.selectedTrack.frameCount }) }
  /** Returns { image, seconds }. The caller closes the image. */
  async frame(index) {
    await this.ready
    const { image } = await this.decoder.decode({ frameIndex: index })
    const seconds = (image.duration ?? 0) / 1e6
    // Same rule as browsers: near-zero delays mean "unspecified".
    return { image, seconds: seconds < 0.011 ? 0.1 : seconds }
  }
  async delays() {
    if (!this.known) {
      this.known = []
      await this.ready
      for (let i = 0; i < this.count; i++) {
        const { image, seconds } = await this.frame(i)
        image.close()
        this.known.push(seconds)
      }
    }
    return this.known
  }
  close() { this.ready.then(() => this.decoder.close(), () => {}) }
}

/** Length in seconds, or the last picture's index for a dynamic HEIC. */
export async function clipLength(file) {
  if (file.kind === 'dynamicHEIC') return file.count - 1
  if (file.kind === 'animatedImage') {
    const animation = new Animation(file)
    try { return (await animation.delays()).reduce((a, b) => a + b, 0) } finally { animation.close() }
  }
  if (file.kind !== 'video') return 0
  const video = makeVideo(mediaURL(file))
  try {
    await event(video, 'loadedmetadata')
    return Number.isFinite(video.duration) ? video.duration : 0
  } finally { release(video) }
}

const toCanvas = (source, width, height) => {
  const canvas = new OffscreenCanvas(width, height)
  canvas.getContext('2d').drawImage(source, 0, 0, width, height)
  return canvas
}

/** One frame as something a canvas can draw. `seconds` wraps around the clip. */
export async function frameAt(file, seconds, context, useSchedule) {
  switch (file.kind) {
    case 'image': return loadImage(mediaURL(file))
    case 'dynamicHEIC':
      return loadImage(mediaURL(file, useSchedule ? scheduledIndex(file.schedule, new Date(), context.coordinate, context.isDark)
        : Math.min(Math.round(seconds), file.count - 1)))
    case 'web': {
      const picture = await context.snapshot?.(file)
      return picture ? loadImage(picture) : null
    }
    case 'animatedImage': {
      const animation = new Animation(file)
      try {
        let index = 0
        if (seconds > 0) {
          const delays = await animation.delays()
          let rest = seconds % delays.reduce((a, b) => a + b, 0)
          while (index < delays.length - 1 && rest >= delays[index]) rest -= delays[index++]
        }
        const { image } = await animation.frame(index)
        const canvas = toCanvas(image, image.displayWidth, image.displayHeight)
        image.close()
        return canvas
      } finally { animation.close() }
    }
    case 'video': {
      const video = makeVideo(mediaURL(file))
      try {
        await event(video, 'loadeddata')
        const length = Number.isFinite(video.duration) ? video.duration : 0
        // The exact end has no frame to show.
        const time = length ? Math.min(seconds % length, Math.max(0, length - 0.05)) : 0
        if (time > 0) {
          const seeked = event(video, 'seeked')
          video.currentTime = time
          await seeked
        }
        return toCanvas(video, video.videoWidth, video.videoHeight)
      } finally { release(video) }
    }
  }
  return null
}

const sizeOf = image => [image.naturalWidth || image.width, image.naturalHeight || image.height]

/** Draws a wallpaper into a canvas of any size. */
export async function drawWallpaper(canvas, wallpaper, seconds, context, pickHEICIndex = false) {
  const { source } = wallpaper
  const cells = source.type === 'collage' ? source.cells
    : [{ media: source.file, frame: { x: 0, y: 0, width: 1, height: 1 }, rotation: 0, cornerRadius: 0, scaling: wallpaper.scaling }]
  const images = await Promise.all(cells.map(c => frameAt(c.media, seconds, context, !pickHEICIndex).catch(() => null)))
  const c = canvas.getContext('2d'), { width, height } = canvas
  c.fillStyle = source.background ?? '#000'
  c.fillRect(0, 0, width, height)
  c.imageSmoothingQuality = 'high'
  cells.forEach((cell, i) => {
    if (!images[i]) return
    const w = cell.frame.width * width, h = cell.frame.height * height
    c.save()
    c.translate(cell.frame.x * width + w / 2, cell.frame.y * height + h / 2)
    c.rotate(cell.rotation * Math.PI / 180)
    c.translate(-w / 2, -h / 2)
    c.beginPath()
    c.roundRect(0, 0, w, h, Math.min(w, h) * cell.cornerRadius)
    c.clip()
    const r = contentRect(sizeOf(images[i]), [w, h], cell.scaling)
    c.drawImage(images[i], r.x, r.y, r.width, r.height)
    c.restore()
  })
}
