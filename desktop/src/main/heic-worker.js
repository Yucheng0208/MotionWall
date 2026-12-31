import { createRequire } from 'node:module'
import { parentPort, workerData } from 'node:worker_threads'

const libheif = createRequire(import.meta.url)('libheif-js/wasm-bundle')
const pictures = new libheif.HeifDecoder().decode(workerData.data)
for (const picture of workerData.all ? pictures : pictures.slice(0, 1)) {
  const width = picture.get_width(), height = picture.get_height()
  const pixels = new Uint8ClampedArray(width * height * 4)
  await new Promise((resolve, reject) => picture.display({ data: pixels, width, height }, r => r ? resolve() : reject(new Error('HEIC decoding failed'))))
  for (let i = 0; i < pixels.length; i += 4) [pixels[i], pixels[i + 2]] = [pixels[i + 2], pixels[i]] // RGBA to BGRA
  // One at a time: a 5K picture is 60 MB.
  const taken = new Promise(resolve => parentPort.once('message', resolve))
  parentPort.postMessage({ width, height, pixels }, [pixels.buffer])
  await taken
}
parentPort.close()
