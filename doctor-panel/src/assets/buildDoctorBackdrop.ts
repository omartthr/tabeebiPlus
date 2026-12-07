/** Draw the existing mobile welcome art once into a landscape WebGL backdrop. */
export async function buildDoctorBackdrop(): Promise<string> {
  const image = new Image()
  image.src = '/backdrops/welcome_hero.png'
  await image.decode()

  const canvas = document.createElement('canvas')
  canvas.width = 1920
  canvas.height = 1080
  const context = canvas.getContext('2d')
  if (!context) throw new Error('Canvas is unavailable')
  context.imageSmoothingQuality = 'high'

  const base = context.createLinearGradient(0, 0, 1920, 1080)
  base.addColorStop(0, '#013039')
  base.addColorStop(1, '#0b3440')
  context.fillStyle = base
  context.fillRect(0, 0, 1920, 1080)

  // Extend the source artwork's teal light and dotted wave texture across the scene.
  // These source strips contain no heart, so the illustration appears only once.
  const bandCanvas = document.createElement('canvas')
  bandCanvas.width = canvas.width
  bandCanvas.height = canvas.height
  const band = bandCanvas.getContext('2d')
  if (!band) throw new Error('Backdrop canvas is unavailable')
  band.imageSmoothingQuality = 'high'

  band.drawImage(image, 0, 0, image.width, 230, 0, 0, 1920, 580)
  band.globalCompositeOperation = 'destination-in'
  const upperMask = band.createLinearGradient(0, 0, 0, 580)
  upperMask.addColorStop(0, '#000')
  upperMask.addColorStop(.54, '#000')
  upperMask.addColorStop(1, 'transparent')
  band.fillStyle = upperMask
  band.fillRect(0, 0, 1920, 580)
  context.globalAlpha = .8
  context.drawImage(bandCanvas, 0, 0)

  band.clearRect(0, 0, 1920, 1080)
  band.globalCompositeOperation = 'source-over'
  band.drawImage(image, 0, 1050, image.width, 520, 0, 430, 1920, 650)
  band.globalCompositeOperation = 'destination-in'
  const lowerMask = band.createLinearGradient(0, 430, 0, 740)
  lowerMask.addColorStop(0, 'transparent')
  lowerMask.addColorStop(1, '#000')
  band.fillStyle = lowerMask
  band.fillRect(0, 430, 1920, 650)
  context.globalAlpha = .72
  context.drawImage(bandCanvas, 0, 0)
  context.globalAlpha = 1

  const rightGlow = context.createRadialGradient(1530, 330, 40, 1530, 330, 720)
  rightGlow.addColorStop(0, 'rgba(23, 158, 164, .18)')
  rightGlow.addColorStop(1, 'rgba(23, 158, 164, 0)')
  context.fillStyle = rightGlow
  context.fillRect(800, 0, 1120, 1080)

  // Continue the source image's fine light particles into the empty right side.
  for (let row = 0; row < 18; row++) {
    for (let col = 0; col < 39; col++) {
      const x = 850 + col * 28 + (row % 2) * 14
      const y = 750 + row * 14 + Math.sin(col * .2 + row * .35) * 18
      context.fillStyle = `rgba(68, 198, 199, ${.04 + row * .003})`
      context.beginPath()
      context.arc(x, y, .7 + (row % 3) * .18, 0, Math.PI * 2)
      context.fill()
    }
  }

  // Fade every edge of the portrait art into the wide scene, without a visible box.
  const artCanvas = document.createElement('canvas')
  artCanvas.width = canvas.width
  artCanvas.height = canvas.height
  const art = artCanvas.getContext('2d')
  if (!art) throw new Error('Art canvas is unavailable')
  art.imageSmoothingQuality = 'high'
  art.drawImage(image, 310, 85, 575, 1230)
  art.globalCompositeOperation = 'destination-in'
  const sideMask = art.createLinearGradient(310, 0, 885, 0)
  sideMask.addColorStop(0, 'rgba(0,0,0,0)')
  sideMask.addColorStop(.14, 'rgba(0,0,0,1)')
  sideMask.addColorStop(.85, 'rgba(0,0,0,1)')
  sideMask.addColorStop(1, 'rgba(0,0,0,0)')
  art.fillStyle = sideMask
  art.fillRect(310, 0, 575, 1080)
  const verticalMask = art.createLinearGradient(0, 85, 0, 860)
  verticalMask.addColorStop(0, 'rgba(0,0,0,0)')
  verticalMask.addColorStop(.12, 'rgba(0,0,0,1)')
  verticalMask.addColorStop(.83, 'rgba(0,0,0,1)')
  verticalMask.addColorStop(1, 'rgba(0,0,0,0)')
  art.fillStyle = verticalMask
  art.fillRect(0, 85, 1920, 775)
  context.drawImage(artCanvas, 0, 0)

  const lowerShade = context.createLinearGradient(0, 0, 0, 1080)
  lowerShade.addColorStop(0, 'rgba(0, 23, 32, .15)')
  lowerShade.addColorStop(.74, 'rgba(0, 23, 32, 0)')
  lowerShade.addColorStop(1, 'rgba(0, 23, 32, .32)')
  context.fillStyle = lowerShade
  context.fillRect(0, 0, 1920, 1080)

  const blob = await new Promise<Blob | null>(resolve => canvas.toBlob(resolve, 'image/webp', .96))
  if (!blob) throw new Error('Backdrop could not be encoded')
  return URL.createObjectURL(blob)
}
