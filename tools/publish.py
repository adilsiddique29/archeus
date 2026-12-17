#!/usr/bin/env python3
"""Makes the folder you upload to a web host. Run: python3 tools/publish.py   (PUBLISHING.md has every step)

Reads dist/client (never changes it) and site-settings.json, and writes:
  publish/site    the website, ready for any host
  publish/films   the six films, only when films_domain is set (for Cloudflare, which refuses files over 25 MiB)
"""
import hashlib, html, json, pathlib, re, shutil, sys
ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / 'dist' / 'client', ROOT / 'publish'
SITE, FILMS = OUT / 'site', OUT / 'films'
LIMIT = 25 * 1024 * 1024

cfg = json.loads((ROOT / 'site-settings.json').read_text(encoding='utf-8'))
def host(key):
    v = re.sub(r'^https?://', '', cfg.get(key, '').strip()).strip('/').lower()
    if v and not re.fullmatch(r'[a-z0-9-]+(\.[a-z0-9-]+)+', v): sys.exit(f'site-settings.json: "{key}" should look like example.com, not "{v}"')
    return v
domain, films = host('domain'), host('films_domain')
publisher, email, state = (cfg.get(k, '').strip() for k in ('publisher_name', 'contact_email', 'state'))

if OUT.exists(): shutil.rmtree(OUT)
shutil.copytree(SRC, SITE, ignore=shutil.ignore_patterns('.*'))

def swap(s, old, new, times=1):
    if s.count(old) != times: sys.exit(f'publish.py expected this text {times} time(s) in index.html, found {s.count(old)}: {old[:70]}')
    return s.replace(old, new)

# Sign-in works only on the Codex host, so here a visitor's plan is saved in their own browser, and the legal pages say so.
p = SITE / 'index.html'; s = p.read_text(encoding='utf-8')
s = swap(s, '<body id="top" data-hosted>', '<body id="top">')
s = swap(s, '<p>On the website you can sign in to save a display name and the apps you chose. Keep your sign-in secure. You’re responsible for activity under your account.</p>',
         '<p>The website has no accounts. If you save a display name and a plan, they stay in your browser.</p>')
s = swap(s, '<li>The website stores only your display name and the apps you chose, and only if you sign in.</li>',
         '<li>The website keeps your display name and the apps you chose in your own browser. We don’t receive them.</li>')
s, n = re.subn(r' *<p><strong>Signing in\.</strong>.*?</p>\n', '', s); assert n == 1
s = swap(s, '<strong>Without signing in.</strong>', '<strong>Your plan.</strong>')
s = swap(s, 'The sign-in service sets cookies needed to keep you signed in. We use your browser’s session storage to carry your app choices through sign-in. The website', 'The website')
s = swap(s, 'OpenAI for website sign-in, our website host,', 'our website host')
s = swap(s, 'We keep your website profile until you ask us to delete it. To delete it, email <mark>[contact email]</mark>.', 'Your website profile is in your browser. Clear this site’s data there to delete it.')
for blank, value in (('[Publisher name]', publisher), ('[contact email]', email), ('[State]', state)):
    if value: s = s.replace(f'<mark>{blank}</mark>', html.escape(value))
p.write_text(s, encoding='utf-8')
blanks = sorted(set(re.findall(r'<mark>(\[.*?\])</mark>', s)))
draft = 'class="draft"' in s

# A new film gets a new address, so nobody is shown an old copy.
ver = {f.name: hashlib.md5(f.read_bytes()).hexdigest()[:10] for f in (SITE / 'assets').glob('*.mp4')}

pages = sorted(SITE.glob('*.html'))
for p in pages:
    s = p.read_text(encoding='utf-8').replace('data-profile>Sign in<', 'data-profile>My profile<')
    s = re.sub(r'assets/([\w-]+\.mp4)(\?v=\w+)?', lambda m: f'assets/{m[1]}?v={ver[m[1]]}', s)
    if domain:
        path = '' if p.name == 'index.html' else p.stem
        s = s.replace('<meta property="og:image" content="assets/', f'<meta property="og:image" content="https://{domain}/assets/')
        s = s.replace('</head>', f'<link rel="canonical" href="https://{domain}/{path}">\n<meta property="og:url" content="https://{domain}/{path}">\n</head>', 1)
    if films: s = re.sub(r'(src=")assets/([\w-]+\.mp4)', rf'\1https://{films}/\2', s)
    p.write_text(s, encoding='utf-8')
if films:
    FILMS.mkdir()
    for f in (SITE / 'assets').glob('*.mp4'): shutil.move(str(f), FILMS / f.name)

(SITE / '404.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Page not found · archeus</title><link rel="icon" href="/assets/orb.png">
<style>@font-face{font-family:FK;src:url(/assets/FKGroteskTrial-Regular.otf)}body{margin:0;min-height:100vh;display:grid;place-content:center;justify-items:center;gap:18px;background:#080a10;color:#eef1f8;font:18px/1.5 FK,system-ui,sans-serif}h1{margin:0;font-weight:400;font-size:34px}a{color:#91bef7}</style>
<img src="/assets/orb.png" alt="" width="84" height="84"><h1>That page isn’t here.</h1><a href="/">Go to archeus</a></html>
''', encoding='utf-8')
(SITE / '_headers').write_text('''/*
  X-Content-Type-Options: nosniff
  X-Frame-Options: SAMEORIGIN
  Referrer-Policy: strict-origin-when-cross-origin
/assets/*
  Cache-Control: public, max-age=86400
''')
if domain:
    urls = ''.join(f'<url><loc>https://{domain}/{"" if p.name == "index.html" else p.stem}</loc></url>' for p in pages)
    (SITE / 'sitemap.xml').write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{urls}</urlset>\n')
    (SITE / 'robots.txt').write_text(f'User-agent: *\nAllow: /\nSitemap: https://{domain}/sitemap.xml\n')

# Check every local link and file the pages and styles ask for.
missing = set()
for f in [*SITE.glob('*.html'), *SITE.glob('*.css')]:
    for u in re.findall(r'(?:src|href|poster|data-shot)="([^"]+)"|url\(["\']?([^)"\']+)', f.read_text(encoding='utf-8')):
        u = (u[0] or u[1]).split('?')[0].split('#')[0]
        if not u or re.match(r'[a-z]+:|//', u): continue
        if not (SITE / u.lstrip('/')).exists() and u != '/': missing.add(f'{f.name}: {u}')
files = [f for f in SITE.rglob('*') if f.is_file()]
big = [f for f in files if f.stat().st_size > LIMIT]
mb = lambda fs: f'{sum(f.stat().st_size for f in fs) / 1e6:.0f} MB'
print(f'publish/site   {len(files)} files, {mb(files)}')
if films: print(f'publish/films  {len(list(FILMS.iterdir()))} files, {mb(list(FILMS.iterdir()))}: upload these to https://{films}')
print('\nBefore the site is public:')
todo = [f'MISSING FILE  {m}' for m in sorted(missing)]
if not domain: todo.append('Set "domain" in site-settings.json (link previews and search need it)')
if big: todo.append('Cloudflare will refuse these (over 25 MiB): ' + ', '.join(f.name for f in big) + '. Set "films_domain", or use another host')
todo += [f'Legal pages still say {b}' for b in blanks]
if draft: todo.append('The legal pages still carry the "Draft for review" note: have a lawyer check them, then remove it')
if not re.search(r'(mac|store): "[^"]+"', re.sub(r'//.*', '', (SITE / 'download-links.js').read_text())): todo.append('No download links yet, so every app shows as preview only (dist/client/download-links.js)')
print('\n'.join('  - ' + t for t in todo) or '  nothing left')
sys.exit(1 if missing else 0)
