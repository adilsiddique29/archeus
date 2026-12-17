from pathlib import Path
path = Path('work/welcome.html')
page = path.read_text()
head = page[:page.index('  <header')]
intro = page[page.index('  <div class="intro"'):page.index('  <footer')]
intro = intro.replace('viewBox="0 0 420 200"','viewBox="0 0 420 200" preserveAspectRatio="none"')
intro = intro.replace('          <radialGradient', '''          <linearGradient id="refraction" x1="318" y1="110" x2="300" y2="154" gradientUnits="userSpaceOnUse">
            <stop stop-color="#EFD8AB"/>
            <stop offset=".29" stop-color="#F1DFBD"/>
            <stop offset=".44" stop-color="#BEDBFF"/>
            <stop offset=".73" stop-color="#71B5EE"/>
            <stop offset="1" stop-color="#DEA572"/>
          </linearGradient>
          <radialGradient''')
intro = intro.replace('<g stroke="url(#metal)" stroke-width="8.8"', '<g stroke="url(#metal)">\n        <g id="letters" stroke-width="10"')
intro = intro.replace('        <g class="ink-point">','''        </g>
        <use href="#letters" stroke="url(#refraction)" class="refracted-ink"/>
        <g class="ink-point">''').replace('    <div class="lens-bloom"></div>\n','')
buttons = page[page.index('        <button type="button" data-app="omfs"'):page.index('\n      </div>',page.index('        <button type="button" data-app="omfs"'))]
end = page[page.index('<script>'):]
body = '''  <main class="stage">
    <div class="optic" aria-hidden="true"><div class="orb" id="orb"></div></div>
    <section id="welcome" class="copy" aria-labelledby="welcome-title">
      <h1 id="welcome-title" tabindex="-1" data-rise>Welcome to <span id="app-name">OMFS</span></h1>
      <ul id="features" class="features"></ul>
    </section>
    <section id="overview" class="copy overview" aria-labelledby="overview-title" hidden>
      <img id="overview-icon" alt="" data-rise>
      <h2 id="overview-title" tabindex="-1" data-rise></h2>
      <p id="overview-description" data-rise></p>
    </section>
  </main>

  <footer>
    <div class="switcher">
      <button type="button" id="app-picker" aria-label="Preview app" aria-controls="app-list" aria-expanded="false">
        archeus
        <svg class="glyph" viewBox="0 0 24 24" aria-hidden="true"><path d="m6 14 6-6 6 6"/></svg>
      </button>
      <div class="app-list" id="app-list" role="group" aria-label="Preview app" hidden>
''' + buttons + '''
      </div>
    </div>
    <button type="button" id="motion-control" title="Replay intro" aria-label="Replay intro">
      <svg class="glyph" viewBox="0 0 24 24" aria-hidden="true"><path d="M3 10a9 9 0 1 1 1.6 7m-1.6-7V4m0 6h6"/></svg>
      <span id="motion-label">Replay intro</span>
    </button>
    <div class="actions">
      <button type="button" data-action="continue">Continue</button>
      <button type="button" data-action="back" hidden>Back to welcome</button>
    </div>
  </footer>
</div>
'''
path.write_text(head + intro + body + end)
