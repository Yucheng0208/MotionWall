const { contextBridge, ipcRenderer, webUtils } = require('electron')

const listen = channel => handler => {
  const listener = (_, value) => handler(value)
  ipcRenderer.on(channel, listener)
  return () => ipcRenderer.off(channel, listener)
}

contextBridge.exposeInMainWorld('motionwall', {
  call: (name, ...args) => ipcRenderer.invoke('call', name, ...args),
  pathOf: file => webUtils.getPathForFile(file),
  onUpdate: listen('update'),
  onShow: listen('show'),
  ready: () => ipcRenderer.send('ready'),
})
