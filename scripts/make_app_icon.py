"""Generate POCKETROLL's original geometric icon. Pillow is a development-only tool."""
import json
from pathlib import Path
import sys
from PIL import Image, ImageDraw


def generate(root):
    assets = root / 'PocketRoll/Resources/Assets.xcassets'
    icons = assets / 'AppIcon.appiconset'
    launch = assets / 'LaunchBackground.colorset'
    brand = root / 'docs/brand'
    for folder in (icons, launch, brand):
        folder.mkdir(parents=True, exist_ok=True)
    background, paper, accent = '#111213', '#F0EBDB', '#D6B06E'
    scale = 4
    canvas = Image.new('RGB', (1024 * scale, 1024 * scale), background)
    draw = ImageDraw.Draw(canvas)
    def rectangle(x, y, width, height, color):
        draw.rectangle((x * scale, y * scale, (x + width) * scale - 1, (y + height) * scale - 1), fill=color)
    rectangle(240, 208, 544, 432, paper)
    rectangle(240, 640, 144, 176, paper)
    draw.ellipse((396 * scale, 284 * scale, 684 * scale - 1, 572 * scale - 1), fill=background)
    rectangle(496, 720, 288, 96, accent)
    canvas.resize((1024, 1024), Image.Resampling.LANCZOS).save(icons / 'AppIcon.png')
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <title>POCKETROLL aperture P</title>
  <desc>An original angular P, a circular aperture and a short ejected strip.</desc>
  <rect width="1024" height="1024" fill="{background}"/>
  <path d="M240 208H784V640H384V816H240Z" fill="{paper}"/>
  <circle cx="540" cy="428" r="144" fill="{background}"/>
  <rect x="496" y="720" width="288" height="96" fill="{accent}"/>
</svg>
'''
    (brand / 'aperture-p.svg').write_text(svg, encoding='utf-8')
    info = {'author': 'com.endriartono.pocketroll', 'version': 1}
    (assets / 'Contents.json').write_text(json.dumps({'info': info}, indent=2) + '\n')
    (icons / 'Contents.json').write_text(json.dumps({'images': [{'filename': 'AppIcon.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}], 'info': info}, indent=2) + '\n')
    (launch / 'Contents.json').write_text(json.dumps({'colors': [{'idiom': 'universal', 'color': {'color-space': 'srgb', 'components': {'red': '0.065', 'green': '0.071', 'blue': '0.075', 'alpha': '1.000'}}}], 'info': info}, indent=2) + '\n')


if __name__ == '__main__':
    generate(Path(sys.argv[1]))
