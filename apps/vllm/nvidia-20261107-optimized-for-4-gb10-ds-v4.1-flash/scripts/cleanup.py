import errno
from pathlib import Path
import shutil
import sys


def cleanup(root, instance, model, worker_config=None):
    if not Path(root).is_absolute() or not Path(model).is_absolute():
        raise ValueError("Expected absolute cache and model paths")
    if not instance or instance in (".", "..") or Path(instance).name != instance:
        raise ValueError(f"Invalid instance name: {instance!r}")
    root = Path(root).resolve()
    if root == root.parent:
        raise ValueError("Cache root cannot be the filesystem root")
    cache = root / instance
    model = Path(model).resolve()
    if cache.is_symlink() or cache == model or model in cache.parents or cache in model.parents:
        raise ValueError(f"Unsafe instance cache path: {cache}")
    if worker_config:
        config = Path(worker_config)
        deployment = config.parent.resolve()
        if (config.parent.is_symlink() or deployment == cache or cache in deployment.parents
                or deployment == model or model in deployment.parents):
            raise ValueError(f"Unsafe worker deployment path: {deployment}")
    if cache.exists():
        shutil.rmtree(cache)
    if worker_config:
        config.unlink(missing_ok=True)
        if deployment == root:
            return
        try:
            deployment.rmdir()
        except FileNotFoundError:
            pass
        except OSError as error:
            if error.errno != errno.ENOTEMPTY:
                raise


if __name__ == "__main__":
    cleanup(*sys.argv[1:])
