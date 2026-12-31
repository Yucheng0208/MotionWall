// Pretends to be a newer release made of the packages in dist, to test updating.
import { createHash } from 'node:crypto'
import { existsSync, readFileSync } from 'node:fs'
import http from 'node:http'

const dist = new URL('../../dist/', import.meta.url), address = 'http://127.0.0.1:8099/'
const names = ['MotionWall-Setup.exe', 'MotionWall.AppImage', 'motionwall.deb'].filter(n => existsSync(new URL(n, dist)))
const assets = names.map(name => ({
  name, browser_download_url: address + name, digest: 'sha256:' + createHash('sha256').update(readFileSync(new URL(name, dist))).digest('hex'),
}))
http.createServer((request, response) => {
  const name = request.url.slice(1)
  if (name === 'latest.json') return response.end(JSON.stringify({ tag_name: 'v99.0.0', assets }))
  if (!names.includes(name)) return response.writeHead(404).end()
  const data = readFileSync(new URL(name, dist))
  response.writeHead(200, { 'content-length': data.length }).end(data)
}).listen(8099, '127.0.0.1', () => console.log(address + 'latest.json'))
