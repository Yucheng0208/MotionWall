// Web page wallpapers. Pages run in their own session, without access to the app or its files.
import { BrowserWindow, screen, session, WebContentsView } from 'electron'

const partition = 'persist:pages'
let prepared = false

function prepare(contents, file) {
  if (!prepared) {
    prepared = true
    const own = session.fromPartition(partition)
    own.setPermissionRequestHandler((_, permission, answer) => answer(false))
    own.setPermissionCheckHandler(() => false)
    own.on('will-download', event => event.preventDefault())
  }
  contents.setAudioMuted(true)
  contents.setWindowOpenHandler(() => ({ action: 'deny' }))
  contents.on('will-navigate', event => { if (!/^https?:/.test(event.url)) event.preventDefault() })
  if (file.pageAppearance && file.pageAppearance !== 'system') {
    contents.debugger.attach('1.3')
    contents.debugger.sendCommand('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: file.pageAppearance }] }).catch(() => {})
  }
}

const preferences = { partition, spellcheck: false, sandbox: true, contextIsolation: true, autoplayPolicy: 'no-user-gesture-required' }

/** A live page over a wallpaper window. While hidden, Chromium throttles it. */
export class LivePage {
  constructor(window, file, onReady) {
    this.window = window
    this.file = file
    this.view = new WebContentsView({ webPreferences: preferences })
    const { webContents } = this.view
    prepare(webContents, file)
    webContents.on('did-finish-load', () => { this.loaded = true; onReady() })
    // The network is often not up yet right after login.
    webContents.on('did-fail-load', (_, code, __, ___, isMain) => { if (isMain && code !== -3) this.loadLater() })
    webContents.on('render-process-gone', () => this.loadLater())
    window.contentView.addChildView(this.view)
    this.layout()
    this.load()
  }
  layout() {
    const [width, height] = this.window.getContentSize()
    this.view.setBounds({ x: 0, y: 0, width, height })
  }
  load() {
    clearTimeout(this.retry)
    this.loaded = false
    this.view.webContents.loadURL(this.file.address).catch(() => {}) // Handled by did-fail-load.
  }
  loadLater() {
    clearTimeout(this.retry)
    this.retry = setTimeout(() => this.load(), 20_000)
  }
  /** Returns a picture of the page for the time it is hidden. */
  async pause() {
    const picture = this.loaded && this.view.getVisible() ? await this.view.webContents.capturePage().catch(() => null) : null
    return picture && !picture.isEmpty() ? picture : null
  }
  setVisible(visible) { this.view.setVisible(visible) }
  close() {
    clearTimeout(this.retry)
    if (!this.window.isDestroyed()) this.window.contentView.removeChildView(this.view)
    this.view.webContents?.close()
  }
}

const pictures = new Map()

/** A picture of a page for thumbnails and the Lock Screen, as a data address. */
export function snapshot(file) {
  const key = `${file.address} ${file.pageAppearance ?? ''}`
  const hit = pictures.get(key)
  if (hit && Date.now() - hit.date < 300_000) return hit.picture
  const picture = take(file)
  pictures.set(key, { date: Date.now(), picture })
  picture.then(result => { if (!result) pictures.delete(key) })
  return picture
}

async function take(file) {
  const { width, height } = screen.getPrimaryDisplay().size
  const window = new BrowserWindow({ show: false, width, height, useContentSize: true, webPreferences: { ...preferences, offscreen: true } })
  try {
    const { webContents } = window
    prepare(webContents, file)
    let last = null
    webContents.on('paint', (_, __, image) => { last = image })
    await Promise.race([webContents.loadURL(file.address), new Promise((_, fail) => setTimeout(() => fail(new Error('Timed out')), 15_000))])
    await new Promise(done => setTimeout(done, 1000)) // Let scripts draw the first view.
    return last && !last.isEmpty() ? `data:image/jpeg;base64,${last.toJPEG(90).toString('base64')}` : null
  } catch {
    return null
  } finally {
    window.destroy()
  }
}
