import errno
import hashlib
from pathlib import Path
import shutil
import sys


def cleanup(directory, instance_deployment, env_digest):
    if not directory.exists():
        return
    scripts = directory / "scripts"
    managed = directory == instance_deployment
    if directory.is_symlink() or scripts.is_symlink() or (managed and directory.parent.is_symlink()):
        raise ValueError(f"Refusing to clean linked deployment directories: {directory}")
    env_file = directory / ".env.dspark"
    if not managed:
        if (env_file.is_symlink() or not env_file.is_file()
                or hashlib.sha256(env_file.read_bytes()).hexdigest() != env_digest):
            print(f"Warning: Preserving shared worker files with unverified ownership: {directory}", file=sys.stderr)
            return
    (directory / "docker-compose.dspark.yml").unlink(missing_ok=True)
    (scripts / "recipe-entrypoint.sh").unlink(missing_ok=True)
    if managed:
        (directory / "docker-compose.vl-sidecar.yml").unlink(missing_ok=True)
        vision = scripts / "vision-exp"
        if vision.is_symlink():
            vision.unlink()
        elif vision.is_dir():
            shutil.rmtree(vision)
    env_file.unlink(missing_ok=True)
    if managed:
        for path in (scripts, directory, directory.parent):
            try:
                path.rmdir()
            except FileNotFoundError:
                continue
            except OSError as error:
                if error.errno != errno.ENOTEMPTY:
                    raise


if __name__ == "__main__":
    cleanup(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3])
