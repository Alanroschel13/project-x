"""Read-only PNG checks for the staging prototype. Requires Pillow."""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1] / 'Content/StageArt'
for name in ('Directions', 'Plaza', 'Warrior', 'Enemies', 'Boss', 'Bridge'):
    with Image.open(root / (name + '.png')) as im:
        im.load()
        if name in ("Bridge","Plaza"):
            assert im.size == (1672, 941)
            continue
        assert im.size == (1254, 1254) and im.mode == 'RGBA'
        alpha = im.getchannel('A')
        assert alpha.getextrema() == (0, 255)
        if name == 'Enemies':
            mask = alpha.point(lambda v: 255 if v > 32 else 0)
            total = 0
            for x, y in [(0, 0), (627, 0), (0, 627), (598, 627)]:
                cell = mask.crop((x, y, x+627, y+627))
                l, t, r, b = cell.getbbox()
                assert min(l, t, 627-r, 627-b) > 5
                total += cell.histogram()[255]
            assert total == mask.histogram()[255]
print('OK - PNGs, alfa e quatro recortes')
