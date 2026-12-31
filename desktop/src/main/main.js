import { app, BrowserWindow, dialog, ipcMain, Menu, nativeImage, nativeTheme, powerMonitor, screen, session, shell, Tray } from 'electron'
import fs from 'node:fs/promises'
import { appendFileSync, mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs'
import path from 'node:path'
import { pathToFileURL } from 'node:url'
import { defaultState, readState, referencedFiles, setEverywhere } from '../shared/core.js'
import { resolveLanguage, text } from '../shared/i18n.js'
import { Desktop, displayID, preload } from './desktop.js'
import { discard, folders, importFile, logo, saveVideo, serve } from './files.js'
import { snapshot } from './pages.js'
import { releasePage, Updater } from './updates.js'

const isWindows = process.platform === 'win32'
const smokeTest = process.argv.includes('--smoke-test')
const ownFolder = process.env.MOTIONWALL_DATA && path.resolve(process.env.MOTIONWALL_DATA)
// A dialog would wait for a click that never comes.
if (smokeTest && ownFolder) process.on('uncaughtException', stop)
if (ownFolder) app.setPath('userData', ownFolder)

function stop(error) {
  const message = String(error?.stack ?? error)
  console.error(message)
  if (smokeTest && ownFolder) appendFileSync(path.join(ownFolder, 'smoke.log'), `FAIL  start: ${message}\n`)
  else dialog.showErrorBox('MotionWall', message)
  app.exit(1)
}

// Wayland has no desktop windows for ordinary apps, but XWayland does. This must be known before Chromium starts.
const needsX11 = !isWindows && process.env.WAYLAND_DISPLAY && process.env.DISPLAY && !process.argv.some(a => a.startsWith('--ozone-platform'))
if (needsX11) {
  app.relaunch({ execPath: process.env.APPIMAGE || process.execPath, args: [...process.argv.slice(1), '--ozone-platform=x11'] })
  app.exit()
} else if (!app.requestSingleInstanceLock()) {
  app.exit()
} else {
  // Chromium would stop drawing windows that it believes are covered, and ours always are.
  app.commandLine.appendSwitch('disable-features', 'CalculateNativeWinOcclusion')
  app.whenReady().then(start).catch(stop)
}

const stateFile = () => path.join(folders.support, 'state.json')
let platform, state = defaultState(), paused = false, conditions = {}, locked = false, problem = null
let desktop, window, tray, saveTimer, updater

const language = () => resolveLanguage(state.language, app.getPreferredSystemLanguages())
const t = key => text(key, language(), isWindows ? 'Windows' : 'Linux')

async function start() {
  session.defaultSession.setSpellCheckerLanguages([]) // It would download a dictionary.
  platform = await import(isWindows ? './windows.js' : './linux.js')
  serve()
  load()
  Menu.setApplicationMenu(null)
  if (isWindows) app.setAppUserModelId('app.motionwall.MotionWall')

  updater = new Updater(update => publish({ update }), smokeTest ? process.env.MOTIONWALL_UPDATE_FEED : undefined)
  desktop = new Desktop(platform, () => ({ state, conditions, paused }))
  await refreshConditions()
  desktop.update()

  const icon = nativeImage.createFromPath(logo)
  tray = new Tray(icon.resize({ width: isWindows ? 16 : 22, quality: 'best' }))
  tray.setToolTip('MotionWall')
  tray.on('click', showWindow)
  updateTray()

  for (const name of ['display-added', 'display-removed', 'display-metrics-changed']) screen.on(name, () => { desktop.update(); publish() })
  nativeTheme.on('updated', () => { desktop.update(); publish() })
  for (const name of ['on-ac', 'on-battery', 'resume']) powerMonitor.on(name, refreshConditions)
  powerMonitor.on('lock-screen', () => { locked = true; refreshConditions() })
  powerMonitor.on('unlock-screen', () => { locked = false; refreshConditions() })
  setInterval(refreshConditions, 20_000)

  // Started at login: apply the wallpapers without opening a window.
  if (!process.argv.includes('--hidden')) showWindow()
  if (smokeTest) (await import('./smoke.js')).run({ platform, desktop, getWindow: () => window, setState, call, updater })
}

app.on('second-instance', (_, argv) => { if (!argv.includes('--hidden')) showWindow() })
app.on('window-all-closed', () => {}) // Keep running in the tray.
app.on('before-quit', () => {
  saveNow()
  desktop?.closeAll()
})
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => app.quit())

// MARK: State

function load() {
  let data
  try { data = readFileSync(stateFile(), 'utf8') } catch { return }
  try {
    state = readState(JSON.parse(data))
  } catch {
    renameSync(stateFile(), path.join(folders.support, `state-unreadable-${Date.now()}.json`))
    problem = t('resetInvalidState')
    return
  }
  trashUnusedMedia()
}

/** Runs only at launch, when no unsaved collage can still be using a file. */
async function trashUnusedMedia() {
  // A settings file that could not be read may still list media, so keep everything for it.
  if ((await fs.readdir(folders.support)).some(name => name.startsWith('state-unreadable-'))) return
  const used = referencedFiles(state)
  for (const name of await fs.readdir(folders.media).catch(() => [])) {
    if (!used.has(name)) await shell.trashItem(path.join(folders.media, name)).catch(() => {})
  }
}

function setState(next) {
  state = readState(next)
  clearTimeout(saveTimer)
  saveTimer = setTimeout(saveNow, 400)
  desktop.update()
  updateTray()
}

function saveNow() {
  clearTimeout(saveTimer)
  if (!platform) return
  try {
    // Written beside the old file first, so a crash cannot leave half a file.
    mkdirSync(folders.support, { recursive: true })
    writeFileSync(stateFile() + '.new', JSON.stringify(state))
    renameSync(stateFile() + '.new', stateFile())
  } catch (error) {
    console.error('Settings could not be saved:', error.message)
  }
}

async function refreshConditions() {
  const next = await platform.power().catch(() => ({}))
  next.inactive ||= locked
  if (JSON.stringify(next) === JSON.stringify(conditions)) return
  conditions = next
  desktop.update()
}

const displays = () => {
  const primary = screen.getPrimaryDisplay().id
  return screen.getAllDisplays().map((d, i) => ({
    id: displayID(d), name: d.label || `${t('display')} ${i + 1}`, isPrimary: d.id === primary, bounds: d.bounds,
    pixels: [Math.round(d.bounds.width * d.scaleFactor), Math.round(d.bounds.height * d.scaleFactor)],
  }))
}

const isShown = () => Boolean(window && !window.isDestroyed() && window.isVisible() && !window.isMinimized())

/** Tells the main window about everything that can change outside it. */
function publish(extra = {}) {
  if (!window || window.isDestroyed()) return
  window.webContents.send('update', { displays: displays(), paused, systemIsDark: nativeTheme.shouldUseDarkColors, visible: isShown(), ...extra })
}

function setPaused(value) {
  paused = value
  desktop.update()
  updateTray()
  publish()
}

// MARK: Main window and tray

const isDark = () => state.appearance === 'system' ? nativeTheme.shouldUseDarkColors : state.appearance === 'dark'
const overlay = () => ({ color: '#00000000', symbolColor: isDark() ? '#ffffff' : '#1b1826', height: 44 })

function showWindow() {
  if (window && !window.isDestroyed()) {
    if (window.isMinimized()) window.restore()
    window.show()
    window.focus()
    return
  }
  const area = screen.getPrimaryDisplay().workAreaSize
  window = new BrowserWindow({
    width: Math.min(1220, area.width), height: Math.min(760, area.height), minWidth: Math.min(960, area.width), minHeight: Math.min(560, area.height),
    show: false, title: 'MotionWall', icon: logo, titleBarStyle: 'hidden', titleBarOverlay: overlay(),
    backgroundColor: isDark() ? '#15121f' : '#f6f4fb',
    webPreferences: { preload, sandbox: true, spellcheck: false, autoplayPolicy: 'no-user-gesture-required' },
  })
  window.once('ready-to-show', () => window.show())
  for (const name of ['show', 'hide', 'minimize', 'restore']) window.on(name, () => publish())
  window.webContents.setWindowOpenHandler(() => ({ action: 'deny' }))
  window.webContents.on('will-navigate', event => event.preventDefault())
  window.loadURL('motionwall://app/ui/index.html')
}

function updateTray() {
  tray?.setContextMenu(Menu.buildFromTemplate([
    { label: t('open'), click: showWindow },
    { label: t(paused ? 'resumeAll' : 'pauseAll'), click: () => setPaused(!paused) },
    ...(state.wallpapers.length ? [{
      label: t('useOnAll'),
      submenu: state.wallpapers.map(w => ({
        label: w.name.replaceAll('&', '&&'),
        click: () => {
          const next = structuredClone(state)
          setEverywhere(next, w.id)
          setState(next)
          publish({ state })
        },
      })),
    }] : []),
    { type: 'separator' },
    { label: t('quit'), click: () => app.quit() },
  ]))
}

// MARK: Requests from the main window

async function choose(options) {
  const { canceled, filePaths } = await dialog.showOpenDialog(window, options)
  return canceled ? [] : filePaths
}
const pictures = ['jpg', 'jpeg', 'png', 'webp', 'avif', 'bmp', 'heic', 'heif', 'gif', 'apng']
const videos = ['mp4', 'm4v', 'mov', 'webm', 'mkv']

const requests = {
  start: async () => ({
    state, problem, paused, displays: displays(), systemIsDark: nativeTheme.shouldUseDarkColors, visible: isShown(), version: app.getVersion(),
    os: isWindows ? 'Windows' : 'Linux', languages: app.getPreferredSystemLanguages(),
    update: updater.status,
    login: await platform.loginItem.get(), lockInUse: await platform.lockScreen.inUse(),
  }),
  setState: next => {
    const look = isDark()
    setState(next)
    if (isDark() !== look) window?.setTitleBarOverlay(overlay())
  },
  setPaused,
  chooseFiles: (photosOnly, multiple) => choose({
    properties: ['openFile', ...(multiple ? ['multiSelections'] : [])],
    filters: [{ name: t('chooseFile'), extensions: photosOnly ? pictures : [...videos, ...pictures] }],
  }),
  choosePage: async () => {
    const [file] = await choose({ properties: ['openFile'], filters: [{ name: 'HTML', extensions: ['html', 'htm'] }] })
    return file ? pathToFileURL(file).href : null
  },
  fileAddress: file => pathToFileURL(file).href,
  importFile, saveVideo, discard, snapshot,
  applyLockScreen: async bytes => {
    await fs.mkdir(folders.lockScreen, { recursive: true })
    // A new name each time: some systems ignore a changed file under the same name.
    const picture = path.join(folders.lockScreen, `picture-${Date.now()}.jpg`)
    await fs.writeFile(picture, bytes)
    await platform.lockScreen.apply(picture)
    for (const name of await fs.readdir(folders.lockScreen)) {
      if (name.startsWith('picture-') && name !== path.basename(picture)) await fs.rm(path.join(folders.lockScreen, name))
    }
  },
  restoreLockScreen: () => platform.lockScreen.restore(),
  setLogin: async on => {
    await platform.loginItem.set(on)
    return platform.loginItem.get()
  },
  checkUpdate: () => updater.check(),
  installUpdate: () => updater.install(),
  openDownloads: () => shell.openExternal(releasePage),
  openSource: () => shell.openExternal('https://github.com/Yucheng0208/MotionWall'),
}
const call = (name, ...args) => requests[name](...args)

ipcMain.handle('call', async (event, name, ...args) => {
  if (event.sender !== window?.webContents || !Object.hasOwn(requests, name)) throw new Error('Not allowed')
  return call(name, ...args)
})
