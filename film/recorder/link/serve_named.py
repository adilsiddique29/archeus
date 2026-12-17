"""The Mac app's own server for the films' iPhone sync, unchanged and read only, with one thing set in this process only:
the name the Mac gives itself to a paired iPhone outside the real app (link_sync.TEST_MAC_NAME, "Deck Tutor test Mac"),
which a film shows. Usage: FILM_APP=<app code dir> FILM_MAC_NAME=<name> FILM_SERVE_SCRIPT=<server file> python3 serve_named.py
(the link itself is switched on by the environment the app reads: TUTOR_STATE_DIR, ARCHEUS_LINK=on, ARCHEUS_LINK_PORT,
ARCHEUS_LINK_CODE; in that test mode it listens on 127.0.0.1 only and advertises nothing)."""
import os, runpy, sys
code = os.environ['FILM_APP']
name = os.environ.get('FILM_MAC_NAME', "Maya's MacBook Pro")
sys.path.insert(0, code)
import link_sync
link_sync.TEST_MAC_NAME = name
_bind = link_sync.bind
def bind(*a, **k):               # an app that lends APP_ID (OMFS) has its row's name set at bind: set ours after it
    r = _bind(*a, **k)
    link_sync.TEST_MAC_NAME = name
    return r
link_sync.bind = bind
script = os.environ.get('FILM_SERVE_SCRIPT') or os.path.join(code, 'serve_tutor.py')
sys.argv[0] = script
runpy.run_path(script, run_name='__main__')
