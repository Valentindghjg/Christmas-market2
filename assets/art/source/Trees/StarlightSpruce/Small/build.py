"""Starlight Spruce Small (CM2-EVENTROBUX-m): K.run(T.build("StarlightSpruce", "Small")); shapes in ../../tree_common.py.

blender -b --factory-startup --python assets/art/source/Trees/StarlightSpruce/Small/build.py -- --out assets/art/source/Trees/StarlightSpruce/Small/model.blend
"""

import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Trees"]
import cm2_kit as K, tree_common as T  # noqa: E401, E402

K.run(lambda: T.build("StarlightSpruce", "Small"), tier="A")
