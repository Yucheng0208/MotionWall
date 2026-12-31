// `MotionWall --smoke-test`: uses the real app from end to end and reports what works on this computer.
// Set MOTIONWALL_DATA to a new folder, so your own wallpapers are not touched. Other arguments are files to import.
import { app, desktopCapturer, screen } from 'electron'
import { appendFileSync, writeFileSync } from 'node:fs'
import path from 'node:path'

const wait = ms => new Promise(resolve => setTimeout(resolve, ms))

async function until(what, check, seconds = 20) {
  for (const end = Date.now() + seconds * 1000; Date.now() < end; await wait(250)) {
    const result = await check()
    if (result) return result
  }
  throw new Error('Timed out: ' + what)
}

export async function run({ platform, desktop, getWindow, call, updater }) {
  if (!process.env.MOTIONWALL_DATA) {
    console.error('Set MOTIONWALL_DATA to an empty folder first.')
    return app.exit(2)
  }
  // Also to a file: a packaged Windows app has no console.
  const say = line => { console.log(line); appendFileSync(path.join(process.env.MOTIONWALL_DATA, 'smoke.log'), line + '\n') }
  let failed = 0
  const step = async (name, work, isOptional) => {
    try {
      say(`ok    ${name}: ${await work() ?? ''}`)
    } catch (error) {
      if (!isOptional) failed++
      say(`${isOptional ? 'skip ' : 'FAIL '} ${name}: ${error.message}`)
    }
  }
  const page = code => getWindow().webContents.executeJavaScript(`(async () => { const s = await import('/ui/store.js'); ${code} })()`)
  const picture = async name => {
    const { width, height } = screen.getPrimaryDisplay().size
    const [source] = await desktopCapturer.getSources({ types: ['screen'], thumbnailSize: { width, height } })
    const image = source.thumbnail
    writeFileSync(path.join(process.env.MOTIONWALL_DATA, `${name}.png`), image.toPNG())
    return image
  }
  const media = `document.querySelector('video')`
  const entry = () => desktop.entries.values().next().value

  if (process.argv.includes('--update')) {
    // Presses the real button twice. On success this app quits and the new one opens.
    const press = () => page(`s.change({ pane: 'settings' }); await new Promise(r => setTimeout(r, 300)); document.querySelector('.update button.primary').click()`)
    await step('update', async () => {
      await until('main window', () => getWindow()?.isVisible() && page('return Boolean(document.querySelector("nav .tab"))'))
      await press()
      await until('download', () => ['ready', 'manual', 'failed', 'current'].includes(updater.status.phase), 90)
      if (updater.status.phase !== 'ready') throw new Error(updater.status.phase)
      await picture('update')
      await press()
      await until('installation', () => updater.status.phase === 'failed', 90).then(() => { throw new Error('failed') })
    })
    return app.exit(1)
  }

  await step('window', () => until('main window', () => getWindow()?.isVisible() && page('return document.querySelectorAll("nav .tab").length === 5')))
  await step('built-in wallpaper', async () => {
    const start = Date.now()
    await page(`await s.useStarter('ocean'); if (s.store.error) throw new Error(s.store.error)`)
    return `${Date.now() - start} ms`
  })
  await picture('window')
  await step('desktop window placed', () => until('placed', () => entry()?.ready && platform.isPlaced(entry().window)))
  getWindow().hide()
  await step('desktop playing', async () => {
    const read = code => entry().window.webContents.executeJavaScript(code)
    const time = () => read(`${media}?.currentTime ?? 0`)
    let last = await until('playback', time), played = 0
    const log = []
    for (let i = 0; i < 8; i++) {
      await wait(500)
      const now = await time()
      played += (now - last + 12) % 12 // Built-in wallpapers last 12 seconds.
      log.push((last = now).toFixed(2))
    }
    const quality = await read(`(() => { const v = ${media}, q = v.getVideoPlaybackQuality(); return [q.totalVideoFrames, q.droppedVideoFrames, v.readyState, v.paused, document.visibilityState].join() })()`)
    if (played < 2) throw new Error(`only ${played.toFixed(2)} s in 4 s: ${log.join(' ')} (${quality})`)
    return `${played.toFixed(2)} s in 4 s (${quality})`
  })
  await step('visible on screen', async () => {
    // The built-in ocean is orange-pink just above the middle and dark violet at the bottom.
    // The median of a row ignores icons, text and small windows on top.
    const image = await picture('desktop'), { width, height } = image.getSize(), pixels = image.toBitmap()
    const at = (x, y) => { const i = (Math.floor(y * height) * width + Math.floor(x * width)) * 4; return [pixels[i + 2], pixels[i + 1], pixels[i]] }
    const row = y => Array.from({ length: 19 }, (_, i) => at((i + 1) / 20, y))
    const median = colors => [0, 1, 2].map(c => colors.map(color => color[c]).sort((a, b) => a - b)[9])
    const sky = median(row(0.4)), sea = median(row(0.9))
    if (!(sky[0] > 200 && sky[2] > 70 && sky[2] < 190 && sea[2] > sea[0] && sea[0] < 80)) throw new Error(`colours are ${row(0.4).join(' ')} and ${row(0.9).join(' ')}`)
    return `${sky} and ${sea}`
  })
  await step('pauses while covered', async () => {
    getWindow().show()
    getWindow().maximize()
    await until('covered', () => desktop.covered.size, 8)
    await until('paused', () => entry().window.webContents.executeJavaScript(`${media}.paused`), 5)
    getWindow().unmaximize()
    getWindow().hide()
    await until('uncovered', () => !desktop.covered.size, 8)
    await until('playing', () => entry().window.webContents.executeJavaScript(`!${media}.paused`), 5)
  })
  for (const file of process.argv.slice(1).filter(a => /\.(\w{3,4})$/.test(a) && !a.startsWith('--'))) {
    await step('import ' + path.basename(file), () => page(`
      const file = await s.importFile(${JSON.stringify(path.resolve(file))})
      if (!file) throw new Error(s.store.error)
      return file.kind + (file.count ? ' ' + file.count : '')`))
  }
  await step('power', async () => JSON.stringify(await platform.power()))
  await step('login item', async () => {
    const before = await platform.loginItem.get()
    await platform.loginItem.set(true)
    if (!await platform.loginItem.get()) throw new Error('not saved')
    await platform.loginItem.set(before)
  })
  // Servers and bare window managers have no Lock Screen picture.
  await step('Lock Screen', async () => {
    await page(`s.edit(state => { state.lockMode = 'still' }); await s.applyLock(); if (!s.store.lockApplied) throw new Error(s.store.error)`)
    await call('restoreLockScreen')
  }, true)
  say(failed ? `${failed} failed` : 'All passed')
  desktop.closeAll()
  app.exit(failed ? 1 : 0)
}
