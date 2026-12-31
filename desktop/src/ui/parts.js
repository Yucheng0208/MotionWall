// Small pieces used on several pages.
import { html, useEffect, useRef, useState } from '/vendor/preact.js'
import { category, isSingleHEIC, sourceFiles, templates } from '/shared/core.js'
import { clipLength, drawWallpaper } from './frames.js'
import { drawStarter, loop } from './starters.js'
import { context, isPlaying, store, t } from './store.js'
import { WallpaperView } from './wallpaper-view.js'

const icons = {
  library: 'M3 6a2 2 0 0 1 2-2h11a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM3 14l4-4 4 4 2-2 5 5M21 8v10a2 2 0 0 1-2 2H7M14 8h.01',
  collage: 'M3 4h8v7H3zM15 4h6v11h-6zM3 15h8v5H3zM15 19h6v1h-6z',
  displays: 'M3 4h18v12H3zM8 20h8M12 16v4',
  lockScreen: 'M5 11h14v10H5zM8 11V7a4 4 0 0 1 8 0v4',
  settings: 'M4 7h9M19 7h1M4 17h1M11 17h9M16 4v6M8 14v6',
  play: 'M7 4l13 8-13 8z', pause: 'M7 4h3v16H7zM14 4h3v16h-3z',
  plus: 'M12 5v14M5 12h14', close: 'M6 6l12 12M18 6L6 18', check: 'M4 12l5 5L20 6', search: 'M10 4a6 6 0 1 0 0 12 6 6 0 0 0 0-12zM15 15l5 5',
  sliders: 'M4 7h9M19 7h1M4 17h1M11 17h9M16 4v6M8 14v6',
  all: 'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z',
  video: 'M3 5h18v14H3zM7 5v14M17 5v14M3 10h4M3 14h4M17 10h4M17 14h4',
  animatedImage: 'M3 8h13v13H3zM7 8V4h13v13h-4', dynamicHEIC: 'M12 8a5 5 0 0 1 5 5H7a5 5 0 0 1 5-5zM12 2v2M4 6l1.5 1.5M20 6l-1.5 1.5M2 13h2M20 13h2M3 18h18M7 21h10',
  image: 'M3 4h18v16H3zM3 16l5-5 5 5 3-3 5 5M16 8h.01', web: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c5 5 5 13 0 18M12 3c-5 5-5 13 0 18',
  none: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM6 6l12 12', back: 'M9 6L4 11l5 5M4 11h11a5 5 0 0 1 0 10h-3',
  person: 'M12 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM4 21a8 8 0 0 1 16 0', down: 'M12 4v14M6 12l6 6 6-6',
  leaf: 'M5 19C4 9 10 4 20 4c0 10-5 16-13 14M5 21c1-5 4-8 9-10', sun: 'M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2',
}
export const Icon = ({ name, size = 18, filled }) => html`
  <svg class="icon" width=${size} height=${size} viewBox="0 0 24 24" fill=${filled ? 'currentColor' : 'none'} stroke="currentColor"
    stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d=${icons[name]} /></svg>`

export const kinds = { video: 'kindVideo', animatedImage: 'kindGIF', dynamicHEIC: 'kindHEIC', image: 'kindPhoto', web: 'kindWeb', collage: 'collage' }
export const Badge = ({ wallpaper }) => {
  const kind = category(wallpaper)
  return html`<span class="badge"><${Icon} name=${kind} size="12" />${t(kinds[kind])}</span>`
}

/** Plays a wallpaper inside the app. */
export function Preview({ wallpaper, playing = isPlaying() }) {
  const root = useRef(), view = useRef()
  useEffect(() => {
    view.current = new WallpaperView(root.current)
    return () => view.current.stop()
  }, [])
  const { latitude, longitude } = store.state
  useEffect(() => view.current.show(wallpaper, playing ? 'play' : 'pause', context()), [wallpaper, playing, latitude, longitude, store.systemIsDark])
  return html`<div class="preview" ref=${root} />`
}

/** A rendered still of a wallpaper. */
export function Still({ wallpaper, seconds = 0 }) {
  const canvas = useRef()
  const [ready, setReady] = useState(false)
  const key = JSON.stringify([wallpaper.source, wallpaper.scaling, seconds, store.systemIsDark])
  useEffect(() => {
    let stopped = false
    const timer = setTimeout(async () => {
      const next = new OffscreenCanvas(640, 400)
      await drawWallpaper(next, wallpaper, seconds, context(), isSingleHEIC(wallpaper) && seconds > 0)
      if (stopped || !canvas.current) return
      canvas.current.getContext('2d').drawImage(next, 0, 0)
      setReady(true)
    }, ready ? 80 : 0) // Skip frames while a slider moves.
    return () => { stopped = true; clearTimeout(timer) }
  }, [key])
  return html`<div class="still">${!ready && html`<span class="spinner" />`}<canvas ref=${canvas} width="640" height="400" hidden=${!ready} /></div>`
}

/** Picks one frame of a video, GIF, dynamic HEIC or collage. */
export function FramePicker({ wallpaper, seconds, onChange, disabled }) {
  const [length, setLength] = useState(0)
  const key = JSON.stringify(wallpaper.source)
  useEffect(() => {
    let stopped = false
    const files = sourceFiles(wallpaper).filter(f => isSingleHEIC(wallpaper) || f.kind !== 'dynamicHEIC')
    Promise.all(files.map(f => clipLength(f).catch(() => 0))).then(all => {
      if (stopped) return
      const longest = Math.max(0, ...all)
      setLength(longest)
      if (seconds > longest) onChange(0)
    })
    return () => { stopped = true }
  }, [key])
  if (!length) return null
  const whole = isSingleHEIC(wallpaper)
  return html`<label class="frame-picker">
    <input type="range" min="0" max=${length} step=${whole ? 1 : 0.01} value=${seconds} disabled=${disabled} aria-label=${t('frame')}
      onInput=${e => onChange(Number(e.target.value))} />
    <output>${whole ? `${seconds + 1} / ${length + 1}` : `${seconds.toFixed(2)} s`}</output></label>`
}

/** A built-in wallpaper in motion, drawn small and scaled up. */
export function StarterPreview({ name, playing }) {
  const canvas = useRef()
  useEffect(() => {
    const c = canvas.current.getContext('2d', { alpha: false })
    const { width, height } = canvas.current, start = performance.now()
    let request, last = 0
    const draw = now => {
      if (now - last > 40) {
        last = now
        drawStarter(c, name, width, height, (now - start) / 1000 % loop)
      }
      request = requestAnimationFrame(draw)
    }
    if (playing) request = requestAnimationFrame(draw)
    else drawStarter(c, name, width, height, 0)
    return () => cancelAnimationFrame(request)
  }, [name, playing])
  return html`<canvas class="starter" ref=${canvas} width="480" height="300" aria-hidden="true" />`
}

const blocks = ['#af52de,#5856d6', '#ff2d6f,#ff9500', '#32ade6,#007aff', '#00c7be,#30b0c7', '#ffcc00,#ff9500']

export const TemplateCard = ({ name, onClick }) => {
  const { background, slots, title } = templates[name]
  return html`<button class="card template" onClick=${onClick}>
    <span class="wide" style=${{ background }}>${slots.map(({ frame: f, rotation, cornerRadius }, i) => html`
      <i style=${{ left: `${f.x * 100}%`, top: `${f.y * 100}%`, width: `${f.width * 100}%`, height: `${f.height * 100}%`, transform: `rotate(${rotation}deg)` }}>
        <b style=${{ background: `linear-gradient(135deg, ${blocks[i % 5]})`, borderRadius: `${cornerRadius * 100}cqmin` }} /></i>`)}</span>
    <span class="caption">${t(title)}</span></button>`
}

export const Select = ({ label, value, options, onChange, disabled }) => html`<label class="row"><span>${label}</span>
  <select value=${value} disabled=${disabled} onChange=${e => onChange(e.target.value)}>
    ${options.map(([id, name]) => html`<option value=${id} selected=${id === value}>${name}</option>`)}</select></label>`

export const ScalingSelect = ({ value, onChange }) =>
  html`<${Select} label=${t('scaling')} value=${value} onChange=${onChange}
    options=${[['fill', t('fill')], ['fit', t('fit')], ['stretch', t('stretch')], ['center', t('center')]]} />`

export const Toggle = ({ label, value, onChange }) => html`<label class="row"><span>${label}</span>
  <input type="checkbox" role="switch" checked=${value} onChange=${e => onChange(e.target.checked)} /></label>`

/** Highlights while files are dragged over it, and passes on their paths. */
export function useDrop(onPaths, pathsOf) {
  const [depth, setDepth] = useState(0)
  return [depth > 0, {
    onDragEnter: e => { e.preventDefault(); setDepth(d => d + 1) },
    onDragLeave: () => setDepth(d => Math.max(0, d - 1)),
    onDragOver: e => e.preventDefault(),
    onDrop: e => { e.preventDefault(); e.stopPropagation(); setDepth(0); onPaths(pathsOf(e)) },
  }]
}
