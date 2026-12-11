import errno
from pathlib import Path
import shutil
import sys


def remove_empty(directory):
    try:
        directory.rmdir()
    except FileNotFoundError:
        pass
    except OSError as error:
        if error.errno != errno.ENOTEMPTY:
            raise


def cleanup(root, instance, version, model, worker_dir=None):
    if not Path(root).is_absolute() or not Path(model).is_absolute():
        raise ValueError("Expected absolute cache and model paths")
    for name in (instance, version):
        if not name or name in (".", "..") or Path(name).name != name:
            raise ValueError(f"Invalid cache path component: {name!r}")
    instance_dir = Path(root).resolve() / instance
    version_dir = instance_dir / version
    model_dir = Path(model).resolve()
    caches = (instance_dir / "huggingface", version_dir / "runtime", version_dir / "vllm")
    for directory in (instance_dir, version_dir, *caches):
        if directory.is_symlink():
            raise ValueError(f"Refusing to clean a linked cache path: {directory}")
    for directory in caches:
        if model_dir.is_relative_to(directory) or directory.is_relative_to(model_dir):
            raise ValueError(f"Cache overlaps model directory: {directory}")
    for directory in caches:
        if directory.exists():
            shutil.rmtree(directory)
    for directory in (version_dir, instance_dir):
        if directory != model_dir:
            remove_empty(directory)

    if worker_dir:
        deployment = Path(worker_dir)
        patches = deployment / "patches"
        if deployment.is_symlink() or patches.is_symlink():
            raise ValueError(f"Refusing to clean linked deployment directories: {deployment}")
        (deployment / "docker-compose.json").unlink(missing_ok=True)
        for name in ("mtp_v030_patched.py", "draft_vocab_en_code_47k.txt"):
            (patches / name).unlink(missing_ok=True)
        remove_empty(patches)
        remove_empty(deployment)


if __name__ == "__main__":
    cleanup(*sys.argv[1:])
