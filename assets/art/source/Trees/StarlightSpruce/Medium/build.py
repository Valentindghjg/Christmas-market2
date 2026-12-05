"""Starlight Spruce Medium (CM2-EVENTROBUX-m): K.run(T.build("StarlightSpruce", "Medium")); shapes in ../../tree_common.py.

blender -b --factory-startup --python assets/art/source/Trees/StarlightSpruce/Medium/build.py -- --out assets/art/source/Trees/StarlightSpruce/Medium/model.blend
"""

import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Trees"]
import cm2_kit as K, tree_common as T  # noqa: E401, E402

K.run(lambda: T.build("StarlightSpruce", "Medium"), tier="A")
