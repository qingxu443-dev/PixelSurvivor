"""PixelSurvivor 1.2 — Boss 逐帧表与地图关键美术的追加生成器（batch 11）。

与 tools/art_1_2/gen_art.py 同一套「手写像素、无 AI、无外部素材」口径，
但拆成独立模块，避免主生成器继续膨胀。gen_art.py 的 main() 在末尾调用
generate_extra() 把这里的图一起写进 assets/art_1_2/。

产出：
  boss_furnace_overseer_sheet.png   4×4 帧表（每格 96×96 → 384×384）
  boss_warden_zero_ai_sheet.png     同上
  wall_cap_industrial.png           64×12 墙顶盖（受光边 + 铆钉）
  wall_cap_city.png                 64×12
  evac_pad.png                      128×128 撤离台地面标记
  proxy_sheet_contact.png           审阅用的帧表缩略图（下划线开头不进运行时）
"""
import math, os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art_1_2")

FRAME = 96
COLS = 4
ROWS = 4

# 与 systems/boss_anim_1_2.gd 的表一一对应：帧表里的手臂角度就是运行时姿态表的角度，
# 这样「美术第 6 格」和「代码第 6 格」是同一格，不会出现图动代码不动的错位。
WINDUP_ARMS = [(35.0, 0.62), (5.0, 0.78), (-30.0, 0.92), (-62.0, 1.02)]
BRACE_ARM = (-70.0, 1.04)
RELEASE_ARMS = [(8.0, 1.20), (58.0, 1.30), (34.0, 1.02)]
WINDUP_LEAN = [-0.03, -0.07, -0.10, -0.115]
RELEASE_LEAN = [0.20, 0.26, 0.20]

# 帧号布局（与 systems/boss_sheet_1_2.gd 的 frame_for 保持一致）：
#   row0 0-3   idle
#   row1 4-7   windup
#   row2 8     brace
#   row2 9-11  release
#   row3 12-13 phase（二阶段转换）
#   row3 14-15 expose（弱点暴露）


def hexc(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def rect(d, x, y, w, h, c):
    if w <= 0 or h <= 0:
        return
    d.rectangle([int(x), int(y), int(x + w - 1), int(y + h - 1)], fill=c)


def cell():
    im = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def blend(c, k):
    """按 k 往白/黑偏，做「蓄力过曝」「暴露发白」这类状态差。"""
    if k >= 0:
        return (int(c[0] + (255 - c[0]) * k), int(c[1] + (255 - c[1]) * k),
                int(c[2] + (255 - c[2]) * k), c[3])
    k = -k
    return (int(c[0] * (1 - k)), int(c[1] * (1 - k)), int(c[2] * (1 - k)), c[3])


def limb(d, ox, oy, deg, reach, thick, outer, inner, facing=1.0):
    """像素手臂：沿角度铺一串方块，末段收窄。

    比 PIL 的旋转矩形更像手绘：转角处是阶梯而不是斜线，
    放大 3 倍后仍然是明暗两色的块面。
    """
    rad = math.radians(deg)
    dx, dy = facing * math.cos(rad), math.sin(rad)
    steps = max(6, int(reach * 13))
    pts = []
    for i in range(steps):
        t = i / float(steps - 1)
        pts.append((ox + dx * reach * 13.0 * t, oy + dy * reach * 13.0 * t))
    # 两遍铺：先把所有外轮廓铺满，再压内芯。
    # 一遍铺完再一遍内芯会在相邻方块之间留下梳齿状的缝，放大后像梯子。
    # 轮廓比内芯粗 2px，两遍都用同一个步长，边缘才不会变成锯齿梳。
    for x, y in pts:
        rect(d, int(x) - (thick + 2) // 2, int(y) - (thick + 2) // 2, thick + 2, thick + 2, outer)
    for x, y in pts:
        rect(d, int(x) - thick // 2, int(y) - thick // 2, thick, thick, inner)


def weapon(d, x, y, deg, facing, dark, light):
    """短柄 + 方形锤头。
    以前用「暗框 + 两道亮条」画锤头，放大后是横条纹，会被看成梯子；
    现在只留一圈描边加一条受光边，块面更干净。
    """
    rad = math.radians(deg)
    hx = int(x + facing * math.cos(rad) * 6)
    hy = int(y + math.sin(rad) * 6)
    w, h = 13, 9
    rect(d, hx - w // 2 - 1, hy - h // 2 - 1, w + 2, h + 2, dark)
    rect(d, hx - w // 2, hy - h // 2, w, h, light)
    rect(d, hx - w // 2, hy - h // 2, w, 2, blend(light, 0.22))
    rect(d, hx - w // 2, hy + h // 2 - 2, w, 2, blend(light, -0.32))


# ---------------------------------------------------------------- 熔炉监管者
def furnace_frame(idx):
    im, d = cell()
    ink, iron, iron_l, iron_d = hexc("0a0a0c"), hexc("4a3a30"), hexc("6e5748"), hexc("241b16")
    glow, glow_h = hexc("ff8b43"), hexc("ffe0b0")
    if idx <= 3:
        stage, sub, lean, glow_k = "idle", idx, 0.0, 0.22 + 0.04 * (idx % 2)
        idle_deg = (64.0, 70.0, 76.0, 70.0)[idx]
        arms = [(idle_deg, 0.90), (idle_deg, 0.90)]
    elif idx <= 7:
        stage, sub = "windup", idx - 4
        lean, glow_k = WINDUP_LEAN[sub], 0.24 + 0.16 * (sub + 1)
        arms = [WINDUP_ARMS[sub], WINDUP_ARMS[sub]]
    elif idx == 8:
        stage, sub, lean, glow_k = "brace", 0, -0.11, 0.92
        arms = [BRACE_ARM, BRACE_ARM]
    elif idx <= 11:
        stage, sub = "release", idx - 9
        lean, glow_k = RELEASE_LEAN[sub], 0.72
        arms = [RELEASE_ARMS[sub], RELEASE_ARMS[sub]]
    elif idx <= 13:
        stage, sub = "phase", idx - 12
        lean, glow_k = 0.04, 0.62 + 0.12 * sub
        arms = [(52.0, 0.95), (52.0, 0.95)]
    else:
        stage, sub = "expose", idx - 14
        lean, glow_k = 0.02, 1.0
        arms = [(64.0, 0.88), (64.0, 0.88)]

    ox = int(lean * 30)
    # 躯干
    rect(d, 26 + ox, 18, 44, 52, ink)
    rect(d, 28 + ox, 20, 40, 48, iron)
    rect(d, 28 + ox, 20, 40, 6, iron_l)
    rect(d, 28 + ox, 62, 40, 6, iron_d)
    for x in range(30 + ox, 68 + ox, 6):
        rect(d, x, 22, 1, 44, iron_d)
    for x in (30 + ox, 40 + ox, 56 + ox, 66 + ox):
        for y in (22, 58, 66):
            d.point((x, y), fill=hexc("8a7a68"))
    # 胸腔炉膛：亮度直接写进帧里，运行时不用再叠一层中心光
    rect(d, 34 + ox, 38, 28, 22, ink)
    core = blend(glow, glow_k * 0.55)
    rect(d, 35 + ox, 39, 26, 20, hexc("3a1a10"))
    for i in range(6):
        w = 22 - i % 2
        rect(d, 37 + ox, 42 + i * 3, w, 2, blend(glow, 0.15 + glow_k * 0.5) if i % 2 == 0 else core)
    hot = blend(glow_h, glow_k * 0.7)
    rect(d, 42 + ox, 44, 12, 10, hot)
    rect(d, 45 + ox, 46, 6, 6, blend(hexc("fff6e0"), min(1.0, glow_k)))
    # 头与面罩
    rect(d, 40 + ox, 10, 16, 10, ink)
    rect(d, 41 + ox, 11, 14, 8, iron_d)
    rect(d, 43 + ox, 13, 10, 2, blend(glow_h, 0.2 + glow_k * 0.5))
    # 双臂（帧表里烘进图，运行时不再画程序化手臂）
    # 肩膀落在躯干侧缘（26..74）上，不要让手臂从身体外面凭空长出来。
    for side, ax in ((0, 24 + ox), (1, 72 + ox)):
        facing = 1.0
        deg, reach = arms[side]
        # 姿态表里的角度是「朝右挥」的度数；左臂按 180-θ 镜像，才是往左外侧伸。
        # 只取反 x 分量（facing=-1）会把"朝右前伸"变成"伸进自己胸腔"。
        if side == 0:
            deg = 180.0 - deg
        # 手不能伸到格子外面：超了会被图集边界切掉，游戏里看到的是断臂。
        _dx = math.cos(math.radians(deg))
        _limit = ((80.0 - ax) / _dx) if _dx > 0.0 else ((ax - 16.0) / max(0.01, -_dx))
        reach = min(reach, _limit / 13.0)
        shoulder_y = 32 if stage != "release" else 30
        rect(d, ax - 5, shoulder_y - 5, 10, 10, ink)
        rect(d, ax - 4, shoulder_y - 4, 8, 8, iron_l)
        rect(d, ax - 4, shoulder_y - 4, 8, 3, iron)
        limb(d, ax, shoulder_y, deg, reach, 7, ink, iron, facing)
        tipx = ax + facing * math.cos(math.radians(deg)) * reach * 13.0
        tipy = shoulder_y + math.sin(math.radians(deg)) * reach * 13.0
        weapon(d, tipx, tipy, deg, facing, ink, iron_l)
    # 阶段/暴露：胸腔裂缝与指示灯
    if stage == "phase":
        for i in range(4):
            rect(d, 30 + ox + i * 8, 24 + (i % 2) * 34, 3, 10, hexc("ff5468"))
    if stage == "expose":
        for i in range(5):
            rect(d, 36 + ox + i * 5, 40 + (i % 3) * 5, 2, 12, blend(hexc("ffffff"), 0.4))
        rect(d, 41 + ox, 43, 14, 12, blend(glow_h, 0.55))
    return im


# ---------------------------------------------------------------- 零号监管 AI
def warden_frame(idx):
    im, d = cell()
    ink, shell, shell_l = hexc("06080c"), hexc("17323c"), hexc("2b5a68")
    core, core_h = hexc("4de1ff"), hexc("e6ffff")
    if idx <= 3:
        stage, sub, rot, core_k, ring_gap = "idle", idx, 12.0 * idx, 0.30 + 0.05 * (idx % 2), 0
        lean = 0.0
    elif idx <= 7:
        stage, sub = "windup", idx - 4
        rot, core_k, ring_gap = 18.0 + 26.0 * sub, 0.42 + 0.14 * (sub + 1), 0
        lean = WINDUP_LEAN[sub]
    elif idx == 8:
        stage, sub, rot, core_k, ring_gap = "brace", 0, 120.0, 1.0, 0
        lean = -0.11
    elif idx <= 11:
        stage, sub = "release", idx - 9
        rot, core_k, ring_gap = 130.0 + 40.0 * sub, 0.86, 8 + 4 * sub
        lean = RELEASE_LEAN[sub]
    elif idx <= 13:
        stage, sub = "phase", idx - 12
        rot, core_k, ring_gap = 200.0 + 30.0 * sub, 0.7 + 0.2 * sub, 4
        lean = 0.04
    else:
        stage, sub = "expose", idx - 14
        rot, core_k, ring_gap = 260.0, 1.0, 12
        lean = 0.0

    cx = 48 + int(lean * 22)
    cy = 44
    # 三段断裂监测环：像素点串 + 两处缺口，环随帧转动（像系统在扫描）。
    # 用点串而不是矢量弧：3 倍放大后边缘仍是方块，和立绘的像素感一致。
    for r, span in ((40, 250), (34, 210), (28, 170)):
        gap = 90 + ring_gap
        a0 = 20 + rot
        steps = max(12, int(span / 3.0))
        for i in range(steps):
            ang = math.radians(a0 + span * i / steps)
            # 每圈留两个对称缺口，环才像"断裂"而不是脏点
            if (i / steps) * 360.0 % 360.0 < gap * 0.5:
                continue
            x = cx + math.cos(ang) * r
            y = cy + math.sin(ang) * r
            rect(d, x - 1, y - 1, 3, 3, shell_l)
            d.point((int(x), int(y)), fill=shell)
    # 菱形核心
    d.polygon([(cx, cy - 28), (cx + 24, cy), (cx, cy + 28), (cx - 24, cy)], fill=ink)
    d.polygon([(cx, cy - 24), (cx + 19, cy), (cx, cy + 24), (cx - 19, cy)], fill=shell)
    d.polygon([(cx, cy - 18), (cx + 13, cy), (cx, cy + 18), (cx - 13, cy)], fill=blend(core, core_k * 0.5))
    d.polygon([(cx, cy - 12), (cx + 8, cy), (cx, cy + 12), (cx - 8, cy)], fill=blend(core_h, core_k * 0.8))
    # 推进器：火焰长度按核心强度变
    flame = 4 + int(6 * core_k)
    for x in (cx - 18, cx + 10):
        rect(d, x, cy + 30, 8, 10, ink)
        rect(d, x + 1, cy + 31, 6, 8, shell)
        rect(d, x + 2, cy + 39, 4, flame, blend(core, 0.2 + core_k * 0.4))
    if stage == "phase":
        for i in range(3):
            rect(d, cx - 26 + i * 20, cy - 34, 3, 6, hexc("ff5468"))
    if stage == "expose":
        for i in range(6):
            ang = math.radians(60 * i)
            rect(d, cx + math.cos(ang) * 30 - 1, cy + math.sin(ang) * 30 - 1, 3, 3, blend(core_h, 0.3))
    return im


def sheet(boss_name):
    box = Image.new("RGBA", (FRAME * COLS, FRAME * ROWS), (0, 0, 0, 0))
    for idx in range(COLS * ROWS):
        f = furnace_frame(idx) if boss_name == "furnace_overseer" else warden_frame(idx)
        box.paste(f, ((idx % COLS) * FRAME, (idx // COLS) * FRAME), f)
    return box


# ---------------------------------------------------------------- 地图关键美术
def wall_cap(theme):
    """64×12 的墙顶盖：上缘受光、第二行高光、下半段压暗，右端留一段铆钉。

    墙体现在只用整块 64×64 面板平铺，顶部靠 2px 程序化亮线，远看像一块平板；
    换成这张盖片后，墙有了"顶面厚度"，和下方的投影一起构成顶面/立面关系。
    """
    im = Image.new("RGBA", (64, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if theme == "city":
        edge, mid, low, bolt = hexc("6b7d95"), hexc("39465a"), hexc("202833"), hexc("9fb0c4")
    else:
        edge, mid, low, bolt = hexc("7a6248"), hexc("3c2f26"), hexc("22191332"), hexc("b39a72")
    rect(d, 0, 0, 64, 2, edge)
    rect(d, 0, 2, 64, 1, blend(edge, 0.22))
    rect(d, 0, 3, 64, 4, mid)
    rect(d, 0, 7, 64, 5, hexc("1a1e26") if theme == "city" else hexc("1a1310"))
    # 每 16px 一格铆钉，打破整条盖片的直线感
    for x in (4, 20, 36, 52):
        rect(d, x, 4, 2, 2, bolt)
    # 接缝：两块盖片拼起来时能看到一格台阶
    rect(d, 62, 0, 1, 8, hexc("10141a", 120))
    return im


def evac_pad():
    """128×128 撤离台地面标记：双圈 + 四向箭头 + 危险斜纹。

    现有撤离台只有运行时的两个圆环和十字，站在上面看不出"这是撤离点"；
    这张地面图叠在环下面，给一个静态的地标底，便于在暗图里一眼定位。
    """
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = 64
    # 配色跟运行时撤离环同族（青绿），别用暖黄——暖黄在暗图上会读成"道具"而不是"撤离点"。
    teal = hexc("8fe6c8")
    teal_d = hexc("3f8f7a")
    warm = hexc("e8fff4")
    # 外圈与内圈：低透明度，避免盖住运行时的高亮环
    d.ellipse([c - 60, c - 60, c + 60, c + 60], outline=(*teal_d[:3], 150), width=3)
    d.ellipse([c - 52, c - 52, c + 52, c + 52], outline=(*teal_d[:3], 90), width=1)
    # 四向箭头
    for k in range(4):
        ang = math.radians(90 * k)
        ax, ay = c + math.cos(ang) * 40, c + math.sin(ang) * 40
        d.polygon([(ax + math.cos(ang) * 8, ay + math.sin(ang) * 8),
                   (ax + math.cos(ang + 2.5) * 8, ay + math.sin(ang + 2.5) * 8),
                   (ax + math.cos(ang - 2.5) * 8, ay + math.sin(ang - 2.5) * 8)],
                  fill=(*warm[:3], 170))
    # 危险斜纹只在四个角，不压中心
    for corner in ((10, 10, 1, 1), (118, 10, -1, 1), (10, 118, 1, -1), (118, 118, -1, -1)):
        cx, cy, sx, sy = corner
        for i in range(4):
            d.line([(cx + sx * i * 4, cy), (cx, cy + sy * i * 4)], fill=(*warm[:3], 120), width=2)
    # 中心十字：和运行时的十字对齐
    rect(d, c - 1, c - 22, 2, 44, (*teal[:3], 110))
    rect(d, c - 22, c - 1, 44, 2, (*teal[:3], 110))
    return im


def contact(paths, out):
    thumb = 64
    cols = 6
    rows = (len(paths) + cols - 1) // cols
    sheet_im = Image.new("RGBA", (cols * (thumb + 8) + 8, rows * (thumb + 20) + 8), (18, 18, 22, 255))
    for i, p in enumerate(paths):
        im = Image.open(p).convert("RGBA")
        im.thumbnail((thumb, thumb), Image.NEAREST)
        x = 8 + (i % cols) * (thumb + 8)
        y = 8 + (i // cols) * (thumb + 20)
        sheet_im.paste(im, (x, y), im)
    sheet_im.save(out)


def generate_extra():
    os.makedirs(OUT, exist_ok=True)
    outs = {
        "boss_furnace_overseer_sheet": sheet("furnace_overseer"),
        "boss_warden_zero_ai_sheet": sheet("warden_zero_ai"),
        "wall_cap_industrial": wall_cap("industrial"),
        "wall_cap_city": wall_cap("city"),
        "evac_pad": evac_pad(),
    }
    written = []
    for name, im in outs.items():
        p = os.path.join(OUT, name + ".png")
        im.save(p)
        written.append(p)
    contact(written, os.path.join(OUT, "_batch11_contact.png"))
    print("batch 11: wrote", len(written), "sprites")
    return written


if __name__ == "__main__":
    generate_extra()
