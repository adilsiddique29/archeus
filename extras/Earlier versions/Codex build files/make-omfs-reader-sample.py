from base64 import b64encode
import json
from pathlib import Path

base = Path('work/deck-capture-home/Library/Application Support/archeus OMFS/deck/omfs_tutor_full.json')
sample = json.loads(base.read_text(encoding='utf-8'))
jaw = """<svg xmlns="http://www.w3.org/2000/svg" width="660" height="394" viewBox="0 0 660 394">
  <defs>
    <linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#182C37"/><stop offset="1" stop-color="#14222D"/></linearGradient>
    <linearGradient id="bone" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#D4E9EF"/><stop offset=".48" stop-color="#8BB6CA"/><stop offset="1" stop-color="#457286"/></linearGradient>
    <linearGradient id="ridge" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#CCEDF4"/><stop offset="1" stop-color="#749BAD"/></linearGradient>
    <pattern id="grid" width="22" height="22" patternUnits="userSpaceOnUse"><path d="M22 0H0V22" stroke="#456675" stroke-opacity=".23" stroke-width=".8" fill="none"/></pattern>
  </defs>
  <rect width="660" height="394" rx="20" fill="url(#plate)"/>
  <rect x="23" y="22" width="614" height="350" rx="12" fill="url(#grid)" stroke="#456675" stroke-opacity=".45"/>
  <path d="M103 254 C111 232 133 220 169 219 C217 217 247 217 285 207
    C327 196 342 172 355 141 C362 124 361 111 371 101 C379 94 390 98 391 110
    C392 124 388 142 398 154 C404 162 418 159 427 151 C444 135 437 116 441 107
    C438 99 423 89 425 75 C427 58 451 54 467 59 C488 66 498 79 492 93
    C487 105 477 114 473 127 C463 157 470 185 474 211 C482 249 477 284 459 302
    C441 321 414 326 382 329 C333 333 280 332 222 330 C177 329 139 322 118 301
    C103 286 97 272 103 254Z" fill="#45BBE1" fill-opacity=".15" stroke="#40C5EA" stroke-width="12" stroke-opacity=".12"/>
  <path d="M103 254 C111 232 133 220 169 219 C217 217 247 217 285 207
    C327 196 342 172 355 141 C362 124 361 111 371 101 C379 94 390 98 391 110
    C392 124 388 142 398 154 C404 162 418 159 427 151 C444 135 437 116 441 107
    C438 99 423 89 425 75 C427 58 451 54 467 59 C488 66 498 79 492 93
    C487 105 477 114 473 127 C463 157 470 185 474 211 C482 249 477 284 459 302
    C441 321 414 326 382 329 C333 333 280 332 222 330 C177 329 139 322 118 301
    C103 286 97 272 103 254Z" fill="url(#bone)" fill-opacity=".85" stroke="#B5DBE8" stroke-width="2.6"/>
  <g fill="url(#ridge)" stroke="#D5EDF0" stroke-width="1.8" stroke-linejoin="round">
    <path d="M123 233 L119 215 Q111 198 118 188 Q126 178 137 185 L143 205 L146 224Z"/>
    <path d="M145 224 L142 205 Q134 188 144 178 Q155 170 164 183 L172 218Z"/>
    <path d="M170 220 L165 193 Q160 176 174 173 Q188 170 194 188 L200 218Z"/>
    <path d="M199 219 L195 192 Q192 173 205 171 Q221 172 225 190 L231 217Z"/>
    <path d="M230 217 L224 191 Q220 174 233 169 Q247 166 255 181 L259 213Z"/>
    <path d="M258 213 L253 183 Q251 166 265 161 Q283 157 292 174 L295 205Z"/>
    <path d="M294 204 L290 175 Q289 160 303 155 Q321 153 328 166 L327 188Z"/>
  </g>
  <g fill="none" stroke="#335F74" stroke-width="2" stroke-linecap="round" opacity=".78">
    <path d="M124 250 Q155 232 210 233 C265 233 315 217 344 195 C365 178 375 154 376 128"/>
    <path d="M128 287 C165 314 251 318 312 316 C366 315 422 315 444 285 C460 261 455 226 450 198"/>
    <path d="M445 107 Q451 119 462 113"/>
    <path d="M431 82 Q452 102 481 91"/>
  </g>
  <circle cx="217" cy="267" r="5" fill="#31576D" stroke="#D4EBF3" stroke-width="1.5"/>
  <g fill="none" stroke="#8CD8ED" stroke-width="1.5" opacity=".9" stroke-linecap="round" stroke-linejoin="round">
    <path d="M459 66 L487 42 H578"/>
    <path d="M426 207 L501 183 H588"/>
    <path d="M232 307 L213 346 H130"/>
    <path d="M437 306 L474 346 H571"/>
  </g>
  <g fill="#F1B886" stroke="#19323C" stroke-width="1.7">
    <circle cx="459" cy="66" r="5"/>
    <circle cx="426" cy="207" r="5"/>
    <circle cx="232" cy="307" r="5"/>
    <circle cx="437" cy="306" r="5"/>
  </g>
  <g fill="#C9E7EF" font-family="sans-serif" font-weight="600" font-size="16">
    <text x="498" y="33">Condylar head</text>
    <text x="511" y="173">Ramus</text>
    <text x="130" y="365">Body</text>
    <text x="520" y="365">Angle</text>
  </g>
</svg>"""
figure = "data:image/svg+xml;base64," + b64encode(jaw.encode('utf-8')).decode('ascii')
slide = sample[0]
assert slide['key'] == 'sample-omfs-anat-1'
slide['facts'] = [
    "Body: the horizontal portion that supports the lower teeth.",
    "Ramus: the upright portion on each side.",
    "Angle: the junction between the body and ramus.",
    "Condylar head: the rounded part that forms the joint with the temporal bone.",
]
slide['images'] = [{
    "src": "mandible-study-illustration.svg",
    "dataUri": figure,
    "idx": 0,
    "ord": 0,
    "label": "Simplified lateral view of the mandible",
    "ar": 660 / 394,
    "nw": 660,
    "rect": {"l": 54, "t": 23, "w": 42, "h": 44},
}]
Path('work/omfs-reader-synthetic.json').write_text(json.dumps(sample, indent=2), encoding='utf-8')
