import { WallpaperView } from './wallpaper-view.js'

document.body.style.height = '100vh'
const view = new WallpaperView(document.body)
motionwall.onShow(({ wallpaper, decision, ...context }) => view.show(wallpaper, decision, context))
motionwall.ready()
