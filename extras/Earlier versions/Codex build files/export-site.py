from base64 import b64encode
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import re

source = Path("work/archeus/dist/client")
output = Path("outputs")
with ZipFile(output / 'Archeus Website.zip', 'w', ZIP_DEFLATED) as archive:
    for file in sorted(source.rglob('*')):
        if file.is_file() and not file.name.startswith('.'):
            if file.name=='index.html':
                archive.writestr('index.html',file.read_text().replace(' data-hosted',''))
            else:
                archive.write(file, file.relative_to(source))
with ZipFile(output / 'Archeus Website.zip') as archive:
    assert archive.testzip() is None
    assert all(archive.read(name) == (source / name).read_bytes() for name in archive.namelist() if name!='index.html')

def uri(file, mime):
    return 'data:' + mime + ';base64,' + b64encode(file.read_bytes()).decode()

page = (source/'index.html').read_text().replace(' data-hosted','')
page = re.sub(r'<link rel="preload"[^>]*>', '', page)
styles = ''.join((source/file).read_text() for file in ('motion.css','site.css','account.css'))
page = re.sub(r'<link rel="stylesheet"[^>]*>', '', page)
page = page.replace('</head>', '<style>'+styles+'</style>\n</head>')
for script in ('orb.js','download-links.js','site.js','account.js'):
    page = page.replace(f'<script defer src="{script}"></script>', '')
    page = page.replace('</body>', '<script>\n'+(source/script).read_text()+'\n</script>\n</body>')
for file in (source/'assets').iterdir():
    if file.suffix in ('.png','.webp','.mp4','.otf'):
        mime = 'font/otf' if file.suffix=='.otf' else 'video/mp4' if file.suffix=='.mp4' else 'image/'+file.suffix[1:]
        page = page.replace('assets/'+file.name, uri(file, mime))
assert 'assets/' not in page
(output/'Archeus Website.html').write_text(page)
