import { BrowserWindow, nativeTheme, screen } from 'electron'
import { fileURLToPath } from 'node:url'
import { coordinate, decide, isCovered, wallpaperFor, webPage } from '../shared/core.js'
import { LivePage } from './pages.js'

export const preload = fileURLToPath(new URL('./preload.cjs', import.meta.url))
export const displayID = display => String(display.id)

/** One window per display, above the system wallpaper and below everything else. */
export class Desktop {
  entries = new Map()
  covered = new Set()

  constructor(platform, current) {
    this.platform = platform
    /** Returns { state, conditions, paused }. */
    this.current = current
    this.timer = setInterval(() => this.watch(), 1500)
  }

  update() {
    if (this.closed) return
    const { state, conditions, paused } = this.current()
    const remaining = new Map(this.entries)
    for (const display of screen.getAllDisplays()) {
      const id = displayID(display)
      const wallpaper = wallpaperFor(state, id)
      if (!wallpaper) continue
      remaining.delete(id)
      const entry = this.entries.get(id) ?? this.open(id, display)
      const bounds = JSON.stringify([display.bounds, display.scaleFactor])
      if (entry.ready && entry.bounds !== bounds) {
        entry.bounds = bounds
        this.platform.place(entry.window, display)
        entry.page?.layout()
      }
      let decision = decide(conditions, this.covered.has(id), state.power)
      if (paused && decision === 'play') decision = 'pause'
      this.show(entry, wallpaper, decision, state)
    }
    for (const [id, entry] of remaining) this.close(id, entry)
  }

  open(id, display) {
    const window = new BrowserWindow({
      ...display.bounds, ...this.platform.windowOptions,
      show: false, frame: false, thickFrame: false, roundedCorners: false, hasShadow: false, focusable: false, skipTaskbar: true,
      resizable: false, movable: false, minimizable: false, maximizable: false, fullscreenable: false, enableLargerThanScreen: true,
      backgroundColor: '#000000', title: 'MotionWall Desktop',
      webPreferences: { preload, sandbox: true, spellcheck: false, backgroundThrottling: false, autoplayPolicy: 'no-user-gesture-required' },
    })
    const entry = { window, ready: false }
    this.entries.set(id, entry)
    window.on('closed', () => {
      if (this.entries.get(id) === entry) this.entries.delete(id)
      entry.page?.close()
      // Explorer takes our windows with it when it restarts.
      if (!entry.closing) setTimeout(() => this.update(), 2000)
    })
    window.webContents.on('render-process-gone', () => { if (!entry.closing) window.destroy() })
    window.webContents.ipc.once('ready', () => {
      entry.ready = true
      // Placed first, so it never appears over other windows.
      this.platform.place(window, display)
      window.showInactive()
      this.platform.place(window, display)
      this.update()
    })
    window.loadURL('motionwall://app/ui/wallpaper.html')
    return entry
  }

  async show(entry, wallpaper, decision, state) {
    if (!entry.ready) return
    const file = webPage(wallpaper)
    const live = Boolean(file) && decision === 'play'
    if (entry.page && JSON.stringify(entry.page.file) !== JSON.stringify(file)) {
      entry.page.close()
      entry.page = null
      entry.picture = null
    }
    if (file && !entry.page) entry.page = new LivePage(entry.window, file, () => this.update())
    entry.live = live
    const send = () => {
      const message = { wallpaper, decision, coordinate: coordinate(state), isDark: nativeTheme.shouldUseDarkColors, picture: entry.picture ?? null }
      const key = JSON.stringify(message)
      if (key === entry.sent || entry.window.isDestroyed()) return
      entry.sent = key
      entry.window.webContents.send('show', message)
    }
    if (entry.page && !live && entry.page.view.getVisible()) {
      const picture = await entry.page.pause()
      if (entry.live || !entry.page || entry.window.isDestroyed()) return
      if (picture) entry.picture = `data:image/jpeg;base64,${picture.toJPEG(90).toString('base64')}`
      send()
      // Before the first load there is nothing to show in its place yet.
      if (entry.page.loaded) entry.page.setVisible(false)
      return
    }
    entry.page?.setVisible(live || !entry.page.loaded)
    send()
  }

  close(id, entry) {
    entry.closing = true
    this.entries.delete(id)
    entry.window.destroy()
  }

  /** Notices covered displays and windows that lost their place. */
  async watch() {
    if (this.watching || this.closed || !this.entries.size) return
    this.watching = true
    try {
      for (const [id, entry] of [...this.entries]) {
        if (entry.ready && entry.bounds && !this.platform.isPlaced(entry.window)) {
          this.close(id, entry)
          this.update()
        }
      }
      const rects = this.current().state.power.pauseWhenCovered ? await this.platform.openWindows() : []
      const covered = new Set(screen.getAllDisplays().filter(d => isCovered(this.platform.workArea(d), rects)).map(displayID))
      if ([...covered].join() !== [...this.covered].join()) {
        this.covered = covered
        this.update()
      }
    } catch (error) {
      if (!this.warned) console.error('Open windows cannot be read:', error.message)
      this.warned = true
    } finally {
      this.watching = false
    }
  }

  closeAll() {
    this.closed = true
    clearInterval(this.timer)
    for (const [id, entry] of [...this.entries]) this.close(id, entry)
    this.platform.cleanUp()
  }
}
