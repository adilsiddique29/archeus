from base64 import b64encode
from pathlib import Path
import subprocess

work = Path(__file__).resolve().parent
bundle = Path('/Applications')
clinical = bundle / 'archeus Clinical.app/Contents/Resources'
repos = Path('/Users/adilsiddique/Downloads/archeus_dev_repos')
output = work.parent / 'outputs' / 'Archeus Welcome.html'

icons = {
    'OMFS': bundle / 'archeus OMFS.app/Contents/Resources/AppIcon.icns',
    'DENT': bundle / 'archeus Deck Tutor.app/Contents/Resources/AppIcon.icns',
    'CLASSROOM': bundle / 'archeus Classroom.app/Contents/Resources/AppIcon.icns',
    'CLINICAL': clinical / 'AppIcon.icns',
    'RESIDENCY': bundle / 'archeus residency.app/Contents/Resources/AppIcon.icns',
}

def inline_file(path, media_type):
    return f'data:{media_type};base64,{b64encode(path.read_bytes()).decode("ascii")}'

parts = {
    'DISPLAY': inline_file(clinical / 'FKDisplay-Regular.otf', 'font/otf'),
    'GROTESK': inline_file(clinical / 'FKGroteskNeue-Regular.otf', 'font/otf'),
    'BOLD': inline_file(clinical / 'FKGroteskNeue-Bold.otf', 'font/otf'),
    'MEDIUM': inline_file(clinical / 'FKGroteskNeue-Medium.otf', 'font/otf'),
    'ORB_CSS': (work / 'orb-renderer.css').read_text(),
    'ORB_JS': (work / 'orb-renderer.js').read_text(),
    'WELCOME_CSS': (work / 'welcome.css').read_text(),
    'SIRI': inline_file(work / 'siri-source.png', 'image/png'),
    'WELCOME_JS': (work / 'welcome.js').read_text(),
    'ORB_FALLBACK': inline_file(repos / 'ios/App/Assets.xcassets/Orb.imageset/orb@3x.png', 'image/png'),
}
for name, source in icons.items():
    path = work / f'{name.lower()}-icon.png'
    if not path.exists():
        subprocess.run(['sips', '-Z', '128', '-s', 'format', 'png', str(source), '--out', str(path)],
                       check=True, stdout=subprocess.DEVNULL)
    parts[f'ICON_{name}'] = inline_file(path, 'image/png')

html = (work / 'welcome.html').read_text()
for key, value in parts.items():
    html = html.replace(f'@@{key}@@', value)
if '@@' in html:
    raise ValueError('The prototype contains an unresolved build placeholder')
output.write_text(html)
print(f'{output.name} · {output.stat().st_size:,} bytes')
