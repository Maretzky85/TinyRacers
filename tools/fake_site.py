#!/usr/bin/env python3
"""A stand-in for sikoramarek.com/games/<game>/, for tests: serves FOLDER on PORT. A file called stall* stops halfway. usage: tools/fake_site.py PORT FOLDER"""
import functools, os, sys, time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
ThreadingHTTPServer.handle_error = lambda *a: None          # the game hangs up on a file that is too long
class H(SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        if not self.path.startswith("/files/stall"): return super().do_GET()
        b = open(self.translate_path(self.path), "rb").read()
        self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers()
        self.wfile.write(b[:len(b) // 2]); self.wfile.flush(); time.sleep(20)
ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), functools.partial(H, directory=sys.argv[2])).serve_forever()
