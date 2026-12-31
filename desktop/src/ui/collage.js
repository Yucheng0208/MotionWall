import { html, useRef, useState } from '/vendor/preact.js'
import { autoRows, clampCell, grid, templates } from '/shared/core.js'
import { Icon, Preview, ScalingSelect, Select, TemplateCard, useDrop } from './parts.js'
import { addToCollage, applyTemplate, change, chooseFiles, editDraft, newCollage, pathsOf, saveDraft, startCollage, store, t } from './store.js'

const shapes = { '16:10': 16 / 10, '16:9': 16 / 9, '21:9': 21 / 9, '32:9': 32 / 9, '4:3': 4 / 3, '9:16': 9 / 16 }

export function CollageTools() {
  const empty = !store.draft?.source.cells.length
  return html`<button onClick=${newCollage}><${Icon} name="plus" />${t('newCollage')}</button>
    <button disabled=${empty} onClick=${() => saveDraft(false)}>${t('save')}</button>
    <button class="primary" disabled=${empty} onClick=${() => saveDraft(true)}>${t('useOnAll')}</button>`
}

export function CollagePage() {
  const [selected, select] = useState(null)
  const [shape, setShape] = useState('16:10')
  const { draft, slots } = store
  const { cells, background } = draft.source
  const add = async (paths, slot) => { const id = await addToCollage(paths, slot); if (id) select(id) }
  const choose = async slot => add(await chooseFiles(), slot)
  const [dropping, dropTarget] = useDrop(paths => add(paths), pathsOf)
  const cell = cells.find(c => c.id === selected)
  const editCell = change_ => editDraft(source => { const c = source.cells.find(c => c.id === selected); if (c) change_(c) })
  const move = front => editDraft(source => {
    const [c] = source.cells.splice(source.cells.findIndex(c => c.id === selected), 1)
    front ? source.cells.push(c) : source.cells.unshift(c)
  })
  const arrange = (rows, gap) => {
    editDraft(source => grid(rows, gap).forEach((frame, i) => { if (source.cells[i]) Object.assign(source.cells[i], { frame, rotation: 0 }) }))
    change({ slots: [], slotOrder: [] })
  }
  const layout = name => {
    const auto = autoRows(cells.length, shapes[shape])
    const layouts = {
      autoGrid: () => arrange(auto), spaced: () => arrange(auto, 0.02), sideBySide: () => arrange([cells.length]),
      stacked: () => arrange(cells.map(() => 1)), onePlusTwo: () => arrange([1, cells.length - 1]),
    }
    layouts[name] ? layouts[name]() : applyTemplate(name)
  }

  return html`<div class="split"><div class="stage" ...${dropTarget}>
    ${!cells.length && !slots.length ? html`<div class="picker"><h2>${t('templateTitle')}</h2><p class="dim">${t('templateHint')}</p>
        <div class="grid small">${Object.keys(templates).map(name => html`<${TemplateCard} key=${name} name=${name} onClick=${() => startCollage(name)} />`)}</div>
        <button class="large" onClick=${() => choose()}><${Icon} name="plus" />${t('emptyCollage')}</button></div>`
      : html`<div class="fit"><div class=${`canvas ${dropping ? 'dropping' : ''}`} style=${{ '--aspect': shapes[shape] }}
          onPointerDown=${e => { if (e.target === e.currentTarget) select(null) }}>
        <${Preview} wallpaper=${draft} />
        ${slots.map(slot => html`<${Slot} key=${slot.id} slot=${slot} onChoose=${() => choose(slot.id)} onPaths=${paths => add(paths, slot.id)} />`)}
        ${cells.map(c => html`<${Handle} key=${c.id} cell=${c} selected=${c.id === selected} onSelect=${() => select(c.id)} />`)}
      </div></div>`}
    <p class="dim hint">${t('collageHint')}</p></div>
    <aside>
      <section>
        <label class="field">${t('rename')}<input value=${draft.name} onInput=${e => editDraft((_, d) => { d.name = e.target.value })} /></label>
        <button onClick=${() => choose()}><${Icon} name="plus" />${t('addMedia')}</button>
        <label class="row"><span>${t('templates')}</span><select value="" onChange=${e => { layout(e.target.value); e.target.value = '' }}>
          <option value="" disabled selected>…</option>
          ${Object.entries(templates).map(([name, { title }]) => html`<option value=${name}>${t(title)}</option>`)}
          <hr />
          ${[['autoGrid', t('autoGrid')], ['spaced', t('spaced')], ['sideBySide', t('sideBySide')], ['stacked', t('stacked')], ['onePlusTwo', t('onePlusTwo')]]
            .map(([name, title]) => html`<option value=${name} disabled=${!cells.length}>${title}</option>`)}</select></label>
        <${Select} label=${t('previewShape')} value=${shape} options=${Object.keys(shapes).map(s => [s, s])} onChange=${setShape} />
        <label class="row"><span>${t('background')}</span><input type="color" value=${background}
          onInput=${e => editDraft(source => { source.background = e.target.value })} /></label>
      </section>
      ${cell && html`<section>
        <${ScalingSelect} value=${cell.scaling} onChange=${v => editCell(c => { c.scaling = v })} />
        <label class="field">${t('rotation')}<input type="range" min="-180" max="180" value=${cell.rotation}
          onInput=${e => editCell(c => { c.rotation = Number(e.target.value) })} /></label>
        <label class="field">${t('corners')}<input type="range" min="0" max="0.5" step="0.01" value=${cell.cornerRadius}
          onInput=${e => editCell(c => { c.cornerRadius = Number(e.target.value) })} /></label>
        <button onClick=${() => move(true)}>${t('toFront')}</button>
        <button onClick=${() => move(false)}>${t('toBack')}</button>
        <button class="danger" onClick=${() => { editDraft(source => { source.cells = source.cells.filter(c => c.id !== selected) }); select(null) }}>${t('delete')}</button>
      </section>`}
    </aside></div>`
}

const placement = ({ frame: f, rotation }) =>
  ({ left: `${f.x * 100}%`, top: `${f.y * 100}%`, width: `${f.width * 100}%`, height: `${f.height * 100}%`, transform: `rotate(${rotation}deg)` })

/** An empty template place: click it to choose a file, or drop one on it. */
function Slot({ slot, onChoose, onPaths }) {
  const [dropping, dropTarget] = useDrop(onPaths, pathsOf)
  return html`<div class="slot" style=${placement(slot)} ...${dropTarget}>
    <button class=${dropping ? 'dropping' : ''} style=${{ borderRadius: `${slot.cornerRadius * 100}cqmin` }} onClick=${onChoose} aria-label=${t('fillSlot')}>
      <${Icon} name="plus" size="24" /><span>${t('fillSlot')}</span></button></div>`
}

/** Moves and resizes one cell. */
function Handle({ cell, selected, onSelect }) {
  const start = useRef(null)
  const begin = resize => e => {
    e.stopPropagation()
    if (e.button) return
    onSelect()
    e.currentTarget.setPointerCapture(e.pointerId)
    const { width, height } = e.currentTarget.closest('.canvas').getBoundingClientRect()
    start.current = { resize, x: e.clientX, y: e.clientY, width, height, frame: cell.frame }
  }
  const move = e => {
    const s = start.current
    if (!s) return
    e.stopPropagation()
    const dx = e.clientX - s.x, dy = e.clientY - s.y, f = { ...s.frame }
    if (s.resize) {
      // Undo the cell's rotation so the edges follow the pointer.
      const a = cell.rotation * Math.PI / 180
      f.width = Math.min(f.width + (dx * Math.cos(a) + dy * Math.sin(a)) / s.width, 1 - f.x)
      f.height = Math.min(f.height + (dy * Math.cos(a) - dx * Math.sin(a)) / s.height, 1 - f.y)
    } else {
      f.x += dx / s.width
      f.y += dy / s.height
    }
    editDraft(({ cells }) => { const c = cells.find(c => c.id === cell.id); if (c) c.frame = clampCell(f) })
  }
  const end = () => { start.current = null }
  const events = resize => ({ onPointerDown: begin(resize), onPointerMove: move, onPointerUp: end, onPointerCancel: end })
  return html`<div class=${`handle ${selected ? 'selected' : ''}`} style=${placement(cell)} ...${events(false)}>
    ${selected && html`<i ...${events(true)} />`}</div>`
}
