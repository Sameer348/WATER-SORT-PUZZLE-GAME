"""Resizes build/brand/icon_1024.png and build/assets/launch.png into the iOS asset catalog (app icon + launch image)."""
import json, os
from PIL import Image

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
icon = Image.open(os.path.join(root, 'build/brand/icon_1024.png')).convert('RGB')  # App Store: no alpha
appicon = os.path.join(root, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
contents = json.load(open(os.path.join(appicon, 'Contents.json')))
for img in contents['images']:
    size = float(img['size'].split('x')[0])
    scale = int(img['scale'].replace('x', ''))
    px = int(round(size * scale))
    icon.resize((px, px), Image.LANCZOS).save(os.path.join(appicon, img['filename']))
print('icons written:', len(contents['images']))

launch = Image.open(os.path.join(root, 'build/assets/launch.png')).convert('RGBA')
li = os.path.join(root, 'ios/Runner/Assets.xcassets/LaunchImage.imageset')
for name, px in [('LaunchImage.png', 200), ('LaunchImage@2x.png', 400), ('LaunchImage@3x.png', 600)]:
    launch.resize((px, px), Image.LANCZOS).save(os.path.join(li, name))
print('launch images written')
