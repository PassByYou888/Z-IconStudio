"""Fake zSD Studio (SD.Cpp Studio) async HTTP API used only by smoke_test.ps1.

Endpoints implemented (compatible with zSDCPP-LF docs/ASYNC_HTTP_API.md):
  GET  /health, /v1/health
  POST /v1/jobs, /v1/images/generations
  GET  /v1/jobs/{id}
  GET  /v1/jobs/{id}/images/{index}
  POST /v1/jobs/{id}/cancel

It never renders diffusion images; it returns tests/fixtures/raw_black_icon.png
(a synthetic black-background icon) so the Z-IconStudio HTTP client, polling,
download, transparent chroma-key and error paths can be tested deterministically.
"""
import argparse
import json
import os
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser()
ap.add_argument('--port', type=int, default=18799)
ap.add_argument('--token', default='')
ap.add_argument('--record', default='')
ap.add_argument('--source', default=os.path.join(HERE, 'fixtures', 'raw_black_icon.png'))
ap.add_argument('--delay', type=float, default=0.25)
ap.add_argument('--fail-job', action='store_true')
ap.add_argument('--fail-image', action='store_true')
args = ap.parse_args()

JOBS = {}
LOCK = threading.Lock()
STATE = {'created': 0}


def _image_bytes():
    if args.fail_image:
        return b''
    with open(args.source, 'rb') as f:
        return f.read()


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *a):
        pass

    def _json(self, code, obj):
        raw = json.dumps(obj, ensure_ascii=False).encode('utf-8')
        self.send_response(code)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def _auth(self):
        if not args.token:
            return True
        h = self.headers.get('Authorization', '')
        k = self.headers.get('X-API-Key', '')
        if h == 'Bearer ' + args.token or k == args.token:
            return True
        self._json(401, {'ok': False, 'error': 'unauthorized'})
        return False

    def do_GET(self):
        path = self.path.split('?')[0]
        if path in ('/health', '/v1/health'):
            self._json(200, {
                'ok': True, 'service': 'zSDStudio', 'version': '2.1.2-fake',
                'api_version': 1, 'address': f'127.0.0.1:{args.port}',
                'auth': bool(args.token), 'queue': {'queued': 0, 'running': 0},
                'workers': 1, 'backend': 'cpu', 'requests': 1,
            })
            return
        if not self._auth():
            return
        if path.startswith('/v1/jobs/') and path.endswith('/images/0'):
            data = _image_bytes()
            if not data:
                self._json(404, {'ok': False, 'error': 'image_not_found'})
                return
            self.send_response(200)
            self.send_header('Content-Type', 'image/png')
            self.send_header('Content-Length', str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        if path.startswith('/v1/jobs/'):
            jid = path.split('/')[3]
            with LOCK:
                job = JOBS.get(jid)
            if not job:
                self._json(404, {'ok': False, 'error': 'job_not_found'})
                return
            age = time.time() - job['created']
            if age < args.delay:
                status, images, err, elapsed = 'running', [], '', 0
            elif args.fail_job:
                status, images, err, elapsed = 'failed', [], 'fake model failure: sampler crashed', age * 1000
            else:
                status, err, elapsed = 'completed', '', age * 1000
                images = [{
                    'index': 0, 'filename': 'fake_00001.png', 'path': '',
                    'mime': 'image/png', 'width': 256, 'height': 256,
                    'bytes': len(_image_bytes()),
                    'download_url': f'/v1/jobs/{jid}/images/0',
                }]
            self._json(200, {
                'ok': True, 'id': jid, 'job_id': job['job_id'], 'source': 'api',
                'status': status, 'state_text': status,
                'prompt': job['body'].get('prompt', ''),
                'negative_prompt': job['body'].get('negative_prompt', ''),
                'model': job['body'].get('model', 'sd-turbo'),
                'width': job['body'].get('width', 512),
                'height': job['body'].get('height', 512),
                'steps': job['body'].get('steps', 4),
                'cfg_scale': job['body'].get('cfg_scale', 1.0),
                'seed': job['body'].get('seed', 4242),
                'batch_count': job['body'].get('count', 1),
                'worker': 1, 'elapsed_ms': elapsed, 'error': err,
                'backend': 'cpu', 'device': 'fake',
                'image_count': len(images), 'images': images,
            })
            return
        self._json(404, {'ok': False, 'error': 'not_found'})

    def do_POST(self):
        path = self.path.split('?')[0]
        n = int(self.headers.get('Content-Length', '0') or '0')
        raw = self.rfile.read(n) if n else b'{}'
        try:
            body = json.loads(raw.decode('utf-8'))
        except Exception:
            body = {}
        if not self._auth():
            return
        if path in ('/v1/jobs', '/v1/images/generations'):
            if not body.get('prompt'):
                self._json(400, {'ok': False, 'error': 'prompt_required'})
                return
            with LOCK:
                STATE['created'] += 1
                n_job = STATE['created']
                jid = f'zsd-{n_job}'
                JOBS[jid] = {'job_id': n_job, 'created': time.time(), 'body': body}
            if args.record:
                try:
                    os.makedirs(os.path.dirname(args.record), exist_ok=True)
                    with open(args.record, 'w', encoding='utf-8') as f:
                        json.dump(body, f, ensure_ascii=False, indent=2)
                except Exception:
                    pass
            self._json(202, {
                'ok': True, 'accepted': True, 'id': jid, 'job_id': n_job,
                'status': 'queued', 'status_url': f'/v1/jobs/{jid}',
                'poll_interval_ms': 100,
            })
            return
        if path.startswith('/v1/jobs/') and path.endswith('/cancel'):
            jid = path.split('/')[3]
            with LOCK:
                job = JOBS.get(jid)
            if job:
                job['created'] = time.time() - args.delay - 1
            self._json(200, {'ok': True, 'id': jid, 'cancelled': True})
            return
        self._json(404, {'ok': False, 'error': 'not_found'})


if __name__ == '__main__':
    ThreadingHTTPServer(('127.0.0.1', args.port), Handler).serve_forever()