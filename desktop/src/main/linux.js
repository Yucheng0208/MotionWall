// Linux: desktop windows, open windows (X11), power and the Lock Screen of the common desktops.
import { app } from 'electron'
import { execFile } from 'node:child_process'
import fs from 'node:fs/promises'
import os from 'node:os'
import path from 'node:path'
import { pathToFileURL } from 'node:url'
import { promisify } from 'node:util'
import x11 from 'x11'
import { folders } from './files.js'

const exec = promisify(execFile)
const run = async (command, ...args) => (await exec(command, args, { timeout: 5000 })).stdout.trim()
const exists = file => fs.access(file).then(() => true, () => false)

/** Window managers keep this type below everything else and on every workspace. */
export const windowOptions = { type: 'desktop' }

export function place(window, display) {
  window.setBounds(display.bounds)
  window.setVisibleOnAllWorkspaces(true)
  // Clicks reach the system's own desktop below.
  window.setIgnoreMouseEvents(true)
  return true
}
export const isPlaced = () => true
export const cleanUp = () => {}

// MARK: Open windows

let connection

function connect() {
  return new Promise((resolve, reject) => {
    const client = x11.createClient((error, display) => {
      if (error) return reject(error)
      const X = display.client
      const call = (name, ...args) => new Promise((done, fail) => X[name](...args, (e, value) => e ? fail(e) : done(value)))
      const atoms = {}
      const atom = async name => atoms[name] ??= await call('InternAtom', false, name)
      const property = async (id, name) => {
        const { data } = await call('GetProperty', 0, id, await atom(name), 0, 0, 10_000)
        return Array.from({ length: data.length >> 2 }, (_, i) => data.readUInt32LE(i * 4))
      }
      resolve({ root: display.screen[0].root, call, atom, property })
    })
    client.on('error', error => { connection = null; reject(error) })
    client.on('end', () => { connection = null })
  })
}

/** Rectangles of ordinary windows on the current workspace, in pixels. On Wayland only X11 apps can be seen. */
export async function openWindows() {
  if (!process.env.DISPLAY) return []
  connection ??= connect()
  const pending = connection
  let x
  try { x = await pending } catch (error) { connection = null; throw error }
  const [workspace] = await x.property(x.root, '_NET_CURRENT_DESKTOP')
  const rects = await Promise.all((await x.property(x.root, '_NET_CLIENT_LIST')).map(async id => {
    try {
      const [states, kinds, [on], frame, shadow] = await Promise.all(
        ['_NET_WM_STATE', '_NET_WM_WINDOW_TYPE', '_NET_WM_DESKTOP', '_NET_FRAME_EXTENTS', '_GTK_FRAME_EXTENTS'].map(name => x.property(id, name)))
      if (states.includes(await x.atom('_NET_WM_STATE_HIDDEN'))) return null
      if (kinds.includes(await x.atom('_NET_WM_WINDOW_TYPE_DESKTOP')) || kinds.includes(await x.atom('_NET_WM_WINDOW_TYPE_DOCK'))) return null
      if (on !== undefined && workspace !== undefined && on !== 0xffffffff && on !== workspace) return null
      const size = await x.call('GetGeometry', id)
      const at = await x.call('TranslateCoordinates', id, x.root, 0, 0)
      const [left, right, top, bottom] = [0, 1, 2, 3].map(i => (frame[i] ?? 0) - (shadow[i] ?? 0))
      return { x: at.destX - left, y: at.destY - top, width: size.width + left + right, height: size.height + top + bottom }
    } catch { return null } // Closed while we were looking.
  }))
  return rects.filter(Boolean)
}

export function workArea(display) {
  const { x, y, width, height } = display.workArea, s = display.scaleFactor
  return { x: x * s, y: y * s, width: width * s, height: height * s }
}

// MARK: Power

const supplies = '/sys/class/power_supply'

export async function power() {
  const conditions = { lowPowerMode: false, onBattery: false, batteryPercent: null }
  for (const name of await fs.readdir(supplies).catch(() => [])) {
    const read = key => fs.readFile(path.join(supplies, name, key), 'utf8').then(s => s.trim(), () => '')
    // "Device" batteries belong to mice and headsets.
    if (await read('type') !== 'Battery' || await read('scope') === 'Device') continue
    conditions.onBattery ||= await read('status') === 'Discharging'
    const percent = parseInt(await read('capacity'), 10)
    if (Number.isFinite(percent)) conditions.batteryPercent = Math.min(percent, conditions.batteryPercent ?? 100)
  }
  conditions.lowPowerMode = await run('powerprofilesctl', 'get').catch(() => '') === 'power-saver'
  if (process.env.XDG_SESSION_ID) {
    conditions.inactive = await run('loginctl', 'show-session', process.env.XDG_SESSION_ID, '-p', 'LockedHint', '--value').catch(() => '') === 'yes'
  }
  return conditions
}

// MARK: Lock Screen

const desktops = () => (process.env.XDG_CURRENT_DESKTOP ?? '').toLowerCase().split(':')

/** The settings that hold the picture: [schema, key, takes an address instead of a path]. */
function pictureSettings() {
  const is = (...names) => desktops().some(d => names.includes(d))
  if (is('gnome', 'ubuntu', 'unity', 'pop', 'budgie')) {
    return [['org.gnome.desktop.background', 'picture-uri', true], ['org.gnome.desktop.background', 'picture-uri-dark', true],
      ['org.gnome.desktop.screensaver', 'picture-uri', true]]
  }
  if (is('x-cinnamon', 'cinnamon')) return [['org.cinnamon.desktop.background', 'picture-uri', true]]
  if (is('mate')) return [['org.mate.background', 'picture-filename', false]]
  return null
}

const kde = ['--file', 'kscreenlockerrc', '--group', 'Greeter']
const kdeKeys = [[[], 'WallpaperPlugin'], [['--group', 'Wallpaper', '--group', 'org.kde.image', '--group', 'General'], 'Image']]
async function kdeTool(kind) {
  for (const version of ['6', '5']) {
    try {
      await run(`k${kind}config${version}`, '--help')
      return `k${kind}config${version}`
    } catch { /* Try the older one. */ }
  }
  throw new Error('KDE configuration tools were not found.')
}

const backup = () => path.join(folders.lockScreen, 'original.json')

export const lockScreen = {
  inUse: () => exists(backup()),

  async apply(picture) {
    const first = !await exists(backup())
    const save = values => fs.writeFile(backup(), JSON.stringify(values))
    const settings = pictureSettings()
    const address = pathToFileURL(picture).href
    if (settings) {
      const values = []
      for (const [schema, key, isAddress] of settings) {
        // Older versions do not have every key.
        const value = await run('gsettings', 'get', schema, key).catch(() => null)
        if (value !== null) values.push({ schema, key, value, next: isAddress ? address : picture })
      }
      if (!values.length) throw new Error('gsettings has no wallpaper settings.')
      if (first) await save(values.map(({ schema, key, value }) => ({ schema, key, value })))
      for (const { schema, key, next } of values) await run('gsettings', 'set', schema, key, next)
    } else if (desktops().includes('kde')) {
      const [read, write] = [await kdeTool('read'), await kdeTool('write')]
      if (first) {
        await save(await Promise.all(kdeKeys.map(async ([group, key]) => ({ group, key, value: await run(read, ...kde, ...group, '--key', key) }))))
      }
      await run(write, ...kde, ...kdeKeys[0][0], '--key', kdeKeys[0][1], 'org.kde.image')
      await run(write, ...kde, ...kdeKeys[1][0], '--key', kdeKeys[1][1], address)
    } else {
      throw new Error(`Unsupported desktop: ${process.env.XDG_CURRENT_DESKTOP || 'unknown'}`)
    }
  },

  async restore() {
    if (!await exists(backup())) return
    for (const { schema, group, key, value } of JSON.parse(await fs.readFile(backup(), 'utf8'))) {
      if (schema) await run('gsettings', 'set', schema, key, value)
      else await run(await kdeTool('write'), ...kde, ...group, '--key', key, ...(value ? [value] : ['--delete', '']))
    }
    await fs.rm(backup())
  },
}

// MARK: Login

const autostart = () => path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), '.config'), 'autostart/motionwall.desktop')
/** An AppImage runs from a temporary folder, so its own file is what must be started. */
export const executable = () => process.env.APPIMAGE || process.execPath

export const loginItem = {
  get: () => exists(autostart()),
  async set(on) {
    if (!on) return fs.rm(autostart(), { force: true })
    // In Exec, these characters need a backslash inside quotes, and % is doubled.
    const quote = s => `"${s.replace(/[\\"`$]/g, '\\$&').replaceAll('\\', '\\\\').replaceAll('%', '%%')}"`
    const command = [executable(), ...(app.isPackaged ? [] : [app.getAppPath()]), '--hidden'].map(quote).join(' ')
    await fs.mkdir(path.dirname(autostart()), { recursive: true })
    await fs.writeFile(autostart(), `[Desktop Entry]\nType=Application\nName=MotionWall\nExec=${command}\nTerminal=false\nX-GNOME-Autostart-enabled=true\n`)
  },
}
