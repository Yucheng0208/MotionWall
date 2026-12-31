import { html, render, useEffect, useState } from '/vendor/preact.js'
import { category, findWallpaper, limit, mediaWallpaper, parseAddress, removeWallpaper, templates, wallpaperFor, webPage } from '/shared/core.js'
import { languages } from '/shared/i18n.js'
import { CollagePage, CollageTools } from './collage.js'
import { Badge, FramePicker, Icon, kinds, Preview, ScalingSelect, Select, StarterPreview, Still, TemplateCard, Toggle, useDrop } from './parts.js'
import { starters } from './starters.js'
import {
  addFiles, addPage, applyLock, call, change, chooseFiles, currentWallpaper, edit, editCollage, editWallpaper, fail, importFile, isActive, isPlaying,
  language, lockSource, newCollage, pathsOf, restoreLock, startCollage, store, t, useEverywhere, useStarter, useStore,
} from './store.js'

const titles = () => ({ library: t('library'), collage: t('collage'), displays: t('displays'), lockScreen: t('lockScreen'), settings: t('settings') })
const togglePause = () => call('setPaused', !store.paused)
const add = async () => addFiles(await chooseFiles())

function App() {
  const { pane, error } = useStore()
  const [addingPage, setAddingPage] = useState(false)
  const names = titles()
  const openAddPage = () => setAddingPage(true)
  const Page = { library: LibraryPage, collage: CollagePage, displays: DisplaysPage, lockScreen: LockPage, settings: SettingsPage }[pane]
  return html`<nav>
      <div class="brand"><img src="/logo.png" alt="" />MotionWall</div>
      ${Object.entries(names).map(([id, name]) => html`<button key=${id} class=${`tab ${id} ${pane === id ? 'on' : ''}`} aria-current=${pane === id ? 'page' : undefined}
        onClick=${() => id === 'collage' && !store.draft ? newCollage() : change({ pane: id })}>
        <span class="tile"><${Icon} name=${id} size="22" /></span>${name}</button>`)}
      <${NowPlaying} />
    </nav>
    <main>
      <header><h1>${names[pane]}</h1><div class="tools">
        ${pane === 'library' && html`
          <button onClick=${openAddPage} title=${t('addWeb')} aria-label=${t('addWeb')}><${Icon} name="web" /></button>
          <button onClick=${newCollage} title=${t('newCollage')} aria-label=${t('newCollage')}><${Icon} name="collage" /></button>
          <button class="primary" onClick=${add}><${Icon} name="plus" />${t('add')}</button>`}
        ${pane === 'collage' && html`<${CollageTools} />`}</div></header>
      <${Page} key=${pane} openAddPage=${openAddPage} />
    </main>
    ${addingPage && html`<${AddPage} close=${() => setAddingPage(false)} />`}
    ${error && html`<${Dialog} close=${() => change({ error: null })}><h2>${t('error')}</h2><p class="message">${error}</p>
      <div class="buttons"><button class="primary" autofocus onClick=${() => change({ error: null })}>${t('done')}</button></div><//>`}`
}

function Dialog({ close, children }) {
  useEffect(() => {
    const onKey = e => { if (e.key === 'Escape') close() }
    addEventListener('keydown', onKey)
    return () => removeEventListener('keydown', onKey)
  }, [])
  return html`<div class="shade" onPointerDown=${e => { if (e.target === e.currentTarget) close() }}><div class="dialog" role="dialog" aria-modal="true">${children}</div></div>`
}

function NowPlaying() {
  const current = currentWallpaper()
  const action = store.paused ? t('resumeAll') : t('pauseAll')
  return html`<div class="playing">${current ? html`<${Still} wallpaper=${current} />
    <div><b>${current.name}</b><small>${store.paused ? t('pausedState') : t('nowPlaying')}</small></div>
    <button class="plain" title=${action} aria-label=${action} onClick=${togglePause}><${Icon} name=${store.paused ? 'play' : 'pause'} filled size="20" /></button>`
    : html`<${Icon} name="library" /><small>${t('noWallpaper')}</small>`}</div>`
}

function AddPage({ close }) {
  const [text, setText] = useState('')
  const address = parseAddress(text)
  const submit = e => { e.preventDefault(); if (address) { addPage(address); close() } }
  const choose = async () => { const page = await call('choosePage'); if (page) { addPage(page); close() } }
  return html`<${Dialog} close=${close}><form onSubmit=${submit}><h2>${t('addWeb')}</h2>
    <input autofocus ref=${e => e?.value === '' && e.focus()} placeholder="https://" value=${text} aria-label=${t('webAddress')} onInput=${e => setText(e.target.value)} />
    <p class="dim">${t('webHint')}</p>
    <div class="buttons"><button type="button" onClick=${choose}>${t('chooseHTML')}</button><span class="space" />
      <button type="button" onClick=${close}>${t('cancel')}</button><button class="primary" disabled=${!address}>${t('add')}</button></div></form><//>`
}

// MARK: Library

function LibraryPage({ openAddPage }) {
  const { state, selection } = store
  const [filter, setFilter] = useState(null)
  const [query, setQuery] = useState('')
  const [dropping, dropTarget] = useDrop(addFiles, pathsOf)
  const current = currentWallpaper() ?? state.wallpapers[0]
  const chosen = findWallpaper(state, selection)
  const present = Object.keys(kinds).filter(kind => state.wallpapers.some(w => category(w) === kind))
  const shown = state.wallpapers.filter(w => (!present.includes(filter) || category(w) === filter) && w.name.toLowerCase().includes(query.toLowerCase()))
  const chip = (kind, title) => html`<button class=${`chip ${(present.includes(filter) ? filter : null) === kind ? 'on' : ''}`} onClick=${() => setFilter(kind)}>
    <${Icon} name=${kind ?? 'all'} size="14" />${title}</button>`
  return html`<div class="split" ...${dropTarget}><div class="scroll">
      ${!current ? html`<${Welcome} openAddPage=${openAddPage} />` : html`<${Hero} wallpaper=${current} />
        <div class="filters">${chip(null, t('all'))}${present.map(kind => chip(kind, t(kinds[kind])))}
          <label class="search"><${Icon} name="search" size="14" /><input type="search" placeholder=${t('search')} value=${query} onInput=${e => setQuery(e.target.value)} /></label></div>
        ${shown.length ? html`<div class="grid">${shown.map(w => html`<${Card} key=${w.id} wallpaper=${w} selected=${w.id === selection} />`)}</div>`
          : html`<p class="dim empty">${t('noResults')}</p>`}`}
      <h2>${t('starters')}</h2><p class="dim">${t('startersHint')}</p>
      <div class="grid small">${starters.map(name => html`<${StarterCard} key=${name} name=${name} />`)}</div>
      <h2>${t('templateTitle')}</h2><p class="dim">${t('templateHint')}</p>
      <div class="grid small">${Object.keys(templates).map(name => html`<${TemplateCard} key=${name} name=${name} onClick=${() => startCollage(name)} />`)}</div>
    </div>
    ${chosen && html`<${Inspector} key=${chosen.id} wallpaper=${chosen} />`}
    ${dropping && html`<div class="drop"><span><${Icon} name="down" />${t('dropHint')}</span></div>`}</div>`
}

const Welcome = ({ openAddPage }) => html`<div class="hero welcome"><${StarterPreview} name="aurora" playing=${isPlaying()} />
  <img src="/logo.png" width="84" alt="" /><h2>${t('heroTitle')}</h2><p>${t('heroHint')}</p>
  <div class="ways">
    <button onClick=${add}><${Icon} name="library" size="28" /><b>${t('chooseFile')}</b><small>${t('fileCardHint')}</small></button>
    <button onClick=${openAddPage}><${Icon} name="web" size="28" /><b>${t('addWeb')}</b><small>${t('webCardHint')}</small></button>
    <button onClick=${newCollage}><${Icon} name="collage" size="28" /><b>${t('newCollage')}</b><small>${t('collageCardHint')}</small></button></div></div>`

/** The wallpaper on the main display, playing. */
function Hero({ wallpaper }) {
  const active = isActive(wallpaper.id)
  const action = store.paused ? t('resumeAll') : t('pauseAll')
  return html`<div class="hero"><${Preview} wallpaper=${wallpaper} /><${Badge} wallpaper=${wallpaper} />
    <div class="info"><div><small>${!active ? t('noWallpaper') : store.paused ? t('pausedState') : t('nowPlaying')}</small><h2>${wallpaper.name}</h2></div>
      ${active ? html`<button class="round" title=${action} aria-label=${action} onClick=${togglePause}><${Icon} name=${store.paused ? 'play' : 'pause'} filled /></button>`
        : html`<button class="primary" onClick=${() => useEverywhere(wallpaper.id)}>${t('useOnAll')}</button>`}
      <button class="round" title=${t('details')} aria-label=${t('details')} onClick=${() => change({ selection: wallpaper.id })}><${Icon} name="sliders" /></button></div></div>`
}

function Card({ wallpaper, selected }) {
  const [hovering, setHovering] = useState(false)
  const active = isActive(wallpaper.id)
  const toggle = () => change({ selection: selected ? null : wallpaper.id })
  return html`<div class=${`card wallpaper ${selected ? 'on' : ''}`} tabindex="0" role="button" aria-pressed=${selected} onClick=${toggle}
      onKeyDown=${e => { if (e.target === e.currentTarget && ['Enter', ' '].includes(e.key)) { e.preventDefault(); toggle() } }}
      onPointerEnter=${() => setHovering(true)} onPointerLeave=${() => setHovering(false)}>
    <div class="wide"><${Still} wallpaper=${wallpaper} />
      ${hovering && !webPage(wallpaper) && html`<${Preview} wallpaper=${wallpaper} playing=${true} />`}<${Badge} wallpaper=${wallpaper} />
      ${!active && html`<button class="primary use" onClick=${e => { e.stopPropagation(); useEverywhere(wallpaper.id) }}>${t('useOnAll')}</button>`}</div>
    <div class="caption"><span>${wallpaper.name}</span>${active && html`<em><${Icon} name="check" size="13" />${t('active')}</em>`}</div></div>`
}

function StarterCard({ name }) {
  const [hovering, setHovering] = useState(false)
  const { making } = store
  return html`<button class="card starter-card" disabled=${Boolean(making)} onClick=${() => useStarter(name)}
      onPointerEnter=${() => setHovering(true)} onPointerLeave=${() => setHovering(false)}>
    <span class="wide"><${StarterPreview} name=${name} playing=${hovering} /><b>${t(name)}</b>
      ${making?.name === name && html`<span class="making"><progress value=${making.progress} />${t('making')}</span>`}</span></button>`
}

function Inspector({ wallpaper }) {
  const { id, source, powerStill } = wallpaper
  const page = webPage(wallpaper)
  const set = values => editWallpaper(id, w => Object.assign(w, values))
  const choosePhoto = async () => {
    const [path] = await chooseFiles(true, false)
    const photo = path && await importFile(path)
    if (photo) set({ powerStill: { type: 'photo', photo } })
    else change({}) // Puts the old choice back.
  }
  const chooseStill = type => type === 'photo' ? choosePhoto() : set({ powerStill: type === 'frame' ? { type, seconds: 0 } : { type } })
  const stills = [['current', t('currentFrame')], ...(page ? [] : [['frame', t('chosenFrame')]]), ['photo', t('customPhoto')]]
  return html`<aside><section>
      <div class="row"><h2>${t('details')}</h2><button class="plain" title=${t('close')} aria-label=${t('close')} onClick=${() => change({ selection: null })}><${Icon} name="close" /></button></div>
      <div class="wide"><${Preview} wallpaper=${wallpaper} /></div>
      <label class="field">${t('rename')}<input value=${wallpaper.name} onInput=${e => set({ name: e.target.value })} /></label>
      ${source.type === 'collage' ? html`<button onClick=${() => editCollage(wallpaper)}>${t('edit')}</button>`
        : page ? html`<${PageSettings} page=${page} onChange=${file => set({ source: { type: 'media', file } })} />`
          : html`<${ScalingSelect} value=${wallpaper.scaling} onChange=${scaling => set({ scaling })} />`}
      <button class="primary" onClick=${() => useEverywhere(id)}>${t('useOnAll')}</button>
      <button class="danger" onClick=${() => { edit(state => removeWallpaper(state, id)); change({ selection: null }) }}>${t('delete')}</button>
    </section><section><h3>${t('powerSaving')}</h3><p>${t('powerStill')}</p>
      ${stills.map(([type, title]) => html`<label class="radio"><input type="radio" name="still" checked=${powerStill.type === type}
        onClick=${e => { if (powerStill.type !== type) { if (type === 'photo') e.preventDefault(); chooseStill(type) } }} />${title}</label>`)}
      ${powerStill.type === 'frame' && html`<div class="wide"><${Still} wallpaper=${wallpaper} seconds=${powerStill.seconds} /></div>
        <${FramePicker} wallpaper=${wallpaper} seconds=${powerStill.seconds} onChange=${seconds => set({ powerStill: { type: 'frame', seconds } })} />`}
      ${powerStill.type === 'photo' && html`<div class="wide"><${Still} wallpaper=${mediaWallpaper('', powerStill.photo)} /></div>
        <button onClick=${choosePhoto}>${t('choosePhoto')}</button>`}
      <p class="dim">${t('powerStillHint')}</p></section></aside>`
}

function PageSettings({ page, onChange }) {
  const [text, setText] = useState(page.address)
  const isFile = page.address.startsWith('file:')
  const submit = () => {
    if (text === page.address) return
    const address = parseAddress(text)
    if (address) { onChange({ ...page, address }); setText(address) } else fail(t('invalidAddress'))
  }
  return html`<label class="field">${t('webAddress')}<input value=${isFile ? decodeURIComponent(page.address.split('/').pop()) : text} readonly=${isFile}
      onInput=${e => setText(e.target.value)} onChange=${isFile ? null : submit} /></label>
    <${Select} label=${t('pageAppearance')} value=${page.pageAppearance ?? 'system'} onChange=${pageAppearance => onChange({ ...page, pageAppearance })}
      options=${[['system', t('followSystem')], ['light', t('light')], ['dark', t('dark')]]} />
    <p class="dim">${t('webHint')}</p>`
}

// MARK: Displays

function DisplaysPage() {
  const { state, displays } = store
  /** Null edits the default used by every display without its own choice. */
  const [picked, pick] = useState(null)
  const display = displays.some(d => d.id === picked) ? picked : null
  const choice = (display ? state.perDisplay[display] : state.defaultWallpaper) ?? null
  const left = Math.min(...displays.map(d => d.bounds.x)), top = Math.min(...displays.map(d => d.bounds.y))
  const width = Math.max(...displays.map(d => d.bounds.x + d.bounds.width)) - left
  const height = Math.max(...displays.map(d => d.bounds.y + d.bounds.height)) - top
  const choose = id => edit(s => {
    if (!display) s.defaultWallpaper = id
    else if (id) s.perDisplay[display] = id
    else delete s.perDisplay[display]
  })
  const option = w => {
    const on = choice === (w?.id ?? null)
    return html`<button key=${w?.id ?? 'none'} class=${`card ${on ? 'on' : ''}`} aria-pressed=${on} onClick=${() => choose(w?.id ?? null)}>
      <span class="wide">${w ? html`<${Still} wallpaper=${w} />` : html`<span class="blank"><${Icon} name=${display ? 'back' : 'none'} size="26" /></span>`}</span>
      <span class="caption"><span>${w?.name ?? (display ? t('sameAsDefault') : t('none'))}</span>${on && html`<em><${Icon} name="check" size="13" /></em>`}</span></button>`
  }
  return html`<div class="scroll"><p class="dim">${t('displaysHint')}</p>
    <div class="panel arrangement"><div style=${{ aspectRatio: `${width} / ${height}`, '--ratio': width / height }}>${displays.map(d => {
      const wallpaper = wallpaperFor(state, d.id)
      const on = display === d.id || !display && !state.perDisplay[d.id]
      return html`<button key=${d.id} class=${`monitor ${on ? 'on' : ''}`} onClick=${() => pick(d.id)} style=${{
        left: `${(d.bounds.x - left) / width * 100}%`, top: `${(d.bounds.y - top) / height * 100}%`,
        width: `${d.bounds.width / width * 100}%`, height: `${d.bounds.height / height * 100}%` }}>
        <span>${wallpaper ? html`<${Preview} wallpaper=${wallpaper} />` : html`<${Icon} name="image" size="34" />`}
          <small><b>${d.name}</b>${d.pixels.join(' × ')}</small></span></button>`
    })}</div></div>
    <div class="filters"><button class=${`chip ${display ? '' : 'on'}`} onClick=${() => pick(null)}><${Icon} name="displays" size="14" />${t('allDisplays')}</button>
      ${displays.map(d => html`<button key=${d.id} class=${`chip ${display === d.id ? 'on' : ''}`} onClick=${() => pick(d.id)}><${Icon} name="displays" size="14" />${d.name}</button>`)}</div>
    <div class="grid small">${option(null)}${state.wallpapers.map(option)}</div></div>`
}

// MARK: Lock Screen

function LockPage() {
  const { state, busy, lockApplied, lockInUse } = store
  const source = lockSource(), on = state.lockMode === 'still'
  const [now, setNow] = useState(new Date())
  useEffect(() => { const timer = setInterval(() => setNow(new Date()), 10_000); return () => clearInterval(timer) }, [])
  const mode = (id, icon, title, hint) => html`<button class=${`card mode ${state.lockMode === id ? 'on' : ''}`} disabled=${busy} aria-pressed=${state.lockMode === id}
    onClick=${() => edit(s => { s.lockMode = id })}><${Icon} name=${icon} size="22" /><b>${title}</b><small>${hint}</small></button>`
  const restore = lockInUse && html`<button class="large" disabled=${busy} onClick=${restoreLock}>${t('restoreSystem')}</button>`
  return html`<div class="scroll narrow">
    <div class="lock-mock" aria-hidden="true"><${StarterPreview} name="night" playing=${false} />
      ${on && source && html`<${Still} wallpaper=${source} seconds=${state.lockFrame} />`}
      <div class="clock"><span>${now.toLocaleDateString(language(), { weekday: 'long', month: 'long', day: 'numeric' })}</span>
        <b>${now.toLocaleTimeString(language(), { hour: 'numeric', minute: '2-digit', hour12: false })}</b></div>
      <div class="user"><${Icon} name="person" size="30" /><i /></div></div>
    <div class="modes">${mode('off', 'lockScreen', t('lockOff'), t('lockOffHint'))}${mode('still', 'image', t('lockStill'), t('lockStillHint'))}</div>
    ${on ? html`<div class="panel">
      <${Select} label=${t('lockSource')} value=${state.lockWallpaper ?? ''} disabled=${busy} onChange=${id => edit(s => { s.lockWallpaper = id || null })}
        options=${[['', t('sameAsDefault')], ...state.wallpapers.map(w => [w.id, w.name])]} />
      ${source && html`<${FramePicker} wallpaper=${source} seconds=${state.lockFrame} disabled=${busy} onChange=${v => edit(s => { s.lockFrame = v })} />`}
      <div class="buttons"><button class="primary large" disabled=${busy || !source} onClick=${applyLock}>${busy ? html`<span class="spinner" />` : t('apply')}</button>${restore}</div>
      ${lockApplied && html`<p class="good"><${Icon} name="check" size="15" />${t('lockApplied')}</p>`}</div>` : restore}
    <p class="dim">${t('lockExplain')}</p></div>`
}

// MARK: Settings

/** Checks for a new version, downloads it, and then offers to restart into it. */
function UpdateRow() {
  const { phase, version, progress } = store.update
  const isBusy = ['checking', 'downloading', 'installing'].includes(phase)
  const status = {
    checking: t('checkingUpdates'), current: t('upToDate'), downloading: t('downloadingUpdate'), installing: t('installingUpdate'),
    ready: t('newVersion') + version, manual: t('newVersion') + version, failed: t('updateFailed'),
  }[phase]
  return html`<div class="update"><span role="status">${status}</span>
    ${isBusy && html`<progress value=${phase === 'downloading' ? progress : undefined} />`}
    ${phase === 'failed' && html`<button onClick=${() => call('openDownloads')}>${t('openDownloadPage')}</button>`}
    ${phase === 'ready' ? html`<button class="primary large" onClick=${() => call('installUpdate')}>${t('restartToUpdate')}</button>`
      : phase === 'manual' ? html`<button class="primary large" onClick=${() => call('openDownloads')}>${t('openDownloadPage')}</button>`
      : html`<button class="primary large" disabled=${isBusy} onClick=${() => call('checkUpdate')}>${t('checkUpdates')}</button>`}</div>`
}

function SettingsPage() {
  const { state: { power, appearance, latitude, longitude, language: chosen }, login } = store
  const setPower = values => edit(s => Object.assign(s.power, values))
  const setLogin = async on => { try { change({ login: await call('setLogin', on) }) } catch (error) { fail(error) } }
  const place = (key, title, value, most) => html`<label class="row"><span>${title}</span><input type="number" step="any" min=${-most} max=${most} value=${value ?? ''}
    onChange=${e => edit(s => { s[key] = e.target.value === '' || !Number.isFinite(e.target.valueAsNumber) ? null : limit(e.target.valueAsNumber, -most, most) })} /></label>`
  return html`<div class="scroll narrow">
    <div class="panel about"><img src="/logo.png" width="60" alt="" /><div><h2>MotionWall</h2><p class="dim">${t('tagline')}</p><small class="dim">${t('version')} ${store.version}</small></div>
      <button onClick=${() => call('openSource')}>${t('sourceCode')}</button><${UpdateRow} /></div>
    <h3><${Icon} name="settings" />${t('general')}</h3><div class="panel">
      <${Select} label=${t('language')} value=${chosen} options=${[['system', t('followSystem')], ...languages]} onChange=${v => edit(s => { s.language = v })} />
      <${Select} label=${t('appearance')} value=${appearance} onChange=${v => edit(s => { s.appearance = v })}
        options=${[['system', t('followSystem')], ['light', t('light')], ['dark', t('dark')]]} />
      <${Toggle} label=${t('launchAtLogin')} value=${login} onChange=${setLogin} /><p class="dim">${t('loginHint')}</p></div>
    <h3><${Icon} name="leaf" />${t('powerSaving')}</h3><div class="panel">
      <${Toggle} label=${t('saveLowPower')} value=${power.saveInLowPowerMode} onChange=${v => setPower({ saveInLowPowerMode: v })} />
      <${Toggle} label=${t('saveOnBattery')} value=${power.saveOnBattery} onChange=${v => setPower({ saveOnBattery: v })} />
      <${Toggle} label=${`${t('saveBelow')} ${power.batteryThreshold}%`} value=${power.saveBelowThreshold} onChange=${v => setPower({ saveBelowThreshold: v })} />
      ${power.saveBelowThreshold && html`<input type="range" min="5" max="95" step="5" value=${power.batteryThreshold} aria-label=${t('saveBelow')}
        onInput=${e => setPower({ batteryThreshold: Number(e.target.value) })} />`}
      <${Toggle} label=${t('pauseCovered')} value=${power.pauseWhenCovered} onChange=${v => setPower({ pauseWhenCovered: v })} /></div>
    <h3><${Icon} name="sun" />${t('location')}</h3><div class="panel">
      ${place('latitude', t('latitude'), latitude, 90)}${place('longitude', t('longitude'), longitude, 180)}<p class="dim">${t('locationHint')}</p></div></div>`
}

// A file dropped outside a drop target must not replace the page.
for (const name of ['dragover', 'drop']) addEventListener(name, e => e.preventDefault())
render(html`<${App} />`, document.body)
