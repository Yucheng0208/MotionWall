// Shows a wallpaper; used by both the desktop windows and the previews in the app.
import { scheduledIndex } from '/shared/heic.js'
import { Animation, frameAt, loadImage, makeVideo, mediaURL, releaseVideo } from './frames.js'

const element = (parent, name, className) => {
  const e = document.createElement(name)
  e.className = className
  parent.append(e)
  return e
}

/** Plays one file inside a box. Modes: 'play', 'pause', or a number of seconds to show as a still. */
class Player {
  constructor(parent, file) {
    this.file = file
    this.key = JSON.stringify(file)
    this.outer = element(parent, 'div', 'mw-cell')
    this.inner = element(this.outer, 'div', 'mw-clip')
    this.canvas = element(this.inner, 'canvas', 'mw-media')
    this.run = 0
    this.index = 0
  }

  layout({ frame, rotation, cornerRadius, scaling }) {
    const percent = v => `${v * 100}%`
    Object.assign(this.outer.style, {
      left: percent(frame.x), top: percent(frame.y), width: percent(frame.width), height: percent(frame.height),
      transform: rotation ? `rotate(${rotation}deg)` : '',
    })
    this.inner.style.borderRadius = cornerRadius ? `${cornerRadius * 100}cqmin` : ''
    this.outer.dataset.scaling = scaling
  }

  update(mode, context) {
    const key = `${mode} ${this.file.kind === 'dynamicHEIC' ? JSON.stringify([context.coordinate, context.isDark]) : ''}`
    if (key === this.mode) return
    this.mode = key
    const run = ++this.run
    const isCurrent = () => run === this.run
    this.start(mode, context, isCurrent).catch(error => { if (isCurrent()) console.warn('Playback:', error.message) })
  }

  async start(mode, context, isCurrent) {
    const { file } = this
    if (typeof mode === 'number') {
      const image = await frameAt(file, mode, context, false)
      if (!isCurrent()) return
      if (image) this.paint(image)
      // Free the decoder entirely: that is what saves the power.
      this.removePlayer()
      return
    }
    switch (file.kind) {
      case 'video': {
        if (!this.video) {
          this.video = makeVideo(mediaURL(file))
          this.video.className = 'mw-media'
          this.video.addEventListener('loadeddata', () => this.fit(this.video, this.video.videoWidth, this.video.videoHeight))
          this.inner.append(this.video) // Above the canvas, whose still picture shows until the video does.
        }
        if (mode === 'play') await this.video.play()
        else this.video.pause()
        return
      }
      case 'animatedImage': {
        this.animation ??= new Animation(file)
        await this.animation.ready
        let next = performance.now()
        while (isCurrent()) {
          const { image, seconds } = await this.animation.frame(this.index)
          if (isCurrent()) this.paint(image, image.displayWidth, image.displayHeight)
          image.close()
          if (mode === 'pause') return
          // Decoding time counts towards the delay; after a stall, continue instead of rushing.
          next = Math.max(next + seconds * 1000, performance.now())
          await new Promise(resolve => setTimeout(resolve, next - performance.now()))
          if (isCurrent()) this.index = (this.index + 1) % this.animation.count
        }
        return
      }
      case 'dynamicHEIC':
        for (let shown = -1; isCurrent();) {
          const index = scheduledIndex(file.schedule, new Date(), context.coordinate, context.isDark)
          if (index !== shown) {
            const image = await loadImage(mediaURL(file, index))
            if (!isCurrent()) return
            this.paint(image)
            shown = index
          }
          await new Promise(resolve => setTimeout(resolve, 30_000))
        }
        return
      default: {
        const image = await frameAt(file, 0, context, true)
        if (image && isCurrent()) this.paint(image)
      }
    }
  }

  paint(image, width = image.naturalWidth || image.width, height = image.naturalHeight || image.height) {
    if (this.canvas.width !== width || this.canvas.height !== height) Object.assign(this.canvas, { width, height })
    this.fit(this.canvas, width, height)
    const c = this.canvas.getContext('2d')
    c.clearRect(0, 0, width, height)
    c.drawImage(image, 0, 0, width, height)
  }

  /** For "center": one picture pixel is one display pixel. */
  fit(target, width, height) {
    target.style.setProperty('--w', `${width / devicePixelRatio}px`)
    target.style.setProperty('--h', `${height / devicePixelRatio}px`)
  }

  removePlayer() {
    if (this.video) {
      releaseVideo(this.video)
      this.video.remove()
      this.video = null
    }
    this.animation?.close()
    this.animation = null
  }

  stop() {
    this.run++
    this.removePlayer()
    this.outer.remove()
  }
}

export class WallpaperView {
  players = new Map()

  constructor(root) {
    this.root = root
    root.classList.add('mw-wallpaper')
  }

  /** `decision` is 'play', 'pause' or 'powerSave'. The context holds coordinate, isDark, snapshot and picture. */
  show(wallpaper, decision, context) {
    let mode = decision === 'play' ? 'play' : 'pause', photo = null
    const still = wallpaper.powerStill
    if (decision === 'powerSave') {
      if (still.type === 'frame') mode = still.seconds
      if (still.type === 'photo') [photo, mode] = [still.photo, 0]
    }
    const { source } = wallpaper
    const whole = file => ({ id: 'whole', media: file, frame: { x: 0, y: 0, width: 1, height: 1 }, rotation: 0, cornerRadius: 0, scaling: 'fill' })
    let cells = source.type === 'collage' ? source.cells : [{ ...whole(source.file), scaling: wallpaper.scaling }]
    // On the desktop a page is its own view; `picture` stands in for it while it is hidden.
    if (cells[0]?.media.kind === 'web' && !context.snapshot) {
      this.root.style.backgroundImage = context.picture ? `url(${context.picture})` : ''
      cells = []
    } else this.root.style.backgroundImage = ''
    this.root.style.backgroundColor = source.background ?? '#000'
    if (photo) cells = [...cells, { ...whole(photo), id: 'photo' }]

    const keep = new Set()
    cells.forEach((cell, index) => {
      let player = this.players.get(cell.id)
      if (player && player.key !== JSON.stringify(cell.media)) {
        player.stop()
        player = null
      }
      if (!player) this.players.set(cell.id, player = new Player(this.root, cell.media))
      keep.add(cell.id)
      player.layout(cell)
      player.outer.style.zIndex = index
      player.update(cell.id === 'photo' ? 'play' : mode, context)
    })
    for (const [id, player] of this.players) if (!keep.has(id)) {
      player.stop()
      this.players.delete(id)
    }
  }

  stop() {
    for (const player of this.players.values()) player.stop()
    this.players.clear()
  }
}
