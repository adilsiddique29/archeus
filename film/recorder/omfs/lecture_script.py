"""What the lecturer "says" in the film's recording: original sentences, scripted for the fake recorder. Three topics, one per
book slide the student has open, so the app makes three different slides. Nothing repeats: shoot.cjs stops the recording
before the script would loop (SECTION_ENDS is where each topic ends, in lecture seconds)."""
WPS, PAUSE = 2.6, 0.5
sections = [
    [   # beside: The Inferior Alveolar Nerve in Mandibular Surgery
        "Today we follow the inferior alveolar nerve from the ramus to the chin.",
        "It enters the mandibular foramen on the inner surface of the ramus.",
        "Then it runs forward in its canal, below the roots of the molars.",
        "Near the premolars it leaves through the mental foramen as the mental nerve.",
        "So the lower third molar can sit right against the mandibular canal.",
        "Check the panoramic film before you plan that extraction.",
        "And tell the patient about numbness of the lower lip and chin.",
    ],
    [   # beside: Grading a Trigeminal Nerve Injury
        "Now, grading a trigeminal nerve injury.",
        "Seddon has three grades: neurapraxia, axonotmesis and neurotmesis.",
        "Sunderland has five degrees, and the fifth degree is a complete transection.",
        "Both describe how badly the axon is damaged, and how likely it is to recover on its own.",
        "Test light touch, direction and two point discrimination, and write down the date.",
        "Repeat the same neurosensory test at every visit, so you can see the trend.",
        "A regenerating axon advances about 1 to 2 mm per day.",
    ],
    [   # beside: Timing the Repair
        "Last topic, timing the repair: when to watch, when to refer, and when to operate.",
        "If you see the nerve cut during surgery, primary repair right away is best.",
        "If the injury is closed, follow the patient with serial sensory testing.",
        "Most nerve injuries resolve within 3 to 9 months, if they start improving before 3 months.",
        "Still numb at 3 months with no improvement means refer for microsurgery.",
        "Early repair does better than late repair.",
        "Past 12 months, distal degeneration makes repair much less likely to work.",
    ],
]


def script():
    for sentences in sections:
        words = [s.rstrip('.').split() for s in sentences]
        yield {'dur': sum(len(w) / WPS + PAUSE for w in words) + 1.0, 'peak': -16.0, 'err': None, 'kind': 'clean', 'wps': WPS,
               'sentences': [(w, [0.95] * len(w), '.', PAUSE) for w in words]}


SECTION_ENDS = []
for _c in script():
    SECTION_ENDS.append(round((SECTION_ENDS[-1] if SECTION_ENDS else 0) + _c['dur'], 2))

# The slides "written" from this lecture, in the shape the app asks its writing engine for (POST /lecture/slides). Scripted:
# no model runs in the film. Every fact restates the sentences above; the app's own digit check still runs on them.
written = [
    {'title': 'The Inferior Alveolar Nerve, Ramus to Chin', 't0': 0, 't1': SECTION_ENDS[0] - 2, 'facts': [
        'Enters the mandibular foramen on the inner surface of the ramus',
        'Runs forward in its canal, below the roots of the molars',
        'Leaves through the mental foramen near the premolars, as the mental nerve',
        'The trap — a lower third molar can sit right against the canal, so check the panoramic film first',
        'In the OR — warn the patient about numbness of the lower lip and chin']},
    {'title': 'Grading a Trigeminal Nerve Injury', 't0': SECTION_ENDS[0], 't1': SECTION_ENDS[1] - 2, 'facts': [
        'Seddon — neurapraxia, axonotmesis, neurotmesis',
        'Sunderland — five degrees; the fifth is a complete transection',
        'Test light touch, direction and two point discrimination, and date the result',
        'Repeat the same test at every visit to see the trend',
        'Numbers — a regenerating axon advances about 1 to 2 mm per day']},
    {'title': 'Timing the Repair: Watch, Refer, Operate', 't0': SECTION_ENDS[1], 't1': SECTION_ENDS[2], 'facts': [
        'Cut during surgery: primary repair right away',
        'Closed injury: follow with serial sensory testing',
        'Most resolve within 3 to 9 months, if improvement starts before 3 months',
        'Board answer — still numb at 3 months with no improvement: refer for microsurgery',
        'The trap — past 12 months, distal degeneration makes repair much less likely to work']},
]
if __name__ == '__main__':
    print(SECTION_ENDS)
