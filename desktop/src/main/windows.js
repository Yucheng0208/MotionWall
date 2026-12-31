// Windows: places windows behind the desktop icons and reads power and window state.
import { app, screen } from 'electron'
import { execFile } from 'node:child_process'
import fs from 'node:fs/promises'
import path from 'node:path'
import { promisify } from 'node:util'
import koffi from 'koffi'
import { folders } from './files.js'

const run = promisify(execFile)
const user32 = koffi.load('user32.dll'), kernel32 = koffi.load('kernel32.dll'), dwmapi = koffi.load('dwmapi.dll')

koffi.struct('POINT', { x: 'int32', y: 'int32' })
koffi.struct('RECT', { left: 'int32', top: 'int32', right: 'int32', bottom: 'int32' })
koffi.struct('SYSTEM_POWER_STATUS', { ac: 'uint8', battery: 'uint8', percent: 'uint8', saver: 'uint8', left: 'uint32', full: 'uint32' })

// Window handles are declared as integers: they are only compared and passed on.
const FindWindow = user32.func('intptr __stdcall FindWindowW(str16 cls, str16 title)')
const FindWindowEx = user32.func('intptr __stdcall FindWindowExW(intptr parent, intptr after, str16 cls, str16 title)')
const SendMessageTimeout = user32.func('intptr __stdcall SendMessageTimeoutW(intptr w, uint32 msg, uintptr wp, intptr lp, uint32 flags, uint32 ms, void *result)')
const GetWindowLong = user32.func('intptr __stdcall GetWindowLongPtrW(intptr w, int index)')
const SetWindowLong = user32.func('intptr __stdcall SetWindowLongPtrW(intptr w, int index, intptr value)')
const SetLayered = user32.func('bool __stdcall SetLayeredWindowAttributes(intptr w, uint32 key, uint8 alpha, uint32 flags)')
const SetParent = user32.func('intptr __stdcall SetParent(intptr child, intptr parent)')
const GetParent = user32.func('intptr __stdcall GetAncestor(intptr w, uint32 flags)')
const SetWindowPos = user32.func('bool __stdcall SetWindowPos(intptr w, intptr after, int x, int y, int cx, int cy, uint32 flags)')
const ScreenToClient = user32.func('bool __stdcall ScreenToClient(intptr w, _Inout_ POINT *p)')
const GetWindow = user32.func('intptr __stdcall GetWindow(intptr w, uint32 cmd)')
const GetTopWindow = user32.func('intptr __stdcall GetTopWindow(intptr w)')
const IsWindow = user32.func('bool __stdcall IsWindow(intptr w)')
const IsWindowVisible = user32.func('bool __stdcall IsWindowVisible(intptr w)')
const IsIconic = user32.func('bool __stdcall IsIconic(intptr w)')
const GetClassName = user32.func('int __stdcall GetClassNameW(intptr w, _Out_ uint16 *name, int max)')
const SystemParametersInfo = user32.func('bool __stdcall SystemParametersInfoW(uint32 action, uint32 p, void *v, uint32 flags)')
const GetFrame = dwmapi.func('int __stdcall DwmGetWindowAttribute(intptr w, uint32 attribute, _Out_ RECT *r, uint32 size)')
const GetCloaked = dwmapi.func('int __stdcall DwmGetWindowAttribute(intptr w, uint32 attribute, _Out_ uint32 *v, uint32 size)')
const GetPower = kernel32.func('bool __stdcall GetSystemPowerStatus(_Out_ SYSTEM_POWER_STATUS *s)')

const GWL_STYLE = -16, GWL_EXSTYLE = -20
const WS_CHILD = 0x40000000, WS_POPUP = 0x80000000
const WS_EX_TRANSPARENT = 0x20, WS_EX_LAYERED = 0x80000, WS_EX_NOREDIRECTIONBITMAP = 0x200000
const SWP_NOSIZE = 1, SWP_NOMOVE = 2, SWP_NOACTIVATE = 0x10, SWP_FRAMECHANGED = 0x20

const handleOf = window => Number(window.getNativeWindowHandle().readBigUInt64LE())
const has = (value, flag) => (BigInt(value) & BigInt(flag)) !== 0n

/** Finds the layer between the wallpaper and the icons, and asks Explorer to create it if needed. */
function findLayer() {
  const progman = Number(FindWindow('Progman', null))
  if (!progman) return null
  SendMessageTimeout(progman, 0x052c, 0xd, 1, 0, 1000, null)
  if (has(GetWindowLong(progman, GWL_EXSTYLE), WS_EX_NOREDIRECTIONBITMAP)) {
    // Windows 11 24H2 and later: icons, our windows and the wallpaper are siblings inside Progman.
    const icons = Number(FindWindowEx(progman, 0, 'SHELLDLL_DefView', null))
    if (icons) return { parent: progman, icons, wallpaper: Number(FindWindowEx(progman, 0, 'WorkerW', null)) }
  }
  // Earlier versions: the WorkerW that follows the one holding the icons.
  for (let w = 0; (w = Number(FindWindowEx(0, w, null, null)));) {
    if (!Number(FindWindowEx(w, 0, 'SHELLDLL_DefView', null))) continue
    const parent = Number(FindWindowEx(0, w, 'WorkerW', null))
    if (parent) return { parent, icons: 0, wallpaper: 0 }
  }
  return null
}

const parents = new WeakMap()

/** Puts a wallpaper window behind the icons and over `display`. Safe to repeat. */
export function place(window, display) {
  const handle = handleOf(window)
  const r = screen.dipToScreenRect(null, display.bounds)
  let layer = parents.get(window)
  if (!layer || !isPlaced(window)) {
    layer = findLayer()
    if (!layer) {
      // No Explorer: stay below every other window.
      SetWindowPos(handle, 1, r.x, r.y, r.width, r.height, SWP_NOACTIVATE)
      return false
    }
    const style = BigInt(GetWindowLong(handle, GWL_STYLE)) & 0xffffffffn
    SetWindowLong(handle, GWL_STYLE, Number((style & ~BigInt(WS_POPUP)) | BigInt(WS_CHILD)))
    if (layer.icons) {
      SetWindowLong(handle, GWL_EXSTYLE, Number(BigInt(GetWindowLong(handle, GWL_EXSTYLE)) | BigInt(WS_EX_LAYERED)))
      SetLayered(handle, 0, 255, 2)
    }
    SetParent(handle, layer.parent)
    parents.set(window, layer)
  }
  const origin = { x: r.x, y: r.y }
  ScreenToClient(layer.parent, origin)
  SetWindowPos(handle, layer.icons, origin.x, origin.y, r.width, r.height, SWP_NOACTIVATE | SWP_FRAMECHANGED)
  if (layer.wallpaper) SetWindowPos(layer.wallpaper, 1, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE)
  return true
}

/** False after Explorer restarts: the layer is gone, and the window must be made again. */
export function isPlaced(window) {
  const layer = parents.get(window)
  return Boolean(layer) && IsWindow(layer.parent) && Number(GetParent(handleOf(window), 1)) === layer.parent
}

export const windowOptions = {}

/** Rectangles of ordinary windows on screen, in pixels. */
export async function openWindows() {
  const rects = []
  for (let w = Number(GetTopWindow(0)); w && rects.length < 200; w = Number(GetWindow(w, 2))) {
    if (!IsWindowVisible(w) || IsIconic(w)) continue
    // Overlays such as frame counters fill the screen but can be seen through.
    if (has(GetWindowLong(w, GWL_EXSTYLE), WS_EX_TRANSPARENT | WS_EX_LAYERED)) continue
    const name = new Uint16Array(64)
    const cls = String.fromCharCode(...name.subarray(0, GetClassName(w, name, 64)))
    if (['Progman', 'WorkerW', 'Shell_TrayWnd', 'Shell_SecondaryTrayWnd'].includes(cls)) continue
    const cloaked = [0]
    if (GetCloaked(w, 14, cloaked, 4) === 0 && cloaked[0]) continue // On another virtual desktop, or a suspended app.
    const r = {}
    if (GetFrame(w, 9, r, 16) !== 0) continue
    rects.push({ x: r.left, y: r.top, width: r.right - r.left, height: r.bottom - r.top })
  }
  return rects
}
export const workArea = display => screen.dipToScreenRect(null, display.workArea)

export async function power() {
  const s = {}
  if (!GetPower(s)) return {}
  const hasBattery = s.battery !== 255 && !(s.battery & 128)
  return {
    lowPowerMode: s.saver === 1,
    onBattery: hasBattery && s.ac === 0,
    batteryPercent: hasBattery && s.percent <= 100 ? s.percent : null,
  }
}

/** Draws the system wallpaper again where our windows were. */
export function cleanUp() { SystemParametersInfo(20, 0, null, 0) }

// MARK: Lock Screen

const script = `
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$methods = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$ofResult = ($methods | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation\`1' })[0]
$ofAction = ($methods | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
[Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime] | Out-Null
[Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime] | Out-Null
if ($env:MW_BACKUP) {
  $in = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead([Windows.System.UserProfile.LockScreen]::GetImageStream())
  $out = [System.IO.File]::Create($env:MW_BACKUP)
  try { $in.CopyTo($out) } finally { $out.Dispose(); $in.Dispose() }
}
$open = $ofResult.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null, @([Windows.Storage.StorageFile]::GetFileFromPathAsync($env:MW_PICTURE)))
$open.Wait()
$ofAction.Invoke($null, @([Windows.System.UserProfile.LockScreen]::SetImageFileAsync($open.Result))).Wait()
`
const backup = () => path.join(folders.lockScreen, 'original.jpg')
const exists = file => fs.access(file).then(() => true, () => false)

async function setPicture(picture, saveTo) {
  const shell = path.join(process.env.SystemRoot ?? 'C:\\Windows', 'System32\\WindowsPowerShell\\v1.0\\powershell.exe')
  const encoded = Buffer.from(script, 'utf16le').toString('base64')
  await run(shell, ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', encoded],
    { windowsHide: true, timeout: 60_000, env: { ...process.env, MW_PICTURE: picture, MW_BACKUP: saveTo ?? '' } })
}

export const lockScreen = {
  inUse: () => exists(backup()),
  async apply(picture) {
    if (await exists(backup())) return setPicture(picture)
    // Only a finished copy counts as the original.
    const partial = backup() + '.part'
    await setPicture(picture, partial)
    await fs.rename(partial, backup())
  },
  async restore() {
    if (!await exists(backup())) return
    await setPicture(backup())
    await fs.rm(backup())
  },
}

// MARK: Login

const login = { args: ['--hidden'] }
export const loginItem = {
  get: async () => app.getLoginItemSettings(login).openAtLogin,
  set: async on => app.setLoginItemSettings({ ...login, openAtLogin: on }),
}
