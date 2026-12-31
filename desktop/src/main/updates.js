// Finds, downloads and installs a new version. Works only when the user asks for it.
import { app, net } from 'electron'
import { execFile, spawn } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync } from 'node:fs'
import fs from 'node:fs/promises'
import path from 'node:path'
import { promisify } from 'node:util'
import { isNewer, releaseFile, releasePage } from '../shared/core.js'
import { folders } from './files.js'

const run = promisify(execFile)
const latest = 'https://api.github.com/repos/Yucheng0208/MotionWall/releases/latest'
const folder = () => path.join(folders.support, 'Update')
const appImage = process.env.APPIMAGE

/** The kind of package this copy came from, or null when it cannot replace itself. */
function packageName() {
  if (!app.isPackaged) return null
  if (process.platform === 'win32') return existsSync(path.join(path.dirname(process.execPath), 'Uninstall MotionWall.exe')) ? 'MotionWall-Setup.exe' : null
  if (appImage) return 'MotionWall.AppImage'
  return process.execPath.startsWith('/opt/') ? 'motionwall.deb' : null
}

export class Updater {
  /** phase: idle, checking, current, downloading, ready, manual, installing or failed. */
  status = { phase: 'idle' }

  /** `feed` replaces GitHub in the smoke test. */
  constructor(onChange, feed) {
    this.onChange = onChange
    this.feed = feed
    fs.rm(folder(), { recursive: true, force: true }).catch(() => {}) // Left by the last update.
  }

  set(phase, values) {
    this.status = { phase, ...values }
    this.onChange(this.status)
  }

  fail(error) {
    console.error('Update:', error.message)
    this.set('failed')
  }

  async check() {
    if (['checking', 'downloading', 'installing'].includes(this.status.phase)) return
    this.set('checking')
    try {
      const response = await net.fetch(this.feed ?? latest, { cache: 'no-store', signal: AbortSignal.timeout(20_000) })
      if (!response.ok) throw new Error(`HTTP status ${response.status}`)
      const release = await response.json()
      const version = String(release.tag_name).replace(/^v/, '')
      if (!isNewer(version, app.getVersion())) return this.set('current')
      const name = packageName()
      if (!name) return this.set('manual', { version })
      const file = releaseFile(release, name, this.feed && new URL('.', this.feed).href)
      if (!file) throw new Error(`${name} is not in the release`)
      this.file = await this.download(file, name)
      this.set('ready', { version })
    } catch (error) {
      this.fail(error)
    }
  }

  async download({ url, sha256 }, name) {
    this.set('downloading', { progress: 0 })
    await fs.rm(folder(), { recursive: true, force: true })
    await fs.mkdir(folder(), { recursive: true })
    const target = path.join(folder(), name), hash = createHash('sha256'), stop = new AbortController()
    let stalled = setTimeout(() => stop.abort(new Error('the download stopped')), 30_000)
    const output = await fs.open(target, 'w')
    try {
      const response = await net.fetch(url, { cache: 'no-store', signal: stop.signal })
      if (!response.ok) throw new Error(`HTTP status ${response.status}`)
      const total = Number(response.headers.get('content-length'))
      let received = 0, shown = 0
      for await (const chunk of response.body) {
        stalled.refresh()
        hash.update(chunk)
        await output.writeFile(chunk)
        received += chunk.length
        if (total && received / total - shown >= 0.01) this.set('downloading', { progress: shown = received / total })
      }
    } finally {
      clearTimeout(stalled)
      await output.close()
    }
    if (hash.digest('hex') !== sha256) throw new Error('the download is damaged')
    return target
  }

  /** Installs the downloaded package and starts the new version. */
  async install() {
    const { phase, version } = this.status
    if (phase !== 'ready') return
    this.set('installing', { version })
    try {
      if (process.platform === 'win32') {
        // The installer waits for this app to quit, and opens the new one.
        const installer = spawn(this.file, ['--updated', '/S', '--force-run'], { detached: true, stdio: 'ignore' })
        await new Promise((resolve, reject) => installer.once('spawn', resolve).once('error', reject))
        installer.unref()
      } else {
        if (appImage) {
          // Finished beside the old file first, so a crash cannot leave half an app.
          const next = appImage + '.new'
          await fs.copyFile(this.file, next)
          await fs.chmod(next, 0o755)
          await fs.rename(next, appImage)
        } else {
          try {
            await run('pkexec', ['apt-get', 'install', '-y', '--reinstall', this.file], { maxBuffer: 1 << 26 })
          } catch (error) {
            if (error.code === 126) return this.set('ready', { version }) // The password dialog was closed.
            throw error
          }
        }
        const left = process.argv.slice(1).filter(a => !['--hidden', '--smoke-test', '--update'].includes(a))
        spawn('/bin/sh', ['-c', 'i=0; while kill -0 "$0" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.2; i=$((i+1)); done; exec "$@"',
          String(process.pid), appImage || process.execPath, ...left], { cwd: '/', detached: true, stdio: 'ignore' }).unref()
      }
      app.quit()
    } catch (error) {
      this.fail(error)
    }
  }
}

export { releasePage }
