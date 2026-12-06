"""Cuts the owner's illustrated icon sheets (assets/ui/raw, not committed) into assets/ui/png/art/*.png.

Run from the repository root:  python tools/ui/cut_raw.py
Python 3.12 + Pillow. Deterministic: the same sheets always give the same PNGs and manifest.
Exit 1 with CUT_RAW_MISSING <file> or CUT_CELL_EMPTY <file> r<r>c<c>.
Rows with "optional": True are skipped with "[CUT] missing raw, skipped: <file>" while their raw file is missing.
"""

import json
import math
import os
import sys
from collections import deque

from PIL import Image

ROOT = os.getcwd()
RAW_DIR = os.environ.get("CM2_RAW_DIR") or os.path.join(ROOT, "assets", "ui", "raw")
OUT_DIR = os.path.join(ROOT, "assets", "ui", "png", "art")
MANIFEST = os.path.join(ROOT, "assets", "ui", "manifest.json")

ART_SOURCE = (
    "Owner's own images, ChatGPT image tool, 2026-12-01, own motifs "
    "(assets/ui/raw, not committed); cut by tools/ui/cut_raw.py"
)

CANVAS = 256
FIT = 240
MIN_COMPONENT = 5000

# One row per raw sheet; names run row by row; None = cell skipped (no piece, no empty check).
# mirrors: extra piece = flipped copy of a stem.
# gutter: half-width in px of the blank strip the sheet has on each inner cell border; an extra island
# (min_part) whose bounding box reaches that strip is an overhang of a neighbour cell or a splinter and
# is dropped. The cell's main island always stays. Rows without "gutter" cut exactly as before.
# shift_rows: (first, last, down) moves sheet rows first..last (full width) down by `down` px before the cut;
# for a sheet whose bottom-row tips were drawn above the row border with a blank gap below them.
SOURCES = [
    {
        "file": "icon_sheet_1.png",
        "cols": 5,
        "rows": 3,
        "low": 128,
        "high": 235,
        "names": [
            "tile_shop", "tile_quests", "tile_gamepass", "tile_layout", "tile_decorate",
            "tab_supplier", "tab_catalog", "tab_pricing", "tab_employees", "tab_land",
            "tab_analytics", "emblem_save", "icon_cash", "icon_reputation", "arrow_left",
        ],
        "mirrors": {"arrow_right": "arrow_left"},
    },
    {
        "file": "ui_frames_sheet.png",
        "cols": 4,
        "rows": 3,
        "low": 128,
        "high": 235,
        "names": [
            "window_frame", None, None, "card_small",
            "btn_green", "btn_gold", "btn_red", "btn_cream",
            "tab_green", "tab_gold", "pill_card", "btn_x",
        ],
    },
    {
        "file": "garland_strip.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "names": ["garland_strip"],
    },
    {
        "file": "snow_strip.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "names": ["snow_strip"],
    },
    {
        "file": "title_banner_empty.png",
        "cols": 2,
        "rows": 1,
        "low": 128,
        "high": 235,
        "names": ["title_plaque", "barn"],
    },
    {
        "file": "icon_sheet_2.png",
        "cols": 6,
        "rows": 3,
        "low": 235,
        "high": 250,
        "names": [
            "status_done", "status_no", "status_open", "status_locked", "btn_close", "btn_trash",
            "btn_rename", "tree_douglas", "tree_fraser", "tree_noble", "tree_spruce", "icon_timer",
            "icon_hot", "icon_order", "team_1", "team_2", "team_3", "team_4",
        ],
    },
    {
        "file": "icon_sheet_3.png",
        "cols": 6,
        "rows": 3,
        "low": 128,
        "high": 235,
        "min_part": 150,
        "names": [
            "icon_storm", "icon_netting", "icon_cocoa", "icon_radio", "icon_track_jolly", "icon_track_calm",
            "icon_track_dreamy", "icon_track_merry", "icon_decor_shop", "staff_cashier", "staff_worker", "staff_manager",
            "mood_bargain", "mood_fair", "mood_pricey", "mood_toohigh", "advent_door", "advent_special",
        ],
    },
    {
        "file": "icon_sheet_4.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 150,
        "names": ["btn_rotate", "btn_row", "btn_return", "btn_place", "btn_gap_less", "btn_gap_more"],
    },
    {
        "file": "icon_sheet_5.png",
        "cols": 3,
        "rows": 3,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": [
            "tile_advent", "tile_event", "tile_lotmanager",
            "tile_settings", "advent_wreath", "advent_door_closed",
            "advent_door_ready", "advent_door_opened", "snow_cap",
        ],
    },
    {
        "file": "icon_sheet_6.png",
        "cols": 4,
        "rows": 3,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": [
            "pass_cash_x2", "pass_rep_x2", "pass_instant", "pass_vip",
            "shop_starter", "cash_pinecone", "cash_sleigh", "cash_cabin",
            "cash_village", "cash_mountain", "boost_cash", "boost_rested",
        ],
    },
    {
        "file": "icon_sheet_7.png",
        "cols": 2,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["settings_find_players", "settings_sound"],
    },
    {
        "file": "icon_sheet_8.png",
        "cols": 3,
        "rows": 2,
        "low": 245,  # sheet 8 symbols carry a semi-transparent glow backdrop: only the (near) opaque body stays
        "high": 254,
        "min_part": 100,
        "names": ["reveal_cash", "reveal_reputation", "reveal_boost", None, "badge_limited", "advent_door_missed"],
    },
    {
        # reveal_shine is a soft glow: its alpha stays soft (no threshold remap), only the faint fringe goes.
        "file": "icon_sheet_8.png",
        "cols": 3,
        "rows": 2,
        "low": 12,
        "high": 255,
        "names": [None, None, None, "reveal_shine", None, None],
    },
    {
        "file": "icon_sheet_9.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["decor_AdventWreath", "decor_AdventStarLantern", "decor_AdventCandyLamp", "decor_AdventSnowman", "decor_AdventGingerbreadHut", "decor_AdventReindeerSleigh"],
    },
    {
        "file": "icon_sheet_10.png",
        "cols": 5,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["decor_CandleArch", "decor_CandleLanternPost", "decor_CandleWreathStand", "decor_CandleMiniFir", "decor_CandleStarSled", "decor_FrostSnowflakeArch", "decor_FrostIceLantern", "decor_FrostIgloo", "decor_FrostPolarBear", "decor_FrostCrystalFir"],
    },
    {
        "file": "icon_sheet_11.png",
        "cols": 3,
        "rows": 3,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["decor_MarketGiftPile", "decor_MarketSnowyBench", "decor_MarketFirewoodStack", "decor_MarketSkateSign", "decor_MarketSantaMailbox", "decor_MarketLanternRow", "decor_MarketLightArch", "decor_MarketCarouselHorse", "decor_MarketChristmasPyramid"],
    },
    {
        "file": "icon_sheet_12.png",
        "cols": 2,
        "rows": 1,
        "low": 128,
        "high": 235,
        "names": ["btn_owned", "badge_owned"],
    },
    {
        "file": "icon_sheet_13.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["event_candlelight", "event_frost", "event_fair", "event_christmaseve", "community_boost", "vip_guest"],
    },
    {
        "file": "icon_sheet_14.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["btn_cash_plus", "offer_cash", "chip_clock", "chip_trend", "chip_multiplier", "toast_star"],
    },
    {
        "file": "icon_sheet_15.png",
        "cols": 2,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["toast_plate", None, "fx_confetti", None],
    },
    {
        # fx_sparkle and fx_burst are soft glows: their alpha stays soft (second pass on the same sheet).
        "file": "icon_sheet_15.png",
        "cols": 2,
        "rows": 2,
        "low": 24,
        "high": 255,
        "min_part": 100,
        "names": [None, "fx_sparkle", None, "fx_burst"],
    },
    {
        "file": "lantern_boardwalk.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorLanternBoardwalk"],
    },
    {
        "file": "classic_farm_truck.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorFarmTruck"],
    },
    {
        "file": "giant_snow_globe_v2.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorSnowGlobe"],
    },
    {
        "file": "workshop_elf_v2.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorWorkshopElf"],
    },
    {
        "file": "toy_train_loop.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorToyTrain"],
    },
    {
        "file": "snow_maker.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorSnowMaker"],
    },
    {
        "file": "father_christmas.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorFatherChristmas"],
    },
    {
        "file": "christmas_photo_corner.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorPhotoCorner"],
    },
    {
        "file": "village_express_train_v2.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_DecorVillageExpress"],
    },
    {
        "file": "frostcrown_fir.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_TreeFrostcrown"],
    },
    {
        "file": "hollyberry_spruce.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_TreeHollyberry"],
    },
    {
        "file": "candlelight_fir.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_EventTreeCandlelight"],
    },
    {
        "file": "starlight_spruce.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_EventTreeStarlight"],
    },
    {
        "file": "snowberry_pine.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_EventTreeSnowberry"],
    },
    {
        "file": "advent_gift_crate.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["product_EventDecorPack"],
    },
    {
        # Batch 21, radio window (CM2-LIVEFIX1).
        "file": "festive_music_icons.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["radio_jolly", "radio_calm", "radio_dreamy", "radio_merry", "radio_off", "radio_header"],
    },
    {
        # Batch 18, winter goods 1-8 (CM2-SEASON2). Cells 4 (sled) and 5 (mittens) are clipped by the
        # sheet's own gutter: skipped until the owner redoes them.
        "file": "winter_icon_sheet.png",
        "cols": 4,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "gutter": 20,
        "names": [
            "good_firewood_bundle", "good_wool_scarf", "good_snow_shovel", None,
            None, "good_snow_boots", "good_ice_skates", "good_snowshoes",
        ],
    },
    {
        # Batch 19, winter goods 9-16 (CM2-SEASON2). Cells 2 (toboggan) and 8 (firework battery) are clipped
        # by the sheet's own gutter: skipped until the owner redoes them.
        "file": "new_year_icon_sheet.png",
        "cols": 4,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "gutter": 20,
        "names": [
            "good_winter_jacket", None, "good_ski_set", "good_snowboard",
            "good_sparkler_box", "good_rocket_bundle", "good_firework_fountain", None,
        ],
    },
    {
        # Redo of sheet cell 18/4 as a single picture (PC-47); optional: skipped while the raw file is missing.
        "file": "good_wooden_sled.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "optional": True,
        "names": ["good_wooden_sled"],
    },
    {
        # Redo of sheet cell 18/5 as a single picture (PC-47); optional: skipped while the raw file is missing.
        "file": "good_knit_mittens.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "optional": True,
        "names": ["good_knit_mittens"],
    },
    {
        # Redo of sheet cell 19/2 as a single picture (PC-47); optional: skipped while the raw file is missing.
        "file": "good_toboggan.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "optional": True,
        "names": ["good_toboggan"],
    },
    {
        # Redo of sheet cell 19/8 as a single picture (PC-47); optional: skipped while the raw file is missing.
        "file": "good_firework_battery.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "optional": True,
        "names": ["good_firework_battery"],
    },
    {
        # Batch 20, winter events, decor and season emblem (CM2-SEASON2).
        "file": "winter_new_year_sheet_3.png",
        "cols": 4,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "gutter": 20,
        "names": [
            "event_newyear", "event_icefestival", "event_snowgames", "decor_WinterSnowLantern",
            "decor_WinterIceSculpture", "decor_WinterCountdownClock", "decor_WinterSnowCastle", "season_winter",
        ],
    },
    {
        # Batch 22, big buttons and daily-reward tiles (CM2-ART22; docs name it icon_sheet_22).
        "file": "festive_buttons_cards.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["btn_big_green", "btn_big_wood", "day_tile", "day_tile_today", "day_tile_claimed", "day_tile_big"],
    },
    {
        # Batch 23, VIP guest window icons (CM2-ART22; docs name it icon_sheet_23).
        "file": "shopper_bag_goodbye.png",
        "cols": 3,
        "rows": 1,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "names": ["vip_portrait", "vip_shop", "vip_send_away"],
    },
    {
        # Batch 24/25, supplier tree icons (CM2-TREEICONS; docs name it icon_sheet_24); optional: skipped while
        # the raw file is missing.
        "file": "evergreen_tree_icons.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "optional": True,
        "names": ["tree_balsam", "tree_norway", "tree_whitepine", "tree_concolor", "tree_serbian", "tree_nordmann"],
    },
    {
        # Batch 24/25, supplier tree icons (CM2-TREEICONS; docs name it icon_sheet_25); optional: skipped while
        # the raw file is missing. The bottom row's tips sit at y 450-477 above a blank gap; shift_rows rejoins
        # them to their trees at y 546 so the top cells stay clean and the bottom trees keep their tips.
        "file": "special_tree_icons.png",
        "cols": 3,
        "rows": 2,
        "low": 128,
        "high": 235,
        "min_part": 100,
        "shift_rows": (438, 477, 68),
        "optional": True,
        "names": ["tree_korean", "tree_spanish", "tree_golden", "tree_cypress", "tree_cedar", "tree_giantnoble"],
    },
    {
        "file": "advent_backdrop.png",
        "cols": 1,
        "rows": 1,
        "low": 128,
        "high": 235,
        "names": ["advent_backdrop"],
    },
]

# Stem -> (mode, pixelSize, sliceCenterPx; tile: tile size in logical units = pixelSize / 4) Stems not listed use the icon mode.
# slice: nine-slice, sliceCenterPx = (left, top, right, bottom) in pixels; stretch: plain image; tile: tiled;
# fit: icon mode on a larger square canvas (pixelSize[0]).
LAYOUTS = {
    "window_frame": ("slice", (464, 480), (84, 84, 380, 396)),
    "card_small": ("slice", (352, 352), (48, 48, 304, 304)),
    "btn_green": ("slice", (500, 200), (60, 60, 440, 140)),
    "btn_gold": ("slice", (500, 200), (60, 60, 440, 140)),
    "btn_red": ("slice", (500, 200), (60, 60, 440, 140)),
    "btn_owned": ("slice", (600, 200), (100, 60, 500, 140)),
    "btn_cream": ("slice", (492, 196), (60, 60, 432, 136)),
    "tab_green": ("slice", (452, 448), (64, 64, 388, 384)),
    "tab_gold": ("slice", (452, 448), (64, 64, 388, 384)),
    "pill_card": ("slice", (520, 212), (104, 104, 416, 108)),
    "btn_x": ("stretch", (384, 376), None),
    "garland_strip": ("tile", (1024, 108), (256, 27)),
    "snow_strip": ("tile", (1024, 76), (256, 19)),
    "title_plaque": ("slice", (688, 152), (120, 48, 568, 132)),
    "snow_cap": ("slice", (420, 132), (72, 40, 348, 44)),
    "advent_backdrop": ("stretch", (1024, 672), None),
    "toast_plate": ("slice", (600, 200), (120, 64, 480, 136)),
    "btn_big_green": ("slice", (600, 200), (100, 60, 500, 140)),
    "btn_big_wood": ("slice", (600, 200), (100, 60, 500, 140)),
    "day_tile": ("slice", (352, 352), (96, 96, 256, 256)),
    "day_tile_today": ("slice", (352, 352), (96, 96, 256, 256)),
    "day_tile_claimed": ("slice", (352, 352), (96, 96, 256, 256)),
    "day_tile_big": ("slice", (352, 352), (96, 96, 256, 256)),
    "product_DecorLanternBoardwalk": ("fit", (512, 512), None),
    "product_DecorFarmTruck": ("fit", (512, 512), None),
    "product_DecorSnowGlobe": ("fit", (512, 512), None),
    "product_DecorWorkshopElf": ("fit", (512, 512), None),
    "product_DecorToyTrain": ("fit", (512, 512), None),
    "product_DecorSnowMaker": ("fit", (512, 512), None),
    "product_DecorFatherChristmas": ("fit", (512, 512), None),
    "product_DecorPhotoCorner": ("fit", (512, 512), None),
    "product_DecorVillageExpress": ("fit", (512, 512), None),
    "product_TreeFrostcrown": ("fit", (512, 512), None),
    "product_TreeHollyberry": ("fit", (512, 512), None),
    "product_EventTreeCandlelight": ("fit", (512, 512), None),
    "product_EventTreeStarlight": ("fit", (512, 512), None),
    "product_EventTreeSnowberry": ("fit", (512, 512), None),
    "product_EventDecorPack": ("fit", (512, 512), None),
    "good_wooden_sled": ("fit", (256, 256), None),
    "good_knit_mittens": ("fit", (256, 256), None),
    "good_toboggan": ("fit", (256, 256), None),
    "good_firework_battery": ("fit", (256, 256), None),
}


def pixels(image):
    """Flat pixel list (getdata is deprecated from Pillow 13)."""
    getter = getattr(image, "get_flattened_data", None) or image.getdata
    return list(getter())


def fail(message):
    sys.stderr.write(message + "\n")
    sys.exit(1)


def remap_alpha(img, low, high):
    lut = []
    for a in range(256):
        if a < low:
            lut.append(0)
        elif a >= high:
            lut.append(255)
        else:
            lut.append(round((a - low) * 255 / (high - low)))
    r, g, b, a = img.split()
    return Image.merge("RGBA", (r, g, b, a.point(lut)))


def components(alpha, width, height):
    """4-connected components of alpha > 0. Returns (labels, sizes, centroid sums, bboxes x0, y0, x1, y1)."""
    labels = [0] * (width * height)
    sizes = [0]
    sums = [(0, 0)]
    boxes = [(0, 0, 0, 0)]
    count = 0
    for start in range(width * height):
        if alpha[start] == 0 or labels[start] != 0:
            continue
        count += 1
        labels[start] = count
        queue = deque([start])
        size = 0
        sx = 0
        sy = 0
        x0, y0 = width, height
        x1, y1 = -1, -1
        while queue:
            p = queue.popleft()
            y, x = divmod(p, width)
            size += 1
            sx += x
            sy += y
            x0 = min(x0, x)
            x1 = max(x1, x)
            y0 = min(y0, y)
            y1 = max(y1, y)
            if x > 0 and alpha[p - 1] != 0 and labels[p - 1] == 0:
                labels[p - 1] = count
                queue.append(p - 1)
            if x < width - 1 and alpha[p + 1] != 0 and labels[p + 1] == 0:
                labels[p + 1] = count
                queue.append(p + 1)
            if y > 0 and alpha[p - width] != 0 and labels[p - width] == 0:
                labels[p - width] = count
                queue.append(p - width)
            if y < height - 1 and alpha[p + width] != 0 and labels[p + width] == 0:
                labels[p + width] = count
                queue.append(p + width)
        sizes.append(size)
        sums.append((sx, sy))
        boxes.append((x0, y0, x1, y1))
    return labels, sizes, sums, boxes


def in_gutter(box, cols, rows, width, height, gutter):
    """True when the box reaches the blank strip (half-width gutter px) around an inner cell border."""
    x0, y0, x1, y1 = box
    for c in range(1, cols):
        line = c * width // cols
        if x0 <= line + gutter and x1 >= line - gutter - 1:
            return True
    for r in range(1, rows):
        line = r * height // rows
        if y0 <= line + gutter and y1 >= line - gutter - 1:
            return True
    return False


def bleed(img):
    """Alpha-0 pixels take the RGB of the nearest alpha >= 128 pixel (multi-source BFS); alpha stays 0."""
    width, height = img.size
    px = pixels(img)
    source = [-1] * (width * height)
    queue = deque()
    for p in range(width * height):
        if px[p][3] >= 128:
            source[p] = p
            queue.append(p)
    while queue:
        p = queue.popleft()
        y, x = divmod(p, width)
        neighbours = []
        if x > 0:
            neighbours.append(p - 1)
        if x < width - 1:
            neighbours.append(p + 1)
        if y > 0:
            neighbours.append(p - width)
        if y < height - 1:
            neighbours.append(p + width)
        for q in neighbours:
            if source[q] == -1:
                source[q] = source[p]
                queue.append(q)
    out = []
    for p in range(width * height):
        r, g, b, a = px[p]
        if a == 0 and source[p] != -1:
            sr, sg, sb, _ = px[source[p]]
            out.append((sr, sg, sb, 0))
        else:
            out.append((r, g, b, a))
    result = Image.new("RGBA", (width, height))
    result.putdata(out)
    return result


def finish(piece, canvas=CANVAS):
    """Steps (e) to (g) on a cleaned, eroded cell image; canvas = square output size in pixels."""
    fit = canvas * FIT // CANVAS
    bbox = piece.getchannel("A").getbbox()
    cropped = piece.crop(bbox)
    w, h = cropped.size
    scale = fit / max(w, h)
    nw = max(1, round(w * scale))
    nh = max(1, round(h * scale))
    scaled = cropped.resize((nw, nh), Image.LANCZOS)
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    out.paste(scaled, ((canvas - nw) // 2, (canvas - nh) // 2))
    r, g, b, a = out.split()
    a = a.point([0 if v < 8 else v for v in range(256)])
    out = Image.merge("RGBA", (r, g, b, a))
    return bleed(out)


# Stem -> source rows cleared at the bottom of the alpha bounding box (ragged speck fringe of the raw sheet).
TRIM_BOTTOM = {"btn_owned": 8}


def finish_layout(piece, size, trim_bottom=0):
    """Layout pieces: crop to the alpha bounding box, resize to exactly size, clean alpha, bleed."""
    bbox = piece.getchannel("A").getbbox()
    if trim_bottom:
        r, g, b, a = piece.split()
        a.paste(0, (0, bbox[3] - trim_bottom, piece.width, piece.height))
        piece = Image.merge("RGBA", (r, g, b, a))
        bbox = piece.getchannel("A").getbbox()
    scaled = piece.crop(bbox).resize(size, Image.LANCZOS)
    r, g, b, a = scaled.split()
    a = a.point([0 if v < 8 else v for v in range(256)])
    return bleed(Image.merge("RGBA", (r, g, b, a)))


def shift_rows(img, first, last, down):
    """Moves rows first..last (full width) down by `down` px; the vacated rows become transparent."""
    width = img.size[0]
    band = img.crop((0, first, width, last + 1))
    out = img.copy()
    out.paste((0, 0, 0, 0), (0, first, width, last + 1))
    out.paste(band, (0, first + down))
    return out


def cut_source(source):
    path = os.path.join(RAW_DIR, source["file"])
    if not os.path.isfile(path):
        if source.get("optional"):
            print("[CUT] missing raw, skipped: " + source["file"])
            return []
        fail("CUT_RAW_MISSING " + source["file"])
    img = remap_alpha(Image.open(path).convert("RGBA"), source["low"], source["high"])
    width, height = img.size
    if "shift_rows" in source:
        img = shift_rows(img, *source["shift_rows"])
    cols, rows = source["cols"], source["rows"]
    alpha = pixels(img.getchannel("A"))
    labels, sizes, sums, boxes = components(alpha, width, height)
    gutter = source.get("gutter")

    best = {}
    for label in range(1, len(sizes)):
        cx = sums[label][0] / sizes[label]
        cy = sums[label][1] / sizes[label]
        cell = (math.floor(cy * rows / height), math.floor(cx * cols / width))
        if sizes[label] < MIN_COMPONENT:
            continue
        if cell not in best or sizes[label] > sizes[best[cell]]:
            best[cell] = label

    px = pixels(img)
    pieces = []
    for index, stem in enumerate(source["names"]):
        if stem is None:
            continue
        row, col = divmod(index, cols)
        label = best.get((row, col))
        if label is None:
            fail("CUT_CELL_EMPTY %s r%dc%d" % (source["file"], row + 1, col + 1))
        keep = {label}
        min_part = source.get("min_part")
        if min_part:
            for other in range(1, len(sizes)):
                if sizes[other] < min_part:
                    continue
                if gutter is not None and other != label and in_gutter(boxes[other], cols, rows, width, height, gutter):
                    continue
                ox = sums[other][0] / sizes[other]
                oy = sums[other][1] / sizes[other]
                if (math.floor(oy * rows / height), math.floor(ox * cols / width)) == (row, col):
                    keep.add(other)
        out = []
        for p in range(width * height):
            if labels[p] not in keep:
                out.append((px[p][0], px[p][1], px[p][2], 0))
                continue
            y, x = divmod(p, width)
            edge = (
                x == 0
                or x == width - 1
                or y == 0
                or y == height - 1
                or labels[p - 1] not in keep
                or labels[p + 1] not in keep
                or labels[p - width] not in keep
                or labels[p + width] not in keep
            )
            r, g, b, a = px[p]
            out.append((r, g, b, 0 if edge else a))
        cell_img = Image.new("RGBA", (width, height))
        cell_img.putdata(out)
        layout = LAYOUTS.get(stem)
        if layout is None:
            final = finish(cell_img)
        elif layout[0] == "fit":
            final = finish(cell_img, layout[1][0])
        else:
            final = finish_layout(cell_img, layout[1], TRIM_BOTTOM.get(stem, 0))
        pieces.append((stem, final, "%s r%dc%d" % (source["file"], row + 1, col + 1)))
        for mirror, original in source.get("mirrors", {}).items():
            if original == stem:
                flipped = final.transpose(Image.FLIP_LEFT_RIGHT)
                pieces.append((mirror, flipped, "%s r%dc%d mirrored" % (source["file"], row + 1, col + 1)))
    return pieces


def main():
    pieces = []
    for source in SOURCES:
        pieces.extend(cut_source(source))

    os.makedirs(OUT_DIR, exist_ok=True)
    entries = []
    for stem, image, origin in pieces:
        image.save(os.path.join(OUT_DIR, stem + ".png"), optimize=True)
        layout = LAYOUTS.get(stem)
        if layout is None:
            pixel = [CANVAS, CANVAS]
        else:
            pixel = [layout[1][0], layout[1][1]]
        logical = [pixel[0] // 4, pixel[1] // 4]
        entry = {
            "name": "art_" + stem,
            "file": "art/" + stem + ".png",
            "logicalSize": logical if layout is not None else [64, 64],
            "pixelSize": pixel,
            "tint": False,
        }
        if layout is not None and layout[0] == "slice":
            entry["sliceCenterPx"] = list(layout[2])
            entry["sliceScale"] = 0.25
        if layout is not None and layout[0] == "tile":
            entry["tileSizeLogical"] = list(logical)
        entry["source"] = origin
        entries.append(entry)
    entries.sort(key=lambda e: e["name"])

    with open(MANIFEST, encoding="utf-8") as handle:
        manifest = json.load(handle)
    kept = [p for p in manifest["pieces"] if not p["name"].startswith("art_")]
    manifest["pieces"] = kept + entries
    manifest["artSource"] = ART_SOURCE
    with open(MANIFEST, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(manifest, handle, indent=1, ensure_ascii=False)
        handle.write("\n")
    print("[CUT] wrote %d pieces" % len(entries))


main()
