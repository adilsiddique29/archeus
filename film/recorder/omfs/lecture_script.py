"""What the lecturer "says" in the film's recording: original sentences, scripted for the fake recorder (one section per
slide the film shows while recording)."""
sections = [
    [
        "Today we follow the inferior alveolar nerve from the ramus to the chin.",
        "It enters the mandibular foramen on the inner surface of the ramus.",
        "Then it runs forward in its canal, below the roots of the molars.",
        "Near the premolars it leaves through the mental foramen as the mental nerve.",
    ],
    [
        "So the lower third molar can sit right against the canal.",
        "Check the panoramic film before you plan that extraction.",
        "And tell the patient about numbness of the lip and chin.",
    ],
]


def script():
    wps, pause = 2.6, 0.5
    for sentences in sections:
        words = [s.rstrip('.').split() for s in sentences]
        yield {'dur': sum(len(w) / wps + pause for w in words) + 1.0, 'peak': -16.0, 'err': None, 'kind': 'clean', 'wps': wps,
               'sentences': [(w, [0.95] * len(w), '.', pause) for w in words]}
