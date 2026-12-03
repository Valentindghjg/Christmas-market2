"""Eastern White Pine Medium (CM2-G9d): K.run(T.build("EasternWhitePine", "Medium")); shapes in ../../tree_common.py.

blender -b --factory-startup --python assets/art/source/Trees/EasternWhitePine/Medium/build.py -- --out assets/art/source/Trees/EasternWhitePine/Medium/model.blend
"""

import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Trees"]
import cm2_kit as K, tree_common as T  # noqa: E401, E402

K.run(lambda: T.build("EasternWhitePine", "Medium"), tier="A")
