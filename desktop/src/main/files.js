import { app, nativeImage, protocol } from 'electron'
import { constants, createReadStream } from 'node:fs'
import fs from 'node:fs/promises'
import path from 'node:path'
import { Readable } from 'node:stream'
import { Worker } from 'node:worker_threads'
import { findSchedule } from '../shared/heic.js'

const appRoot = app.getAppPath()
/** The logo sits beside this folder in the repository and inside the packaged app. */
export const logo = app.isPackaged ? path.join(appRoot, 'assets/logo.png') : path.join(appRoot, '../Assets/logo.png')

export const folders = {
  get support() { return app.getPath('userData') },
  get media() { return path.join(this.support, 'Library') },
  get lockScreen() { return path.join(this.support, 'LockScreen') },
}

// MARK: Serving pages and media

const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.gif': 'image/gif', '.webp': 'image/webp', '.avif': 'image/avif', '.bmp': 'image/bmp',
  '.mp4': 'video/mp4', '.m4v': 'video/mp4', '.mov': 'video/mp4', '.webm': 'video/webm', '.mkv': 'video/x-matroska',
}
const vendor = {
  'preact.js': 'node_modules/htm/preact/standalone.module.js',
  'webm-muxer.js': 'node_modules/webm-muxer/build/webm-muxer.mjs',
}

// One origin for pages and media, so canvases can read back the pictures drawn on them.
protocol.registerSchemesAsPrivileged([{
  scheme: 'motionwall', privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true },
}])

function locate(pathname) {
  const [, top, ...rest] = decodeURIComponent(pathname).split('/')
  const inside = (root, name) => {
    const file = path.resolve(root, name)
    return file.startsWith(root + path.sep) ? file : null
  }
  if (top === 'library') return inside(folders.media, rest.join('/'))
  if (top === 'vendor') return vendor[rest[0]] ? path.join(appRoot, vendor[rest[0]]) : null
  if (top === 'logo.png') return logo
  if (top === 'ui' || top === 'shared') return inside(path.join(appRoot, 'src', top), rest.join('/'))
  return null
}

export function serve() {
  protocol.handle('motionwall', async request => {
    const file = locate(new URL(request.url).pathname)
    const size = file && await fs.stat(file).then(s => s.isFile() ? s.size : null, () => null)
    if (size == null) return new Response(null, { status: 404 })
    const headers = { 'content-type': types[path.extname(file).toLowerCase()] ?? 'application/octet-stream', 'accept-ranges': 'bytes', 'cache-control': 'no-cache' }
    if (file.endsWith('.html')) {
      headers['content-security-policy'] = "default-src 'self'; img-src 'self' data: blob:; style-src 'self' 'unsafe-inline'; object-src 'none'; base-uri 'none'"
    }
    // Videos need ranges to seek.
    const range = /^bytes=(\d*)-(\d*)$/.exec(request.headers.get('range') ?? '')
    let start = 0, end = size - 1, status = 200
    if (range && (range[1] || range[2])) {
      if (range[1]) [start, end] = [Number(range[1]), range[2] ? Math.min(Number(range[2]), size - 1) : size - 1]
      else start = Math.max(0, size - Number(range[2]))
      if (start > end) return new Response(null, { status: 416, headers: { 'content-range': `bytes */${size}` } })
      status = 206
      headers['content-range'] = `bytes ${start}-${end}/${size}`
    }
    headers['content-length'] = String(Math.max(0, end - start + 1))
    if (!size) return new Response(null, { status, headers })
    return new Response(Readable.toWeb(createReadStream(file, { start, end })), { status, headers })
  })
}

// MARK: Importing

/** The real type, from the first bytes: file names are often wrong. */
export function sniff(head) {
  const ascii = head.toString('latin1')
  if (ascii.startsWith('GIF8')) return ['image/gif', '.gif']
  if (ascii.startsWith('\x89PNG')) return ['image/png', '.png']
  if (ascii.startsWith('\xff\xd8\xff')) return ['image/jpeg', '.jpg']
  if (ascii.startsWith('BM')) return ['image/bmp', '.bmp']
  if (ascii.startsWith('RIFF') && ascii.slice(8, 12) === 'WEBP') return ['image/webp', '.webp']
  if (ascii.slice(4, 8) === 'ftyp') {
    const brands = ascii.slice(8, Math.min(head.length, head.readUInt32BE(0)))
    if (/avi[fs]/.test(brands)) return ['image/avif', '.avif']
    if (/hei[cxms]|hev[cx]|mif1|msf1/.test(brands)) return ['image/heic', '.heic']
    return ['video', '.mp4']
  }
  if (ascii.startsWith('\x1a\x45\xdf\xa3')) return ['video', '.webm'] // Matroska too: Chromium reads both.
  return ['video', null]
}

/** Copies a file into the library. The page then checks that it can really play it. */
export async function importFile(source) {
  await fs.mkdir(folders.media, { recursive: true })
  const handle = await fs.open(source)
  const head = Buffer.alloc(64)
  try { await handle.read(head, 0, 64, 0) } finally { await handle.close() }
  const [type, extension] = sniff(head)
  const id = crypto.randomUUID()
  if (type === 'image/heic') return { type, file: await importHEIC(source, id) }
  const fileName = id + (extension ?? path.extname(source).toLowerCase().replace(/[^.a-z0-9]/g, ''))
  await fs.copyFile(source, path.join(folders.media, fileName), constants.COPYFILE_FICLONE)
  return { type, file: { kind: 'video', fileName } }
}

/** Chromium cannot show HEIC, so its pictures are kept as JPEGs, together with the schedule. */
async function importHEIC(source, id) {
  const data = await fs.readFile(source)
  const schedule = findSchedule(data.toString('latin1'))
  const folder = path.join(folders.media, id)
  await fs.mkdir(folder)
  let count = 0
  try {
    await new Promise((resolve, reject) => {
      const worker = new Worker(new URL('./heic-worker.js', import.meta.url), { workerData: { data, all: Boolean(schedule) } })
      let writing = Promise.resolve()
      worker.on('message', ({ width, height, pixels }) => {
        const name = path.join(folder, `${count++}.jpg`)
        const jpeg = nativeImage.createFromBitmap(Buffer.from(pixels.buffer), { width, height }).toJPEG(92)
        writing = writing.then(() => fs.writeFile(name, jpeg))
        writing.catch(reject)
        worker.postMessage('next')
      })
      worker.on('error', reject)
      worker.on('exit', () => writing.then(() => count ? resolve() : reject(new Error('No picture'))))
    })
  } catch (error) {
    await fs.rm(folder, { recursive: true, force: true })
    throw error
  }
  return schedule && count > 1 ? { kind: 'dynamicHEIC', fileName: id, count, schedule } : { kind: 'image', fileName: id, count: 1 }
}

export async function saveVideo(bytes) {
  await fs.mkdir(folders.media, { recursive: true })
  const fileName = crypto.randomUUID() + '.webm'
  await fs.writeFile(path.join(folders.media, fileName), bytes)
  return { kind: 'video', fileName }
}

export async function discard(fileName) {
  if (/^[\w-]+(\.\w+)?$/.test(fileName)) await fs.rm(path.join(folders.media, fileName), { recursive: true, force: true })
}
