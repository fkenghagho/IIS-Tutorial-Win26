import argparse
import os
import sys


def get_desktop_url(desktop_url: str | None = None) -> str:
    """Resolve the remote desktop URL from an explicit value or environment."""
    if desktop_url:
        return desktop_url
    prefix = os.environ.get("JUPYTERHUB_SERVICE_PREFIX", "/")
    if not prefix.endswith("/"):
        prefix += "/"
    return f"{prefix}desktop/"


def open_desktop_sidecar(
    desktop_url: str | None = None,
    title: str = "Desktop",
    anchor: str = "right",
    height: str = "75vh",
    min_height: str = "500px",
):
    """Open or replace a JupyterLab Sidecar pane displaying the remote desktop."""
    from IPython.display import HTML, display
    from sidecar import Sidecar

    resolved_url = get_desktop_url(desktop_url)
    global _ACTIVE_DESKTOP_SIDECAR
    try:
        if _ACTIVE_DESKTOP_SIDECAR is not None:
            _ACTIVE_DESKTOP_SIDECAR.close()
    except NameError:
        pass
    except Exception:
        pass

    sc = Sidecar(title=title, anchor=anchor)
    _ACTIVE_DESKTOP_SIDECAR = sc

    with sc:
        display(
            HTML(
                f"""
        <style>
          body.p-mod-override-cursor .desktop-iframe-wrap {{
            position: relative;
            pointer-events: none;
          }}
          body.p-mod-override-cursor .desktop-iframe-wrap::before {{
            content: "";
            position: absolute;
            inset: 0;
            background: transparent;
          }}
        </style>
        <div style="font-family:monospace;font-size:12px;padding:4px 8px;background:#f4f4f4;">
          <a href="{resolved_url}" target="_blank" rel="noopener">Open in new tab: {resolved_url}</a>
        </div>
        <div class="desktop-iframe-wrap" style="width:100%;height:{height};min-height:{min_height};">
          <iframe src="{resolved_url}" style="width:100%;height:100%;border:0;"></iframe>
        </div>
        """
            )
        )
    print(f"[launcher.py] Opened Desktop sidecar at {resolved_url}")
    return sc


def verify_environment() -> int:
    """Validate that required desktop proxy packages are importable at container startup."""
    missing = []
    for mod in ("sidecar", "IPython"):
        try:
            __import__(mod)
        except ImportError:
            missing.append(mod)
    if missing:
        print(f"[launcher.py] Missing optional modules: {', '.join(missing)}", file=sys.stderr)
    else:
        print(f"[launcher.py] Verified desktop helper imports; default URL: {get_desktop_url()}")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Desktop helper for JupyterLab / notebooks")
    parser.add_argument(
        "--check",
        action="store_true",
        help="Run startup import/URL check and exit immediately",
    )
    args, _ = parser.parse_known_args(argv)

    if args.check:
        return verify_environment()

    if "ipykernel" in sys.modules:
        open_desktop_sidecar()
        return 0

    print(
        "[launcher.py] Use --check in entrypoint.sh, or import open_desktop_sidecar() in a notebook."
    )
    return 0


if __name__ == "__main__":
    exit_code = main()
    if "ipykernel" not in sys.modules:
        sys.exit(exit_code)
