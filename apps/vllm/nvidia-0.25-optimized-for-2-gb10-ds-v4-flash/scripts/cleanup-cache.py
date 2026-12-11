import errno
from pathlib import Path
import shutil
import sys


def cleanup(cache, model):
    if cache.parent.is_symlink() or cache.is_symlink():
        raise ValueError(f"Refusing to clean linked instance cache: {cache}")
    if not cache.exists():
        return
    cache = cache.resolve()
    model = model.resolve()
    if cache == model or cache in model.parents or model in cache.parents:
        raise ValueError(f"Cache overlaps model directory: {cache}")
    shutil.rmtree(cache)
    try:
        cache.parent.rmdir()
    except OSError as error:
        if error.errno != errno.ENOTEMPTY:
            raise


if __name__ == "__main__":
    cleanup(Path(sys.argv[1]), Path(sys.argv[2]))
