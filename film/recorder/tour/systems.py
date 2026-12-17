# The Deck Tutor film's opening deck: the app's own 18 systems, three short original slides in each, written for the film.
# Usage: python3 systems.py <app dir> <path to the app's system_desc.json>
# The app dir also needs what deck.py's does (links to the installed template, selection bar and assets). Proof: ../proof/.
import base64, json, sys, random, math
out, desc = sys.argv[1], json.load(open(sys.argv[2]))
F = "font-family='-apple-system,Helvetica Neue,Helvetica,Arial,sans-serif'"
def murmur():
    """Aortic stenosis as a phonocardiogram: S1, an ejection click, a crescendo-decrescendo murmur ending before a soft S2."""
    rnd, mid = random.Random(4), 262
    X = lambda t: 60 + t * 720                       # one beat: S1 at .08, S2 at .52, the next S1 at .96
    def burst(t, w, amp, n=9):
        return "".join(f"<path d='M{X(t)+(i-n//2)*w:.1f} {mid-a:.1f}V{mid+a:.1f}'/>" for i in range(n) for a in [amp * math.exp(-((i - n // 2) / (n / 4)) ** 2)])
    m = []
    for i in range(92):
        u = i / 91; t = .155 + u * .325; a = (12 + 104 * math.sin(math.pi * u) ** 1.15) * (.72 + .28 * rnd.random())
        m.append(f"<path d='M{X(t):.1f} {mid-a:.1f}V{mid+a:.1f}'/>")
    lab = lambda t, s, c, y=452, z=19: f"<text x='{X(t):.1f}' y='{y}' {F} font-size='{z}' font-weight='600' fill='{c}' text-anchor='middle'>{s}</text>"
    return ("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 840 500'><defs><linearGradient id='bg' x2='0' y2='1'><stop stop-color='#16212f'/><stop offset='1' stop-color='#0f1722'/></linearGradient>"
      "<linearGradient id='hi' x1='0' x2='1' y2='0'><stop stop-color='#7fd6ff'/><stop offset='1' stop-color='#2aa6f2'/></linearGradient></defs>"
      "<rect width='840' height='500' fill='url(#bg)'/>"
      f"<path d='M40 {mid}H800' stroke='#33475c' stroke-width='1.6'/>"
      f"<rect x='{X(.10):.0f}' y='82' width='{X(.50)-X(.10):.0f}' height='336' rx='14' fill='#1fbcf5' opacity='.05'/>"
      f"<g stroke='#dbe7f2' stroke-width='3.2' stroke-linecap='round'>{burst(.08, 4.4, 92)}{burst(.52, 4.4, 36)}{burst(.96, 4.4, 92)}</g>"
      f"<g stroke='#d9c79a' stroke-width='3' stroke-linecap='round'>{burst(.135, 3.6, 44, 5)}</g>"
      f"<g stroke='#35b4f5' stroke-width='2.6' stroke-linecap='round'>{''.join(m)}</g>"
      + lab(.08, "S1", "#dbe7f2") + lab(.52, "S2", "#dbe7f2") + lab(.96, "S1", "#dbe7f2") + lab(.31, "Systole", "#8fdcff", 62, 20) + lab(.74, "Diastole", "#8ea1b4", 62, 20)
      + lab(.31, "Murmur", "#8fdcff", 452, 19) + "</svg>")
fig = murmur(); open(out + "/../proof/aortic-stenosis.svg", "w").write(fig)
FIG = {"src": "aortic-stenosis.svg", "dataUri": "data:image/svg+xml;base64," + base64.b64encode(fig.encode()).decode(), "idx": 0, "ord": 0,
       "label": "Heart sounds in aortic stenosis", "ar": 840 / 500, "nw": 840, "rect": {"l": 54, "t": 22, "w": 40, "h": 56}}
DECK = {
"Cardiovascular": [
 ("Aortic stenosis", ["Crescendo–decrescendo systolic murmur at the right upper sternal border.", "It radiates to the carotids.", "Pulses are weak and delayed: pulsus parvus et tardus.",
   "A later peak and a softer S2 mean more severe stenosis.", "Triad: syncope, angina and dyspnea on exertion."]),
 ("Inferior wall infarction", ["ST elevation in II, III and aVF.", "Usually the right coronary artery.", "Check for right ventricular infarction before giving nitrates."]),
 ("Tetralogy of Fallot", ["VSD, overriding aorta, RVOT obstruction and RV hypertrophy.", "Squatting raises SVR and lessens the right-to-left shunt.", "Boot-shaped heart on X-ray."])],
"Pulmonary & Respiratory": [
 ("Obstructive or restrictive", ["Obstructive: FEV₁/FVC falls.", "Restrictive: the ratio is normal or high and TLC is low.", "DLCO is low in emphysema and normal in chronic bronchitis."]),
 ("Pulmonary embolism", ["Sudden dyspnea, pleuritic pain and tachycardia.", "Respiratory alkalosis with a widened A–a gradient.", "CT pulmonary angiography is the usual test."]),
 ("Control of breathing", ["Central chemoreceptors follow CSF pH, set by PaCO₂.", "Peripheral bodies respond when PaO₂ falls below about 60 mmHg."])],
"Renal & Acid–Base": [
 ("High anion gap acidosis", ["Anion gap = Na⁺ − (Cl⁻ + HCO₃⁻).", "Think lactate, ketones, uremia, salicylates and toxic alcohols.", "Winter’s formula gives the expected PaCO₂."]),
 ("Nephritic or nephrotic", ["Nephritic: hematuria, RBC casts, hypertension.", "Nephrotic: more than 3.5 g of protein a day, edema, low albumin."]),
 ("Where diuretics work", ["Loop: thick ascending limb.", "Thiazide: distal convoluted tubule.", "Spironolactone: collecting duct."])],
"Gastrointestinal & Nutrition": [
 ("Crohn disease or ulcerative colitis", ["Crohn: transmural, skip lesions, any part of the gut.", "Ulcerative colitis: mucosal, continuous, starts at the rectum."]),
 ("Cholestatic or hepatocellular", ["Cholestatic: ALP and GGT lead.", "Hepatocellular: AST and ALT lead.", "AST more than twice ALT suggests alcohol."]),
 ("Vitamin B₁₂ deficiency", ["Macrocytic anemia with hypersegmented neutrophils.", "Raised homocysteine and methylmalonic acid.", "Can damage the dorsal columns."])],
"Hematology & Oncology": [
 ("Microcytic anemia", ["Iron deficiency: low ferritin, high TIBC.", "Thalassemia: normal iron studies.", "Chronic disease: high ferritin, low TIBC."]),
 ("Platelets or clotting factors", ["Platelet problem: petechiae and mucosal bleeding.", "Factor problem: hemarthroses and deep bleeding."]),
 ("Chronic myeloid leukemia", ["t(9;22) makes BCR::ABL1.", "Treated with tyrosine kinase inhibitors such as imatinib."])],
"Endocrine": [
 ("Graves disease", ["Antibodies stimulate the TSH receptor.", "Low TSH, high free T₄.", "Orbitopathy and pretibial myxedema are specific."]),
 ("Primary hyperparathyroidism", ["High calcium, low phosphate, high or inappropriately normal PTH.", "Usually a single adenoma."]),
 ("Cushing syndrome", ["High ACTH: pituitary or ectopic.", "Low ACTH: adrenal or exogenous steroids."])],
"Reproductive & ObGyn": [
 ("Polycystic ovary syndrome", ["Irregular cycles, androgen excess and polycystic ovaries.", "Insulin resistance is common.", "Unopposed estrogen raises endometrial cancer risk."]),
 ("Preeclampsia", ["New hypertension after 20 weeks with proteinuria or organ dysfunction.", "Magnesium sulfate prevents seizures."]),
 ("The menstrual cycle", ["The LH surge triggers ovulation.", "Progesterone from the corpus luteum supports the luteal phase."])],
"Neurology & Neuroanatomy": [
 ("Upper or lower motor neuron", ["Upper: spasticity, brisk reflexes, Babinski sign.", "Lower: atrophy, fasciculations, weak reflexes."]),
 ("Brown-Séquard syndrome", ["Same side: weakness, lost vibration and position sense.", "Opposite side: lost pain and temperature sense."]),
 ("Middle cerebral artery stroke", ["Face and arm are weaker than the leg.", "Aphasia if dominant, neglect if not."])],
"Psychiatry & Behavioral": [
 ("The schizophrenia timeline", ["Under 1 month: brief psychotic disorder.", "1 to 6 months: schizophreniform disorder.", "6 months or more: schizophrenia."]),
 ("Serotonin or malignant syndrome", ["Serotonin syndrome: clonus and brisk reflexes.", "Neuroleptic malignant syndrome: lead-pipe rigidity and high CK."]),
 ("Lithium", ["Narrow therapeutic index.", "Tremor, nephrogenic diabetes insipidus and hypothyroidism."])],
"Musculoskeletal, Skin & Connective Tissue": [
 ("Osteoarthritis or rheumatoid", ["Osteoarthritis: worse with use, affects DIP joints.", "Rheumatoid: morning stiffness, MCP and PIP joints, spares DIP."]),
 ("Gout or pseudogout", ["Gout: needle-shaped, negatively birefringent crystals.", "Pseudogout: rhomboid, weakly positive crystals."]),
 ("Lupus antibodies", ["ANA is sensitive.", "Anti-dsDNA and anti-Smith are specific."])],
"Biochemistry & Metabolism": [
 ("Rate-limiting enzymes", ["Glycolysis: PFK-1.", "Cholesterol synthesis: HMG-CoA reductase.", "Urea cycle: carbamoyl phosphate synthetase I."]),
 ("Phenylketonuria", ["Phenylalanine hydroxylase or BH₄ is deficient.", "Tyrosine becomes essential."]),
 ("G6PD deficiency", ["X-linked recessive.", "Oxidant stress causes hemolysis with Heinz bodies and bite cells."])],
"Genetics": [
 ("Hardy–Weinberg", ["p + q = 1.", "p² + 2pq + q² = 1.", "For a rare recessive disease, carriers are about 2q."]),
 ("Trinucleotide repeats", ["Huntington: CAG.", "Fragile X: CGG.", "Friedreich ataxia: GAA."]),
 ("Mitochondrial inheritance", ["Passed only by mothers, to all children.", "Severity varies because of heteroplasmy."])],
"Microbiology": [
 ("Toxins that raise cAMP", ["Cholera toxin keeps Gs active.", "Pertussis toxin disables Gi.", "Anthrax edema factor is itself an adenylate cyclase."]),
 ("Encapsulated bacteria", ["S. pneumoniae, H. influenzae type b and N. meningitidis.", "Asplenia raises the risk."]),
 ("Staphylococci", ["S. aureus is coagulase positive.", "S. epidermidis is novobiocin sensitive; S. saprophyticus is resistant."])],
"Immunology": [
 ("Hypersensitivity types", ["I: IgE and mast cells.", "II: antibody to cells.", "III: immune complexes.", "IV: T cells."]),
 ("Immunodeficiency patterns", ["X-linked agammaglobulinemia: no B cells, infections after 6 months.", "Chronic granulomatous disease: catalase-positive organisms."]),
 ("Transplant rejection", ["Hyperacute: minutes, preformed antibody.", "Acute: weeks to months.", "Chronic: months to years."])],
"Pharmacology (principles, autonomics, toxicology)": [
 ("Dosing math", ["Loading dose = Vd × target level ÷ bioavailability.", "Maintenance dose depends on clearance.", "Steady state takes about 4 to 5 half-lives."]),
 ("Cholinergic or anticholinergic", ["Cholinergic: wet, small pupils, slow pulse.", "Anticholinergic: dry, large pupils, fast pulse."]),
 ("Antidotes", ["Acetaminophen: N-acetylcysteine.", "Opioids: naloxone.", "Organophosphates: atropine, then pralidoxime."])],
"General Pathology": [
 ("Types of necrosis", ["Coagulative: ischemia in most organs.", "Liquefactive: brain infarcts and abscesses.", "Caseous: tuberculosis."]),
 ("Virchow’s triad", ["Endothelial injury, abnormal flow and hypercoagulability."]),
 ("Apoptosis", ["Programmed, needs ATP, no inflammation.", "Intrinsic path: cytochrome c. Both end in caspases."])],
"Biostatistics, Epidemiology & Ethics": [
 ("Sensitivity and specificity", ["Sensitivity = TP ÷ (TP + FN).", "Specificity = TN ÷ (TN + FP).", "Predictive values change with prevalence; these do not."]),
 ("Odds ratio or relative risk", ["Case–control studies give an odds ratio.", "Cohort studies give a relative risk."]),
 ("Type I and type II error", ["Type I (α): finds an effect that isn’t there.", "Type II (β): misses one that is.", "Power = 1 − β."])],
"Embryology & Anatomy": [
 ("Pharyngeal arch nerves", ["1st: V₂ and V₃.", "2nd: VII.", "3rd: IX.", "4th and 6th: X."]),
 ("Neural crest", ["Melanocytes, Schwann cells, dorsal root ganglia and adrenal medulla.", "Failed migration to the colon causes Hirschsprung disease."]),
 ("Nerve injuries of the arm", ["Radial: wrist drop.", "Ulnar: claw hand.", "Axillary: deltoid weakness."])],
}
assert list(DECK) == list(desc), set(DECK) ^ set(desc)
rows = [{"key": f"sys-{i:02d}-{j}", "title": t, "system": s, "facts": f, "images": [FIG] if (i, j) == (0, 0) else []}
        for i, (s, xs) in enumerate(DECK.items()) for j, (t, f) in enumerate(xs)]
json.dump(rows, open(out + "/deck_tutor_full.json", "w"), ensure_ascii=False)
json.dump(desc, open(out + "/system_desc.json", "w"), ensure_ascii=False)
print(len(rows), "slides,", len(DECK), "systems")
