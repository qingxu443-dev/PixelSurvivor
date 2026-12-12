"""PixelSurvivor 1.2 — authored pixel art generator.

Everything here is hand-coded pixel data (no AI, no external assets): tiles that
tile seamlessly, props on a 16px grid, six facility sprites, two boss sprites.
Run: python3 tools/art_1_2/gen_art.py
"""
import math, os, random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art_1_2")
os.makedirs(OUT, exist_ok=True)

def img(w, h, bg=(0, 0, 0, 0)):
    im = Image.new("RGBA", (w, h), bg)
    return im, ImageDraw.Draw(im)

def hexc(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

def px(d, x, y, c):
    d.point((x, y), fill=c)

def rect(d, x, y, w, h, c):
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

def noise(im, rng, color, count, alpha=(30, 90), region=None):
    w, h = im.size
    x0, y0, x1, y1 = region or (0, 0, w, h)
    for _ in range(count):
        x = rng.randrange(x0, x1)
        y = rng.randrange(y0, y1)
        c = color[:3] + (rng.randint(alpha[0], alpha[1]),)
        im.putpixel((x, y), c)

# ---------------------------------------------------------------- tiles (64)
def floor_industrial():
    im, d = img(64, 64, hexc("2b3038"))
    base, plate, seam = hexc("2b3038"), hexc("333941"), hexc("1b1f26")
    light, rust = hexc("454d5a"), hexc("6b4a33")
    for by in (0, 32):
        for bx in (0, 32):
            rect(d, bx + 1, by + 1, 30, 30, plate)
            d.line([bx, by, bx + 31, by], fill=light)
            d.line([bx, by, bx, by + 31], fill=light)
            d.line([bx + 31, by, bx + 31, by + 31], fill=seam)
            d.line([bx, by + 31, bx + 31, by + 31], fill=seam)
            for rx, ry in ((bx + 3, by + 3), (bx + 27, by + 3), (bx + 3, by + 27), (bx + 27, by + 27)):
                px(d, rx, ry, hexc("5a636f"))
                px(d, rx + 1, ry + 1, seam)
    rng = random.Random(7)
    noise(im, rng, light, 120, (18, 46))
    noise(im, rng, seam, 90, (24, 60))
    for _ in range(9):
        x, y = rng.randrange(2, 60), rng.randrange(2, 60)
        d.line([x, y, x + rng.randrange(2, 6), y + rng.randrange(-1, 2)], fill=rust[:3] + (60,))
    return im

def floor_city():
    im, d = img(64, 64, hexc("292623"))
    base, tile, grout = hexc("292623"), hexc("322e29"), hexc("1a1815")
    light, stain = hexc("3c3831"), hexc("4a3b2c")
    for y in range(0, 64, 16):
        for x in range(0, 64, 16):
            rect(d, x + 1, y + 1, 14, 14, tile)
            d.line([x, y, x + 15, y], fill=grout)
            d.line([x, y, x, y + 15], fill=grout)
    rng = random.Random(11)
    noise(im, rng, light, 130, (14, 40))
    noise(im, rng, grout, 80, (30, 70))
    # asphalt cracks that wrap so the tile stays seamless
    for _ in range(4):
        x, y = rng.randrange(0, 64), rng.randrange(0, 64)
        for _ in range(rng.randrange(6, 12)):
            nx = (x + rng.choice([-1, 0, 1])) % 64
            ny = (y + rng.choice([0, 1])) % 64
            d.point((nx, ny), fill=grout)
            x, y = nx, ny
    for _ in range(6):
        x, y = rng.randrange(2, 58), rng.randrange(2, 58)
        rect(d, x, y, rng.randrange(2, 5), rng.randrange(2, 4), stain[:3] + (36,))
    return im

def floor_industrial_b():
    """工业区第二套地面：大块钢板 + 中间一条格栅带，用来打散单一平铺感。"""
    im, d = img(64, 64, hexc("282d35"))
    plate, seam, grate = hexc("31373f"), hexc("191d23"), hexc("232930")
    light, rust = hexc("474f5c"), hexc("6b4a33")
    rect(d, 1, 1, 62, 62, plate)
    d.line([0, 0, 63, 0], fill=light)
    d.line([0, 0, 0, 63], fill=light)
    d.line([63, 0, 63, 63], fill=seam)
    d.line([0, 63, 63, 63], fill=seam)
    # 格栅带：横向 4 px 一组，读起来像排水沟
    rect(d, 0, 28, 64, 8, grate)
    for x in range(0, 64, 4):
        rect(d, x, 29, 2, 6, seam)
    for y in (12, 46):
        d.line([4, y, 59, y], fill=hexc("3d444f"))
    rng = random.Random(23)
    noise(im, rng, light, 90, (14, 40))
    noise(im, rng, seam, 70, (22, 56))
    for _ in range(6):
        x, y = rng.randrange(2, 58), rng.randrange(2, 58)
        if 27 <= y <= 37:
            continue
        d.line([x, y, x + rng.randrange(2, 5), y + rng.randrange(-1, 2)], fill=rust[:3] + (55,))
    return im


def floor_city_b():
    """城区第二套地面：沥青 + 褪色车道线 + 井盖，给大块城区地面换气。"""
    im, d = img(64, 64, hexc("262320"))
    base, patch, line = hexc("2e2a26"), hexc("35302a"), hexc("5a5346")
    grout, stain = hexc("17150f"), hexc("40352a")
    rect(d, 0, 0, 64, 64, base)
    for (x, y, w, h) in ((4, 6, 20, 14), (30, 2, 22, 11), (6, 34, 26, 12), (38, 26, 20, 20)):
        rect(d, x, y, w, h, patch)
    # 褪色车道线：断续两段，边缘磨掉
    for x in range(0, 64, 16):
        rect(d, x + 2, 31, 10, 2, line)
    rng = random.Random(31)
    noise(im, rng, hexc("3c3630"), 120, (12, 38))
    noise(im, rng, grout, 80, (26, 64))
    # 井盖：同心圆 + 四条横栅
    d.ellipse([24, 18, 40, 34], fill=hexc("33302b"))
    d.ellipse([25, 19, 39, 33], outline=hexc("4a453c"))
    for y in range(21, 33, 3):
        d.line([27, y, 37, y], fill=hexc("26231f"))
    for _ in range(5):
        x, y = rng.randrange(2, 58), rng.randrange(2, 58)
        rect(d, x, y, rng.randrange(2, 5), rng.randrange(2, 4), stain[:3] + (34,))
    return im


def wall_tile(theme):
    im, d = img(32, 32, hexc("343b46") if theme == "industrial" else hexc("3a3733"))
    if theme == "industrial":
        base, top, bot = hexc("353c47"), hexc("5b6675"), hexc("1f232a")
        rib, bolt = hexc("2a3039"), hexc("7a8492")
        rect(d, 0, 0, 32, 32, base)
        d.line([0, 0, 31, 0], fill=top)
        d.line([0, 1, 31, 1], fill=top[:3] + (140,))
        d.line([0, 31, 31, 31], fill=bot)
        for x in (7, 23):
            rect(d, x, 4, 2, 24, rib)
        for y in (5, 26):
            px(d, 3, y, bolt)
            px(d, 28, y, bolt)
        rng = random.Random(3)
        noise(im, rng, hexc("151a20"), 40, (20, 60))
        noise(im, rng, hexc("6a5a44"), 14, (20, 50))
    else:
        base, top, bot = hexc("3a3733"), hexc("565049"), hexc("1d1b18")
        stain, rebar = hexc("241f1a"), hexc("6b4a33")
        rect(d, 0, 0, 32, 32, base)
        d.line([0, 0, 31, 0], fill=top)
        d.line([0, 31, 31, 31], fill=bot)
        d.line([15, 2, 15, 29], fill=hexc("2e2a26"))
        rng = random.Random(5)
        noise(im, rng, stain, 55, (25, 70))
        for _ in range(3):
            x = rng.randrange(2, 29)
            y = rng.randrange(3, 28)
            d.line([x, y, x + rng.randrange(2, 5), y + rng.randrange(0, 3)], fill=rebar[:3] + (55,))
    return im

# ---------------------------------------------------------------- props
def wall_tile_broken(theme):
    """破损墙：在标准墙块上开一道缺口露出内部结构，用于转角/受创墙面变体。"""
    im, d = img(32, 32, hexc("343b46") if theme == "industrial" else hexc("3a3733"))
    if theme == "industrial":
        body, inner, edge = hexc("353c47"), hexc("1b2027"), hexc("5b6675")
        rib = hexc("2a3039")
        rect(d, 0, 0, 32, 32, body)
        d.line([0, 0, 31, 0], fill=edge)
        d.line([0, 31, 31, 31], fill=hexc("1f232a"))
        for x in (7, 23):
            rect(d, x, 4, 2, 24, rib)
        # 缺口：右上角掀掉一块，露出深色内腔和一根断管
        d.polygon([(20, 8), (31, 8), (31, 20), (24, 16)], fill=inner)
        d.line([(20, 8), (31, 8)], fill=edge)
        rect(d, 22, 12, 6, 2, hexc("5a4a3a"))
        d.line([26, 10, 29, 14], fill=hexc("101418"))
    else:
        body, inner, edge = hexc("3a3733"), hexc("17140f"), hexc("565049")
        rect(d, 0, 0, 32, 32, body)
        d.line([0, 0, 31, 0], fill=edge)
        d.line([0, 31, 31, 31], fill=hexc("1d1b18"))
        # 缺口 + 露出的钢筋
        d.polygon([(4, 22), (16, 26), (12, 31), (2, 31)], fill=inner)
        for i in range(3):
            d.line([6 + i * 3, 23, 8 + i * 3, 30], fill=hexc("6b4a33"))
        d.line([14, 4, 18, 18], fill=hexc("2a2621"))
    rng = random.Random(41)
    noise(im, rng, hexc("151a20") if theme == "industrial" else hexc("241f1a"), 45, (18, 55))
    return im


def prop_crate():
    im, d = img(16, 16)
    ink, body, light, dark = hexc("120f0b"), hexc("6b4a2a"), hexc("8f6638"), hexc("3d2a18")
    rect(d, 1, 1, 14, 14, ink)
    rect(d, 2, 2, 12, 12, body)
    rect(d, 2, 2, 12, 2, light)
    d.line([2, 2, 13, 13], fill=dark)
    d.line([13, 2, 2, 13], fill=dark)
    rect(d, 2, 2, 2, 12, hexc("7a5531"))
    rect(d, 12, 2, 2, 12, hexc("7a5531"))
    return im

def prop_barrel():
    im, d = img(14, 16)
    ink, body, light, dark = hexc("0e0c09"), hexc("5d4a2c"), hexc("8a6d3c"), hexc("33270f")
    rect(d, 2, 1, 10, 15, ink)
    rect(d, 3, 2, 8, 13, body)
    rect(d, 3, 2, 2, 13, light)
    rect(d, 9, 2, 2, 13, dark)
    for y in (4, 9, 13):
        d.line([3, y, 10, y], fill=hexc("c9992e"))
    rect(d, 4, 1, 6, 1, hexc("6b5a3a"))
    return im

def prop_pipe():
    im, d = img(24, 12)
    ink, body, light, dark = hexc("0c0f12"), hexc("4a5560"), hexc("6f7c88"), hexc("242b33")
    rect(d, 0, 4, 24, 7, ink)
    rect(d, 0, 5, 24, 5, body)
    d.line([0, 5, 23, 5], fill=light)
    d.line([0, 9, 23, 9], fill=dark)
    rect(d, 4, 3, 3, 9, hexc("39424c"))
    rect(d, 16, 3, 3, 9, hexc("39424c"))
    return im

def prop_vent():
    im, d = img(16, 12)
    ink, body, dark = hexc("0c0f12"), hexc("3d454f"), hexc("161b21")
    rect(d, 1, 1, 14, 10, ink)
    rect(d, 2, 2, 12, 8, body)
    for y in (3, 5, 7, 9):
        d.line([3, y, 12, y], fill=dark)
    return im

def prop_rubble():
    im, d = img(20, 14)
    ink, a, b = hexc("0d0f12"), hexc("3a3f47"), hexc("565d68")
    for (x, y, w, h) in ((1, 8, 6, 5), (6, 6, 7, 7), (12, 9, 7, 4), (4, 10, 4, 3)):
        rect(d, x, y, w, h, ink)
        rect(d, x + 1, y + 1, w - 2, h - 2, a)
        d.line([x + 1, y + 1, x + w - 2, y + 1], fill=b)
    return im

def prop_sign():
    im, d = img(16, 16)
    ink, body, hazard = hexc("0b0b0b"), hexc("c9992e"), hexc("141210")
    for i in range(7):
        d.line([8 - i, 2 + i, 8 + i, 2 + i], fill=ink)
    for i in range(6):
        d.line([3 + i, 3 + i, 13 - i, 3 + i], fill=body if i < 5 else ink)
    d.rectangle([6, 6, 9, 10], fill=hazard)
    d.rectangle([6, 11, 9, 13], fill=hazard)
    rect(d, 3, 13, 10, 2, hexc("3a3733"))
    return im

# ---------------------------------------------------------------- facilities (32x40)
FACILITY_PALETTE = {
    "power_node": ("5fd7ff", "1d4a5c"),
    "furnace_valve": ("ff9c45", "5c2f16"),
    "alarm_tower": ("ff5468", "511f28"),
    "surveillance_terminal": ("6fe3a8", "1d4a3a"),
    "jam_zone": ("b07cff", "3a2456"),
    "transfer_point": ("4de1ff", "17404a"),
}

def facility(kind):
    main_c, dark_c = FACILITY_PALETTE[kind]
    c, dk = hexc(main_c), hexc(dark_c)
    ink = hexc("0b0e12")
    im, d = img(32, 40)
    def frame(x, y, w, h):
        rect(d, x, y, w, h, ink)
    if kind == "power_node":
        frame(12, 6, 8, 28)
        rect(d, 13, 7, 6, 26, dk)
        rect(d, 14, 8, 3, 24, c)
        for y in range(10, 32, 5):
            rect(d, 10, y, 12, 3, ink)
            rect(d, 11, y + 1, 10, 1, c)
        frame(7, 32, 18, 6)
        rect(d, 8, 33, 16, 4, hexc("1b2129"))
        rect(d, 8, 33, 16, 1, c)
    elif kind == "furnace_valve":
        frame(8, 30, 16, 8)
        rect(d, 9, 31, 14, 6, hexc("241a14"))
        for i in range(10):
            rect(d, 11 + i, 10 + i // 2, 10 - i, 2, c if i % 2 == 0 else dk)
        d.ellipse([9, 8, 22, 21], outline=ink)
        d.ellipse([10, 9, 21, 20], outline=c)
        rect(d, 15, 14, 2, 12, ink)
        rect(d, 9, 14, 14, 2, ink)
        rect(d, 15, 32, 2, 6, dk)
    elif kind == "alarm_tower":
        frame(13, 10, 6, 24)
        rect(d, 14, 11, 4, 22, hexc("2a2f38"))
        rect(d, 15, 12, 2, 20, hexc("4a525f"))
        rect(d, 9, 4, 14, 8, ink)
        rect(d, 10, 5, 12, 6, dk)
        rect(d, 11, 6, 10, 4, c)
        rect(d, 8, 33, 16, 5, ink)
        rect(d, 9, 34, 14, 3, hexc("20262e"))
        for x in (11, 15, 19):
            rect(d, x, 2, 2, 2, hexc("ffd166"))
    elif kind == "surveillance_terminal":
        frame(6, 12, 20, 18)
        rect(d, 7, 13, 18, 14, hexc("101820"))
        rect(d, 8, 14, 16, 12, dk)
        for y in range(16, 25, 3):
            rect(d, 10, y, 12, 1, c)
        rect(d, 12, 30, 8, 3, ink)
        rect(d, 10, 33, 12, 5, ink)
        rect(d, 11, 34, 10, 3, hexc("202830"))
        rect(d, 6, 8, 3, 4, c)
    elif kind == "jam_zone":
        rect(d, 14, 26, 4, 10, ink)
        rect(d, 15, 27, 2, 9, hexc("3a2a52"))
        d.ellipse([8, 8, 23, 23], outline=ink)
        d.ellipse([9, 9, 22, 22], outline=c)
        d.ellipse([12, 12, 19, 19], outline=dk)
        for r in (6, 10, 14):
            d.arc([16 - r, 16 - r, 16 + r, 16 + r], 200, 340, fill=c)
        rect(d, 12, 35, 8, 3, ink)
        rect(d, 13, 36, 6, 1, dk)
    else:  # transfer_point
        for r in (13, 9, 5):
            d.ellipse([16 - r, 26 - r, 16 + r, 26 + r], outline=c)
        d.ellipse([12, 22, 20, 30], fill=dk)
        d.ellipse([14, 24, 18, 28], fill=c)
        for x in (10, 21):
            rect(d, x, 34, 2, 5, ink)
            rect(d, x, 34, 2, 4, c)
    return im

# ---------------------------------------------------------------- bosses (96x96)
def boss_furnace():
    im, d = img(96, 96)
    ink, iron, iron_l, iron_d = hexc("0a0a0c"), hexc("4a3a30"), hexc("6e5748"), hexc("241b16")
    glow, glow_h = hexc("ff8b43"), hexc("ffe0b0")
    rect(d, 26, 18, 44, 52, ink)
    rect(d, 28, 20, 40, 48, iron)
    rect(d, 28, 20, 40, 6, iron_l)
    rect(d, 28, 62, 40, 6, iron_d)
    for x in range(30, 68, 6):
        rect(d, x, 22, 1, 44, iron_d)
    # shoulders and arms
    for side in (0, 1):
        ax = 12 if side == 0 else 70
        rect(d, ax, 30, 14, 10, ink)
        rect(d, ax + 1, 31, 12, 8, iron_l)
        rect(d, ax + 2, 40, 10, 34, ink)
        rect(d, ax + 3, 41, 8, 32, iron)
        rect(d, ax + 3, 62, 8, 3, iron_d)
        rect(d, ax + 2, 72, 10, 8, ink)
        rect(d, ax + 3, 73, 8, 6, iron_d)
    # furnace chest with glow
    rect(d, 34, 38, 28, 22, ink)
    rect(d, 35, 39, 26, 20, dk_glow := hexc("3a1a10"))
    for i in range(6):
        rect(d, 37, 42 + i * 3, 22 - i % 2, 2, glow if i % 2 == 0 else hexc("ffb066"))
    rect(d, 42, 44, 12, 10, glow_h)
    rect(d, 45, 46, 6, 6, hexc("fff6e0"))
    # head visor
    rect(d, 40, 10, 16, 10, ink)
    rect(d, 41, 11, 14, 8, iron_d)
    rect(d, 43, 13, 10, 2, glow_h)
    # rivets
    for x in (30, 40, 56, 66):
        for y in (22, 58, 66):
            px(d, x, y, hexc("8a7a68"))
    return im

def boss_warden():
    im, d = img(96, 96)
    ink, shell, shell_l = hexc("06080c"), hexc("17323c"), hexc("2b5a68")
    core, core_h = hexc("4de1ff"), hexc("e6ffff")
    # outer broken rings
    for r, a in ((40, 200), (34, 170), (28, 140)):
        d.arc([48 - r, 48 - r, 48 + r, 48 + r], a, a + 240, fill=ink, width=4)
        d.arc([48 - r, 48 - r, 48 + r, 48 + r], a, a + 240, fill=shell_l, width=2)
    # diamond core
    pts = [(48, 20), (72, 48), (48, 76), (24, 48)]
    d.polygon(pts, fill=ink)
    d.polygon([(48, 24), (67, 48), (48, 72), (29, 48)], fill=shell)
    d.polygon([(48, 30), (61, 48), (48, 66), (35, 48)], fill=core)
    d.polygon([(48, 36), (56, 48), (48, 60), (40, 48)], fill=core_h)
    # thrusters
    for x in (30, 58):
        rect(d, x, 78, 8, 10, ink)
        rect(d, x + 1, 79, 6, 8, shell)
        rect(d, x + 2, 85, 4, 3, core)
    return im


# ---------------------------------------------------- facility state variants
def facility_state(kind, active):
    """同一设施的「开/关」两张图：外形一致，只靠灯带、蒸汽、报警光区分状态。

    状态变化交给绘制层的动态光效（facility_sites_1_2._draw_state_accent），
    这里只做「一眼能看出通电/断电」的静态差异，避免玩家远看认不出设施状态。
    """
    base = facility(kind)
    main_c, dark_c = FACILITY_PALETTE[kind]
    c, dk = hexc(main_c), hexc(dark_c)
    ink = hexc("0b0e12")
    im = base.copy()
    d = ImageDraw.Draw(im)
    if active:
        # 通电：沿轮廓补一圈亮边，核心补两处高光。
        glow = c[:3] + (150,)
        for x in range(im.width):
            for y in range(im.height):
                if im.getpixel((x, y))[3] > 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < im.width and 0 <= ny < im.height and im.getpixel((nx, ny))[3] == 0:
                            im.putpixel((nx, ny), glow)
        d.point((16, 12), fill=hexc("ffffff"))
        d.point((16, 20), fill=c[:3] + (235,))
        d.line([(10, 36), (22, 36)], fill=c[:3] + (210,))
    else:
        # 断电：整体压暗一档，指示灯变灰，底座加一圈冷色阴影。
        for x in range(im.width):
            for y in range(im.height):
                r, g, b, a = im.getpixel((x, y))
                if a > 0:
                    im.putpixel((x, y), (int(r * 0.62), int(g * 0.62), int(b * 0.66), a))
        d.point((16, 12), fill=(120, 128, 138, 220))
        d.line([(8, 37), (23, 37)], fill=(10, 12, 16, 190))
    return im

# ---------------------------------------------- city blocks and heavy wreckage
def building_ruin(variant):
    """城区的高楼断墙：56×56，带窗格、破口和钢筋，贴在建筑区地面之上。"""
    im, d = img(56, 56)
    ink = hexc("0d1015")
    body = hexc("333a45") if variant == 0 else hexc("2c333d")
    body2 = hexc("3d4652") if variant == 0 else hexc("363f4b")
    win = hexc("20262e")
    lit = hexc("7fb7c9")
    rust = hexc("6b4a33")
    rect(d, 4, 6, 48, 50, ink)
    rect(d, 6, 8, 44, 46, body)
    for row in range(4):
        for col in range(3):
            x = 9 + col * 13
            y = 12 + row * 10
            rect(d, x, y, 9, 7, win)
            if (row + col + variant) % 3 == 0:
                rect(d, x + 1, y + 1, 4, 3, lit[:3] + (150,))
    # 顶沿与阴影，给立面一点厚度
    rect(d, 6, 8, 44, 3, body2)
    rect(d, 6, 45, 44, 9, hexc("171b21"))
    if variant == 0:
        # 右上被炸开的缺口，露出内部横梁
        rect(d, 34, 30, 16, 16, (10, 12, 16, 255))
        for beam in range(3):
            rect(d, 35, 32 + beam * 5, 13, 2, rust)
        rect(d, 33, 29, 18, 2, ink)
    else:
        # 左侧塌了半面墙，钢筋从缺口里戳出来
        rect(d, 6, 24, 15, 22, (10, 12, 16, 255))
        for bar in range(4):
            d.line([(8, 26 + bar * 5), (14, 23 + bar * 5)], fill=rust)
        rect(d, 5, 23, 17, 2, ink)
    rect(d, 4, 53, 48, 3, hexc("0a0c10"))
    return im

def machine_wreck():
    """大型机械残骸：报废的吊臂与齿轮，56×36，横躺在街面上。"""
    im, d = img(56, 36)
    ink = hexc("0d1015")
    steel = hexc("4a525f")
    steel2 = hexc("353c47")
    rust = hexc("7a5236")
    spark = hexc("ffb347")
    rect(d, 3, 20, 50, 13, ink)
    rect(d, 5, 21, 46, 10, steel2)
    for i in range(6):
        rect(d, 8 + i * 7, 23, 3, 6, steel)
    # 折断的吊臂斜插进地面
    d.line([(12, 22), (30, 4)], fill=ink, width=5)
    d.line([(13, 22), (29, 5)], fill=steel, width=3)
    d.line([(28, 6), (36, 12)], fill=rust, width=2)
    # 半埋的齿轮
    d.ellipse([30, 18, 48, 34], outline=ink)
    d.ellipse([32, 20, 46, 32], outline=steel)
    for tooth in range(6):
        import math as _m
        ang = tooth * (_m.tau / 6.0)
        cx = 39 + int(_m.cos(ang) * 8)
        cy = 26 + int(_m.sin(ang) * 6)
        rect(d, cx - 1, cy - 1, 3, 3, steel)
    d.point((39, 26), fill=hexc("0b0e12"))
    d.point((22, 14), fill=spark)
    return im

# ---------------------------------------------------------------- UI icons
ICON_PALETTE = {
    "back": "9fb4cf", "pause": "9fb4cf", "settings": "9fb4cf", "volume": "9fb4cf",
    "close": "d1687a", "star": "ffd166", "skull": "c9b6e4", "bolt": "7fd6ff",
    "map": "8fe3b0", "bag": "e0a96d",
    # 第三批：把 HUD 与卡片上的文字按钮全部补上图，文字退成陪衬。
    "play": "8fe3b0", "restart": "9fb4cf", "retreat": "e0a96d",
    "focus": "7fd6ff", "burst": "f2a0b5", "recall": "8fe3b0",
    "decoy": "ffd166", "interact": "ffc98a", "heart": "ff6b81",
    "coin": "ffd166", "lock": "c9b6e4", "book": "8fb3e0",
}

def icon(name):
    """16×16 的界面图标：只用 1px 画笔和实心块，保证放大后仍是像素感。"""
    im, d = img(16, 16)
    c = hexc(ICON_PALETTE.get(name, "9fb4cf"))
    ink = hexc("0b0e12")
    if name == "back":
        d.line([(11, 3), (6, 8), (11, 13)], fill=ink, width=3)
        d.line([(11, 3), (6, 8), (11, 13)], fill=c, width=1)
        rect(d, 7, 7, 7, 2, c)
    elif name == "pause":
        rect(d, 4, 3, 3, 10, ink)
        rect(d, 9, 3, 3, 10, ink)
        rect(d, 4, 3, 3, 10, c)
        rect(d, 9, 3, 3, 10, c)
        rect(d, 5, 4, 1, 8, hexc("ffffff"))
        rect(d, 10, 4, 1, 8, hexc("ffffff"))
    elif name == "settings":
        rect(d, 6, 6, 4, 4, c)
        rect(d, 7, 7, 2, 2, ink)
        for x, y, w, h in ((7, 1, 2, 3), (7, 12, 2, 3), (1, 7, 3, 2), (12, 7, 3, 2),
                           (3, 3, 2, 2), (11, 3, 2, 2), (3, 11, 2, 2), (11, 11, 2, 2)):
            rect(d, x, y, w, h, c)
    elif name == "volume":
        rect(d, 3, 6, 3, 4, c)
        d.polygon([(6, 6), (9, 3), (9, 13), (6, 10)], fill=c)
        d.arc([9, 4, 15, 12], -70, 70, fill=c)
    elif name == "close":
        d.line([(4, 4), (12, 12)], fill=ink, width=3)
        d.line([(12, 4), (4, 12)], fill=ink, width=3)
        d.line([(4, 4), (12, 12)], fill=c, width=1)
        d.line([(12, 4), (4, 12)], fill=c, width=1)
    elif name == "star":
        d.polygon([(8, 1), (10, 6), (15, 6), (11, 9), (13, 14), (8, 11), (3, 14), (5, 9), (1, 6), (6, 6)], fill=c)
        d.point((8, 7), fill=hexc("ffffff"))
    elif name == "skull":
        d.ellipse([3, 2, 12, 11], fill=c)
        rect(d, 5, 11, 6, 3, c)
        rect(d, 5, 5, 2, 2, ink)
        rect(d, 9, 5, 2, 2, ink)
        rect(d, 7, 8, 2, 2, ink)
        rect(d, 5, 12, 1, 2, ink)
        rect(d, 8, 12, 1, 2, ink)
        rect(d, 11, 12, 1, 2, ink)
    elif name == "bolt":
        d.polygon([(9, 1), (4, 9), (7, 9), (6, 15), (12, 6), (8, 6)], fill=c)
        d.point((8, 5), fill=hexc("ffffff"))
    elif name == "map":
        rect(d, 2, 3, 12, 10, ink)
        rect(d, 3, 4, 10, 8, c[:3] + (90,))
        d.line([(3, 7), (13, 6)], fill=c)
        d.line([(6, 4), (6, 12)], fill=c)
        rect(d, 9, 8, 2, 2, hexc("ffffff"))
    elif name == "play":
        d.polygon([(4, 2), (4, 14), (13, 8)], fill=ink)
        d.polygon([(5, 4), (5, 12), (11, 8)], fill=c)
        d.point((6, 7), fill=hexc("ffffff"))
    elif name == "restart":
        d.arc([2, 2, 14, 14], 40, 300, fill=ink, width=3)
        d.arc([2, 2, 14, 14], 40, 300, fill=c, width=2)
        d.polygon([(11, 1), (15, 5), (10, 6)], fill=c)
    elif name == "retreat":
        rect(d, 3, 2, 4, 12, c)
        rect(d, 4, 4, 2, 8, ink)
        d.line([(8, 8), (14, 8)], fill=c, width=2)
        d.polygon([(12, 4), (15, 8), (12, 12)], fill=c)
    elif name == "focus":
        d.arc([3, 3, 13, 13], 0, 360, fill=ink, width=2)
        d.arc([3, 3, 13, 13], 0, 360, fill=c, width=1)
        rect(d, 7, 7, 2, 2, c)
        for x, y, w, h in ((6, 0, 3, 1), (6, 15, 3, 1), (0, 6, 1, 3), (15, 6, 1, 3)):
            rect(d, x, y, w, h, c)
    elif name == "burst":
        # 三刃扇形：从下方一点张开，读到"一群刀同时挥出"。
        d.line([(8, 13), (2, 3)], fill=c, width=2)
        d.line([(8, 13), (8, 1)], fill=c, width=2)
        d.line([(8, 13), (14, 3)], fill=c, width=2)
        rect(d, 7, 12, 2, 2, hexc("ffffff"))
        d.point((2, 2), fill=hexc("ffffff"))
        d.point((13, 2), fill=hexc("ffffff"))
    elif name == "recall":
        d.arc([3, 2, 13, 12], 180, 20, fill=c, width=2)
        d.polygon([(2, 3), (7, 4), (3, 8)], fill=c)
        d.line([(10, 9), (10, 14)], fill=c, width=2)
    elif name == "decoy":
        rect(d, 7, 8, 2, 6, c)
        rect(d, 5, 13, 6, 2, c)
        rect(d, 6, 4, 4, 4, c)
        d.arc([2, 1, 14, 11], 200, 340, fill=hexc("ffd166", 140))
        d.point((8, 6), fill=hexc("ffffff"))
    elif name == "interact":
        # 操作杆：底座 + 斜杆 + 圆头，读"拉一下"。
        rect(d, 3, 13, 10, 2, c)
        d.line([(6, 13), (10, 4)], fill=c, width=2)
        d.ellipse([8, 1, 13, 6], fill=c)
        rect(d, 10, 2, 1, 1, hexc("ffffff"))
    elif name == "heart":
        d.ellipse([2, 3, 8, 9], fill=c)
        d.ellipse([8, 3, 14, 9], fill=c)
        d.polygon([(2, 7), (14, 7), (8, 14)], fill=c)
        rect(d, 5, 5, 2, 2, hexc("ffffff"))
    elif name == "coin":
        d.ellipse([2, 2, 14, 14], fill=ink)
        d.ellipse([3, 3, 13, 13], fill=c)
        d.ellipse([5, 5, 11, 11], fill=hexc("8a6a1f"))
        rect(d, 7, 6, 2, 5, c)
    elif name == "lock":
        d.arc([4, 1, 12, 9], 180, 360, fill=c, width=2)
        rect(d, 3, 7, 10, 8, ink)
        rect(d, 4, 8, 8, 6, c)
        rect(d, 7, 10, 2, 3, ink)
    elif name == "book":
        rect(d, 2, 3, 12, 10, ink)
        rect(d, 3, 4, 5, 8, c)
        rect(d, 8, 4, 5, 8, c)
        rect(d, 7, 4, 1, 8, hexc("0b0e12"))
        for y in (6, 8, 10):
            rect(d, 4, y, 3, 1, hexc("0b0e12"))
            rect(d, 9, y, 3, 1, hexc("0b0e12"))
    else:  # bag
        rect(d, 3, 6, 10, 8, ink)
        rect(d, 4, 7, 8, 6, c)
        d.arc([5, 2, 11, 8], 180, 360, fill=c)
        rect(d, 6, 8, 4, 2, hexc("0b0e12"))
    return im

def contact_sheet(paths, out):
    ims = [Image.open(p) for p in paths]
    scale = 3
    pad = 8
    width = sum(i.width * scale + pad for i in ims) + pad
    height = max(i.height * scale for i in ims) + pad * 2
    sheet = Image.new("RGBA", (width, height), (18, 20, 26, 255))
    x = pad
    for i in ims:
        big = i.resize((i.width * scale, i.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, pad))
        x += big.width + pad
    sheet.save(out)

def main():
    outs = {}
    outs["floor_industrial"] = floor_industrial()
    outs["floor_city"] = floor_city()
    outs["floor_industrial_b"] = floor_industrial_b()
    outs["floor_city_b"] = floor_city_b()
    outs["wall_industrial"] = wall_tile("industrial")
    outs["wall_city"] = wall_tile("city")
    outs["wall_industrial_broken"] = wall_tile_broken("industrial")
    outs["wall_city_broken"] = wall_tile_broken("city")
    outs["prop_crate"] = prop_crate()
    outs["prop_barrel"] = prop_barrel()
    outs["prop_pipe"] = prop_pipe()
    outs["prop_vent"] = prop_vent()
    outs["prop_rubble"] = prop_rubble()
    outs["prop_sign"] = prop_sign()
    for kind in FACILITY_PALETTE:
        outs["facility_" + kind] = facility(kind)
        outs["facility_" + kind + "_active"] = facility_state(kind, True)
        outs["facility_" + kind + "_idle"] = facility_state(kind, False)
    outs["building_ruin_1"] = building_ruin(0)
    outs["building_ruin_2"] = building_ruin(1)
    outs["machine_wreck"] = machine_wreck()
    for icon_name in ICON_PALETTE:
        outs["icon_" + icon_name] = icon(icon_name)
    outs["boss_furnace_overseer"] = boss_furnace()
    outs["boss_warden_zero_ai"] = boss_warden()
    paths = []
    for name, im in outs.items():
        p = os.path.join(OUT, name + ".png")
        im.save(p)
        paths.append(p)
    contact_sheet(paths, os.path.join(OUT, "_contact_sheet.png"))
    print("wrote", len(paths), "sprites to", os.path.abspath(OUT))
    # batch 11（P1-01 帧表 / P1-04 墙顶盖与撤离台）单独一个模块，但必须由本入口触发，
    # 否则 CI 的 art-land 只跑 main() 就产不出这几张图。
    import gen_extra
    gen_extra.generate_extra()

if __name__ == "__main__":
    main()
