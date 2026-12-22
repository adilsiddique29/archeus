#!/usr/bin/env python3
"""See the website on this Mac: starts it and opens it in the browser. Works from any folder. Control-C stops it.
Usage: python3 tools/preview.py [--no-open] [folder]        (folder: dist/client unless given)"""
import http.server, os, re, sys, webbrowser
from pathlib import Path

args = [a for a in sys.argv[1:] if a != '--no-open']
ROOT = Path(args[0]).resolve() if args else Path(__file__).resolve().parent.parent / 'dist' / 'client'


class Handler(http.server.SimpleHTTPRequestHandler):
    """The standard file server, plus byte ranges: without them Safari won't play a film and no browser can skip in one."""
    def __init__(self, *a, **k):
        super().__init__(*a, directory=str(ROOT), **k)

    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache')
        self.send_header('Accept-Ranges', 'bytes')
        super().end_headers()

    def send_head(self):
        self.left = None
        m = re.fullmatch(r'bytes=(\d*)-(\d*)', self.headers.get('Range', ''))
        path = self.translate_path(self.path)
        if not m or not any(m.groups()) or not os.path.isfile(path):
            return super().send_head()
        size, (a, b) = os.path.getsize(path), m.groups()
        start = int(a) if a else max(0, size - int(b))
        end = min(int(b), size - 1) if a and b else size - 1
        if start > end:
            self.send_response(416); self.send_header('Content-Range', f'bytes */{size}'); self.send_header('Content-Length', '0'); self.end_headers()
            return None
        f = open(path, 'rb'); f.seek(start); self.left = end - start + 1
        self.send_response(206)
        self.send_header('Content-Type', self.guess_type(path))
        self.send_header('Content-Range', f'bytes {start}-{end}/{size}')
        self.send_header('Content-Length', str(self.left))
        self.end_headers()
        return f

    def copyfile(self, src, out):
        try:
            if self.left is None:
                return super().copyfile(src, out)
            while self.left > 0 and (d := src.read(min(1 << 18, self.left))):
                out.write(d); self.left -= len(d)
        except (BrokenPipeError, ConnectionResetError):
            pass          # the browser moved on: usual while skipping in a film

    def log_message(self, *a):
        pass


class Server(http.server.ThreadingHTTPServer):
    request_queue_size = 128
    allow_reuse_address = False       # a port another server holds must count as taken


if __name__ == '__main__':
    if not (ROOT / 'index.html').is_file():
        sys.exit(f'No website in {ROOT}')
    for port in range(8000, 8050):
        try:
            server = Server(('127.0.0.1', port), Handler)
            break
        except OSError:
            continue
    else:
        sys.exit('No free port between 8000 and 8049.')
    url = f'http://127.0.0.1:{port}/'
    print(f'archeus website: {url}\nPress Control-C to stop.', flush=True)
    if '--no-open' not in sys.argv:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print('\nStopped.')
