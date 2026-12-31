// Turns a built-in wallpaper into a video, which plays with far less power than live drawing.
import { ArrayBufferTarget, Muxer } from '/vendor/webm-muxer.js'
import { drawStarter, loop } from './starters.js'

const fps = 30

onmessage = async ({ data: { name, width, height } }) => {
  try {
    const canvas = new OffscreenCanvas(width, height), context = canvas.getContext('2d', { alpha: false })
    const muxer = new Muxer({ target: new ArrayBufferTarget(), video: { codec: 'V_VP9', width, height, frameRate: fps } })
    let failure
    const encoder = new VideoEncoder({ output: (chunk, meta) => muxer.addVideoChunk(chunk, meta), error: e => { failure = e } })
    encoder.configure({ codec: 'vp09.00.50.08', width, height, framerate: fps, bitrate: width * height * 3, latencyMode: 'realtime' })
    const count = loop * fps
    for (let i = 0; i < count; i++) {
      if (failure) throw failure
      drawStarter(context, name, width, height, i / fps)
      const frame = new VideoFrame(canvas, { timestamp: i * 1e6 / fps, duration: 1e6 / fps })
      encoder.encode(frame, { keyFrame: i % 60 === 0 })
      frame.close()
      while (encoder.encodeQueueSize > 4) await new Promise(resolve => encoder.addEventListener('dequeue', resolve, { once: true }))
      if (i % 6 === 0) postMessage({ progress: i / count })
    }
    await encoder.flush()
    if (failure) throw failure
    muxer.finalize()
    const { buffer } = muxer.target
    postMessage({ buffer }, [buffer])
  } catch (error) {
    postMessage({ error: error.message })
  }
}
