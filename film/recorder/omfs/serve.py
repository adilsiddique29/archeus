"""The OMFS app's own server for the film: the installed app's code (read only), a throwaway deck and state, and the app's
dev-only FakeRecorder behind the lecture seam, so a lecture "records" with no microphone. The fake's clock is the film's
clock: the recorder sends GET /film/clock?t=<film seconds> on every frame, so the live transcript keeps film time however
slowly the frames are captured. Usage (env as boot.cjs sets it): python3 serve.py"""
import json, os, sys, types, urllib.parse
sys.path.insert(0, os.path.expanduser('~/Library/Application Support/archeus OMFS/code'))
sys.path.insert(0, os.environ['LECTURE_FAKE_DIR'])          # lecture_fake.py, the app's dev tool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
if os.environ.get('FILM_MAC_NAME'):           # the iPhone sync shots: the test link's Mac shows the film's name
    import link_sync
    _bind = link_sync.bind
    def _named(*a, **k):
        r = _bind(*a, **k)
        link_sync.TEST_MAC_NAME = os.environ['FILM_MAC_NAME']
        return r
    link_sync.bind = _named
import omfs_serve as app
from lecture_fake import FakeRecorder
from lecture_script import script, written

# The written slides: the app's own "Let the engine write them" path, answered from the script. No key, no model, no network.
_writer = types.SimpleNamespace(engine_ready=lambda: True, retrieve=lambda text, k=3: [],
                                ask_model=lambda prompt, hits, **k: (json.dumps(written), 'claude'))
app.consult_mod = lambda: _writer

FILM = [0.0]
def _clock(h):
    q = urllib.parse.parse_qs(urllib.parse.urlparse(h.path).query)
    FILM[0] = float(q.get('t', ['0'])[0])
    h._json(200, {'t': FILM[0]})
app.ROUTES_GET['/film/clock'] = _clock

app.LECTURE_BACKEND = FakeRecorder(app, speed=1.0, clock=lambda: FILM[0], finish_secs=0.2)
app.LECTURE_BACKEND.script = list(script())
app.LECTURE_BACKEND.input = {'name': 'MacBook Pro Microphone', 'rate': 16000, 'ch': 1, 'bluetooth': False}
with app.Srv(('127.0.0.1', app.PORT), app.H) as httpd:
    print('OMFS film server ready', flush=True)
    httpd.serve_forever()
