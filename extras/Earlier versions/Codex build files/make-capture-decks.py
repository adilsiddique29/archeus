from base64 import b64encode
import json
from pathlib import Path

root = Path('work/deck-capture-home').resolve()
support = root / 'Library' / 'Application Support'

def write(app, filename, rows):
    library = support / app / 'deck'
    library.mkdir(parents=True, exist_ok=True)
    (library / filename).write_text(json.dumps(rows, indent=2), encoding='utf-8')

omfs_examples = {
    "anat": ("Anatomy", ["Mandibular landmarks", "Branches of the trigeminal nerve", "The orbit", "Facial spaces", "Muscles of mastication", "The maxilla", "The parotid region", "The infratemporal fossa"]),
    "periop": ("Peri-Operative", ["Before the procedure", "Chart review essentials", "The surgical pause", "Team communication", "Surgical handoff", "Post-operative checklists"]),
    "anes": ("Anesthesia", ["Airway landmarks", "Local anesthesia overview", "Monitoring vocabulary", "Anesthesia care team", "The recovery period", "Sedation vocabulary"]),
    "teeth": ("Teeth & Titanium", ["Tooth morphology", "The periodontium", "Implant components", "Abutments and restorations", "Reading dental radiographs"]),
    "ortho": ("Orthognathic", ["The dental midline", "Cephalometric landmarks", "Facial thirds", "The occlusal plane", "Jaw movement vocabulary"]),
    "trauma": ("Trauma", ["Facial bones", "Mandibular fracture terms", "The zygomatic arch", "Orbital anatomy", "Trauma imaging vocabulary"]),
    "cleft": ("Cleft Lip & Palate", ["Palatal anatomy", "The cleft care team", "The alveolus", "The soft palate"]),
    "tmj": ("TMJ", ["TMJ anatomy", "The articular disc", "Jaw movement", "Muscles of the joint"]),
    "cosmetics": ("Cosmetics", ["The facial subunits", "The eyelid", "The external nose", "Facial symmetry"]),
    "path": ("Pathology", ["Describing a lesion", "Oral tissues", "Pathology vocabulary", "Documentation"]),
    "ablation": ("Ablation", ["Terminology", "The anatomy of a surgical field", "The multidisciplinary team"]),
    "recon": ("Reconstruction", ["Reconstructive vocabulary", "Soft tissue and bone", "Care team collaboration"]),
}
rows = []
for deck, (section, titles) in omfs_examples.items():
    for idx, title in enumerate(titles, 1):
        notes = ["Review the terminology, then sketch how the structures relate.", "Use the unit outline to move between related topics."]
        if title == "Mandibular landmarks":
            notes = [
                "Body: the horizontal portion that carries the lower teeth.",
                "Ramus: the upright portion on each side.",
                "Angle: the junction between the body and the ramus.",
                "Condylar head: the upper part of the mandible that participates in the TMJ.",
                "Review: identify the body, angle, and ramus on a lateral outline.",
            ]
        rows.append({"key": f"sample-omfs-{deck}-{idx}", "title": title, "system": section, "deck": deck, "facts": notes})
write('archeus OMFS','omfs_tutor_full.json',rows)

svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 328">
  <defs>
    <linearGradient id="plate" x2="0" y2="1" gradientUnits="objectBoundingBox"><stop stop-color="#172933"/><stop offset="1" stop-color="#10212F"/></linearGradient>
    <pattern id="small" width="20" height="20" patternUnits="userSpaceOnUse"><path d="M20 0H0V20" fill="none" stroke="#295267" stroke-opacity=".45" stroke-width="1"/></pattern>
    <linearGradient id="trace" x2="1" y2="0" gradientUnits="objectBoundingBox"><stop stop-color="#42B0D6"/><stop offset=".5" stop-color="#BAF2FF"/><stop offset="1" stop-color="#51C2DE"/></linearGradient>
  </defs>
  <rect width="640" height="328" rx="18" fill="url(#plate)"/>
  <rect x="24" y="24" width="592" height="280" rx="9" fill="url(#small)" stroke="#254555"/>
  <path d="M38 203H90 Q101 203 112 189 Q131 161 151 186 Q165 203 185 203H237L255 225L274 93L295 259L313 203H385Q402 203 419 191Q454 154 483 179Q500 203 529 203H603"
        stroke="#4CDAF8" opacity=".3" fill="none" stroke-linecap="round" stroke-linejoin="round" stroke-width="10"/>
  <path d="M38 203H90 Q101 203 112 189 Q131 161 151 186 Q165 203 185 203H237L255 225L274 93L295 259L313 203H385Q402 203 419 191Q454 154 483 179Q500 203 529 203H603"
        stroke="url(#trace)" fill="none" stroke-linecap="round" stroke-linejoin="round" stroke-width="4"/>
  <g fill="#B5D9E9" font-family="sans-serif" font-size="18" text-anchor="middle"><text x="134" y="145">P</text><text x="274" y="65">QRS</text><text x="459" y="145">T</text></g>
</svg>"""
uri = "data:image/svg+xml;base64," + b64encode(svg.encode()).decode()
deck = [
  {"key":"sample-dt-ecg", "title":"The ECG waveform", "system":"Cardiovascular", "facts":[
    "P wave: atrial depolarization.",
    "QRS complex: ventricular depolarization.",
    "T wave: ventricular repolarization.",
    "Review: name the electrical event represented by each wave.",
  ], "images":[{"src":"signal.svg","dataUri":uri,"idx":0,"ord":0,"label":"Illustration of one cardiac cycle","ar":640/328,"nw":640,"rect":{"l":55,"t":24,"w":40,"h":37}}]},
  {"key":"sample-dt-conduction","title":"Cardiac conduction","system":"Cardiovascular","facts":[
    "The sinoatrial node initiates the electrical impulse.",
    "The atrioventricular node briefly delays the impulse.",
    "The bundle of His and Purkinje fibers distribute the impulse to the ventricles.",
    "Review: trace the path from the SA node through the ventricles.",
  ]},
]
for idx, title in enumerate(["Cardiac cycle","Blood pressure","Vascular resistance","Cardiac output","Capillary exchange","Venous return","Heart sounds","Circulatory pathways"], 3):
    deck.append({"key":f"sample-dt-cardio-{idx}","title":title,"system":"Cardiovascular","facts":["Summarize the concept in your own words.", "Build a diagram from memory, then check the labels."]})
for code, titles in {"biostat":["Sensitivity and specificity", "Study design", "Interpreting a confidence interval"], "anat":["The brachial plexus", "The kidney", "Cranial nerve overview"], "ethics":["Shared decision-making", "Respect for autonomy", "Privacy and consent"], "genetics":["Inheritance patterns", "Reading a pedigree", "Penetrance and expressivity"], "weekbefore":["Mixed review", "Study planning", "Recall prompts"]}.items():
    for idx, title in enumerate(titles, 1):
        deck.append({"key":f"sample-dt-{code}-{idx}","title":title,"system":"Review","deck":code,"facts":["Compare the main ideas and write one question to review."]})
write('archeus Deck Tutor','deck_tutor_full.json',deck)
