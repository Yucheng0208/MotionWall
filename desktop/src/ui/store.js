// The main window's copy of the app's state, and everything that changes it.
import { useEffect, useState } from '/vendor/preact.js'
import * as core from '/shared/core.js'
import { resolveLanguage, text } from '/shared/i18n.js'
import { drawWallpaper, inspect } from './frames.js'

const api = window.motionwall
export const call = api.call

export const store = {
  ...await call('start'),
  pane: 'library', selection: null, draft: null, slots: [], slotOrder: [], making: null, busy: false, lockApplied: false,
}
store.error = store.problem

const listeners = new Set()
export function change(values) {
  Object.assign(store, values)
  if ('state' in values) applyLook()
  for (const listener of listeners) listener()
}
export function useStore() {
  const [, redraw] = useState(0)
  useEffect(() => {
    const listener = () => redraw(n => n + 1)
    listeners.add(listener)
    return () => listeners.delete(listener)
  }, [])
  return store
}

/** Changes a copy of the settings with `edit`, shows it and sends it to the main process. */
export function edit(change_) {
  const state = structuredClone(store.state)
  change_(state)
  change({ state })
  call('setState', state).catch(fail)
}
export const editWallpaper = (id, change_) => edit(state => {
  const wallpaper = core.findWallpaper(state, id)
  if (wallpaper) change_(wallpaper)
})

api.onUpdate(values => change(values.systemIsDark === store.systemIsDark ? values : { ...values, state: values.state ?? store.state }))

// MARK: Helpers for views

export const language = () => resolveLanguage(store.state.language, store.languages)
export const t = key => text(key, language(), store.os)
export const fail = error => { console.error(error); change({ error: String(error?.message ?? error).replace(/^Error invoking remote method '\w+': (Error: )?/, '') }) }

function applyLook() {
  const { appearance } = store.state
  document.documentElement.dataset.theme = appearance === 'system' ? store.systemIsDark ? 'dark' : 'light' : appearance
  document.documentElement.lang = language()
}
applyLook()

export const snapshot = file => call('snapshot', file)
export const context = () => ({ coordinate: core.coordinate(store.state), isDark: store.systemIsDark, snapshot })
export const primary = () => store.displays.find(d => d.isPrimary) ?? store.displays[0]
export const currentWallpaper = () => core.wallpaperFor(store.state, primary()?.id)
export const isActive = id => store.displays.some(d => core.wallpaperFor(store.state, d.id)?.id === id)
export const isPlaying = () => store.visible && !store.paused
export const lockSource = () => core.findWallpaper(store.state, store.state.lockWallpaper ?? store.state.defaultWallpaper)

// MARK: Library

const nameOf = path => path.split(/[\\/]/).pop()
const isPage = path => /\.html?$/i.test(path)

/** Copies a file into the library and checks that it plays. Returns null, with a message, when it does not. */
export async function importFile(path) {
  if (isPage(path)) {
    change({ error: t('webNoCollage') + nameOf(path) })
    return null
  }
  let copied
  try {
    copied = await call('importFile', path)
    return await inspect(copied.file, copied.type)
  } catch (error) {
    console.warn('Import:', error.message)
    if (copied) call('discard', copied.file.fileName)
    change({ error: t('unsupportedFile') + nameOf(path) })
    return null
  }
}

function append(wallpaper, everywhere = false) {
  edit(state => {
    state.wallpapers.push(wallpaper)
    if (everywhere) core.setEverywhere(state, wallpaper.id)
    else state.defaultWallpaper ??= wallpaper.id
  })
}

export async function addFiles(paths) {
  for (const path of paths) {
    if (isPage(path)) addPage(await call('fileAddress', path))
    else {
      const file = await importFile(path)
      if (file) append(core.mediaWallpaper(nameOf(path).replace(/\.[^.]+$/, ''), file))
    }
  }
}
export const addPage = address => append(core.mediaWallpaper(core.addressTitle(address), { kind: 'web', fileName: '', address }))
export const pathsOf = event => [...event.dataTransfer.files].map(api.pathOf).filter(Boolean)
export const useEverywhere = id => edit(state => core.setEverywhere(state, id))
export const chooseFiles = (photosOnly = false, multiple = true) => call('chooseFiles', photosOnly, multiple)

export async function useStarter(name) {
  if (store.making) return
  change({ making: { name, progress: 0 } })
  const worker = new Worker('/ui/starter-worker.js', { type: 'module' })
  try {
    const [width, height] = core.encodeSize(primary()?.pixels ?? [1920, 1080])
    const buffer = await new Promise((resolve, reject) => {
      worker.onerror = e => reject(new Error(e.message))
      worker.onmessage = ({ data }) => {
        if (data.error) reject(new Error(data.error))
        else if (data.buffer) resolve(data.buffer)
        else change({ making: { name, progress: data.progress } })
      }
      worker.postMessage({ name, width, height })
    })
    append(core.mediaWallpaper(t(name), await call('saveVideo', new Uint8Array(buffer))), true)
  } catch (error) {
    fail(new Error(`${t('exportFailed')}\n${error.message}`))
  } finally {
    worker.terminate()
    change({ making: null })
  }
}

// MARK: Collage

export function newCollage() {
  const draft = core.collageWallpaper(`${t('collagePrefix')} ${store.state.wallpapers.length + 1}`)
  change({ draft, slots: [], slotOrder: [], pane: 'collage' })
}
export function editCollage(wallpaper) {
  change({ draft: structuredClone(wallpaper), slots: [], slotOrder: [], pane: 'collage' })
}
export function editDraft(change_) {
  const draft = structuredClone(store.draft)
  change_(draft.source, draft)
  change({ draft })
}

export function startCollage(template) {
  newCollage()
  editDraft((_, draft) => { draft.name = t(core.templates[template].title) })
  applyTemplate(template)
}

/** Moves the draft's files into the template in order; files beyond its places stay as they are. */
export function applyTemplate(name) {
  const places = core.templateSlots(name)
  editDraft(source => {
    source.cells = source.cells.map((cell, i) => places[i] ? { ...cell, ...places[i] } : cell)
    source.background = core.templates[name].background
  })
  change({ slots: places.slice(store.draft.source.cells.length), slotOrder: places.map(p => p.id) })
}

/** Fills the given template place, or the next empty one. Returns the new cell's id, or null when none is left. */
function fillSlot(id, file) {
  const place = store.slots.find(s => s.id === id) ?? store.slots[0]
  if (!place) return null
  editDraft(({ cells }) => cells.splice(core.insertionIndex(place.id, store.slotOrder, cells), 0, core.newCell(file, place)))
  change({ slots: store.slots.filter(s => s !== place) })
  return place.id
}

/** Returns the id of the last cell added. */
export async function addToCollage(paths, slot = null) {
  const draftID = store.draft.id
  let selected = null
  for (const path of paths) {
    const file = await importFile(path)
    // The user may have opened another collage while a large file was being read.
    if (!file || store.draft.id !== draftID) continue
    selected = fillSlot(slot, file)
    slot = null
    if (selected) continue
    const offset = store.draft.source.cells.length % 6 * 0.06
    const cell = core.newCell(file, { frame: core.clampCell({ x: 0.05 + offset, y: 0.05 + offset, width: 0.45, height: 0.45 }) })
    editDraft(({ cells }) => cells.push(cell))
    selected = cell.id
  }
  return selected
}

export function saveDraft(apply) {
  const draft = structuredClone(store.draft)
  draft.name = draft.name.trim() || t('collagePrefix')
  edit(state => {
    const index = state.wallpapers.findIndex(w => w.id === draft.id)
    if (index < 0) state.wallpapers.push(draft)
    else state.wallpapers[index] = draft
    if (apply) core.setEverywhere(state, draft.id)
  })
}

// MARK: Lock Screen

async function lockTask(work) {
  if (store.busy) return
  change({ busy: true, lockApplied: false })
  try {
    await work()
  } catch (error) {
    console.error(error)
    change({ error: `${t('lockFailed')}\n${error.message.split('\n')[0].slice(0, 300)}` })
  } finally {
    change({ busy: false })
  }
}

export const applyLock = () => lockTask(async () => {
  const canvas = new OffscreenCanvas(...(primary()?.pixels ?? [1920, 1080]))
  const wallpaper = lockSource()
  await drawWallpaper(canvas, wallpaper, store.state.lockFrame, context(), core.isSingleHEIC(wallpaper))
  const picture = await canvas.convertToBlob({ type: 'image/jpeg', quality: 0.95 })
  await call('applyLockScreen', new Uint8Array(await picture.arrayBuffer()))
  change({ lockApplied: true, lockInUse: true })
})
export const restoreLock = () => lockTask(async () => {
  await call('restoreLockScreen')
  change({ lockInUse: false })
  edit(state => { state.lockMode = 'off' })
})
