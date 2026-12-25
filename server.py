"""Serve the PXE boot script and a small readiness endpoint."""

from __future__ import annotations

import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from typing import Sequence


class RequestHandler(SimpleHTTPRequestHandler):
    """Serve immutable PXE assets and report HTTP readiness."""

    def __init__(self, *args: object, directory: str, **kwargs: object) -> None:
        """Use the configured immutable asset directory."""
        super().__init__(*args, directory=directory, **kwargs)  # type: ignore[arg-type]

    def do_GET(self) -> None:
        """Handle the health path or a static asset request."""
        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write(b"ready\n")
            return
        super().do_GET()

    def log_message(self, format: str, *args: object) -> None:
        """Avoid writing request data into systemd logs."""
        return


def main(arguments: Sequence[str] | None = None) -> None:
    """Serve boot assets until systemd stops the unit."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--assets", required=True)
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8081)
    options = parser.parse_args(arguments)
    handler = partial(RequestHandler, directory=options.assets)
    server = ThreadingHTTPServer((options.host, options.port), handler)
    server.daemon_threads = True
    server.serve_forever()


if __name__ == "__main__":
    main()
