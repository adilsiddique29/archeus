# Every feature of each app, as its own code has it, for the "Everything in <app>" section of the app pages.
# Each app: stars (the standouts, shown as cards) and groups of features. A feature is (name, what it does, where),
# where is '' for everywhere the app runs, or a short platform tag. Only what the code ships: nothing behind a flag,
# nothing planned. Sources were read from each app's code (see tools/app-pages.py for how the section is drawn).

ALL = {}

ALL['clinical'] = dict(
    sub='From the procedure card to the patient in the chair. Every feature here is in the app today.',
    stars=[
        ('Ask the attending', 'A tutor that answers only from your procedure cards. It runs on the device with Apple Intelligence, or on Groq with your own key, and removes patient names before anything leaves the phone.', ''),
        ('Tell it what’s going on', 'Type one sentence. The procedures go on your schedule, the patient onto the appointment, allergies and meds onto the profile, and “remind me…” becomes a reminder. It works offline.', ''),
        ('Before you seat them', 'Each patient opens on allergies, premedication and what to watch for, such as blood thinners or bisphosphonates.', ''),
        ('Checklist mode', 'Tap each step off as you go, with a progress ring. Home picks up the checklist you left.', ''),
        ('Siri at the chair', '“What’s my next step?”, “Check off the step”, or look up a form code. Siri answers on the spot, gloves on.', 'Siri'),
        ('Attending walkthrough', 'A spoken briefing on the procedure, line by line, with speed and voice controls and playback from the Lock Screen.', ''),
    ],
    groups=[
        ('Procedure library', [
            ('169 procedure cards', 'Across 14 clinical areas, from periodontics and endodontics to implants, pediatrics and TMD.', ''),
            ('Twelve sections a card', 'At a glance, before you start, forms and codes, armamentarium, steps, slides, talking to your patient, materials, competency, pitfalls, when to refer and follow-up.', ''),
            ('Reference slides', 'Close to a thousand slides in a full-screen, zoomable viewer that shows where each came from.', ''),
            ('Forms and codes', 'The forms, codes and click path for each procedure in the clinic’s records system, with referral routing and wellness-report scoring.', ''),
            ('Search, pins and recents', 'Search by name or nickname, pin the cards you use and share a card as a link.', ''),
        ]),
        ('The attending', [
            ('Speak your question', 'Dictate on the device, then hear the answer read aloud or copy it.', ''),
            ('Brief me', 'A short brief of a card or your clinic day. Any number or code that isn’t in the card is rejected.', ''),
            ('Your engine, your voice', 'Choose who answers, the voice it speaks in and how fast the walkthrough reads.', ''),
        ]),
        ('Your clinic day', [
            ('Clinic week', 'Morning and afternoon sessions, each split for two patients, with a mini-brief of forms, codes and first steps for every procedure.', ''),
            ('Forms to fill today', 'Every form the day’s procedures need, gathered in one place.', ''),
            ('Paste a plan', 'Paste a plan from Claude Duet, or open its plan link, and the procedures land on your schedule.', ''),
        ]),
        ('Patients and reminders', [
            ('Patient profiles', 'Allergies, medications, conditions, chief complaint, treatment plan linked to its cards, past visits and dated notes.', ''),
            ('Notes that file themselves', 'Write a note and its allergies, meds and conditions go into the right fields.', ''),
            ('Reminders', 'For a day, a session or anytime. Notifications come at 7:30 AM or 30 minutes before the session and never show a name.', ''),
            ('Kept private', 'Patient data is encrypted on the device and never put in widgets or Spotlight. Siri asks for Face ID before it opens a patient.', ''),
        ]),
        ('Siri, Shortcuts and Spotlight', [
            ('17 Siri actions', 'Ask the attending, open a procedure or clinical area, start a walkthrough, add a procedure to your day or get your schedule.', 'Siri'),
            ('Spotlight', 'All 169 cards, and your next two weeks of sessions, so Siri can answer “what do I have tomorrow?”', ''),
            ('Quick actions', 'Press the app icon for Today’s clinic, Ask the attending, Search or Resume checklist.', 'iPhone'),
        ]),
        ('Widgets and controls', [
            ('Checklist widget', 'Your procedure checklist on the Home Screen or Lock Screen, with Ask and Walkthrough buttons.', 'iPhone'),
            ('Controls', 'Ask the attending or resume a checklist from Control Center, the Lock Screen or the Action button.', 'iPhone'),
        ]),
        ('On every device', [
            ('Made for iPhone Duo', 'Open, the library sits beside the open card with the attending docked next to it. Folded, a rail you can reorder sits by the camera.', 'Duo'),
            ('Mac app', 'A sidebar for Home, Week, Patients, Forms, Ask and Search, syncing in the background.', 'Mac'),
            ('Pairing with no server', 'Pair your iPhone and Mac with an 8-character code over Wi-Fi. Patients, reminders, the week and checklists sync, encrypted.', ''),
        ]),
    ],
    note='A study aid: confirm with your clinic’s records system and your attending. The cloud attending needs your own Groq key; the on-device one needs Apple Intelligence.',
)

ALL['classroom'] = dict(
    sub='From the lecture you just heard to the exam you’re heading for. Every feature here is in the app today.',
    stars=[
        ('Quizzes from your slides and transcripts', 'Drop in PDF or PowerPoint lectures and, if you have them, the transcripts. Every slide is read and gets at least one question, with the slide beside its answer.', 'Mac'),
        ('Emphasized by Professor', 'What the lecturer stressed in the transcript is tagged, and anything stressed but not yet asked gets its own question.', 'Mac'),
        ('Due today', 'A question you miss comes back after 1, 3, 7, 16, 35 and 60 days. Two days before the exam, everything comes back once.', ''),
        ('Practice exam', '10, 25, 50 or every question, on a timer, with the slides hidden. Hand in for a score by quiz and by topic.', ''),
        ('Speed review', 'One question to a screen: the slide, the answer, a short why. Filter to bookmarked, wrong or due, and hide the answer to test yourself.', ''),
        ('Ask archeus', 'Ask about a class and get answers from your own questions, with citations that open the exact question. Beyond widens the search to PubMed and the web.', ''),
    ],
    groups=[
        ('Making a quiz', [
            ('Questions that think', 'Multiple choice, mixed from recall to patient cases, in the style of the subject: pathology, pharmacology, anatomy and more.', 'Mac'),
            ('A why for every option', 'Each question explains the right answer and every wrong one, with its topic, difficulty and the slide it came from.', 'Mac'),
            ('What the slide stresses', 'Bold, coloured or larger words on a slide become fill-in-the-blank questions.', 'Mac'),
            ('Your engine', 'Claude, Groq or a model running on your Mac with Ollama. Keys stay in the Keychain.', 'Mac'),
            ('Quiz, Word or PDF', 'Study it in the app, or export it as a Word document or PDF.', 'Mac'),
        ]),
        ('Studying', [
            ('Library by class and exam', 'Classes, then exams with their dates, then quizzes, with an exam countdown and Resume.', ''),
            ('A plan to the exam', 'How many questions a day gets everything done twice before the exam.', ''),
            ('Weak spots', 'Your misses grouped by topic or slide, worst first.', ''),
            ('Find anything', 'Search by words, or describe what you want and on-device AI suggests the terms.', ''),
            ('Outline, bookmarks and notes', 'Jump to any question or the next unanswered one, bookmark, add a note and zoom the slide.', ''),
            ('Share bookmarks', 'Send a friend your bookmarked questions. The file carries no answers and no names.', ''),
        ]),
        ('Listen and summarize', [
            ('Summarize with Siri', 'Apple Intelligence on the device writes a short summary of the question with its key terms highlighted.', ''),
            ('Read aloud', 'Hear the question and its explanation in a Siri or premium voice.', ''),
            ('Read hands-free', 'The question, a pause, the answer and why, then the next one, even from the Lock Screen.', 'iPhone'),
        ]),
        ('Siri and widgets', [
            ('Siri', '“Start my due review”, “What’s due today?”, “What did I get wrong in anatomy?”, “Summarize this question.” Siri won’t answer a question that’s in a practice exam.', 'iPhone'),
            ('Due today widget', 'What’s due and your next exam, on the Home Screen or Lock Screen. Tap to start the review.', 'iPhone'),
        ]),
        ('Mac, iPhone and iPad', [
            ('Wi-Fi sync', 'Pair with a 6-digit code. Answers, bookmarks, the review schedule and notes stay in step; iPhone and iPad see each other’s progress through the Mac.', ''),
            ('Choose what to keep', 'Pick which classes download to your iPhone.', 'iPhone'),
            ('iPad', 'Larger layouts, a sidebar, keyboard shortcuts and files dragged in from other apps.', 'iPad'),
        ]),
    ],
    note='Siri summaries and on-device search need a device with Apple Intelligence. Making quizzes needs a Claude or Groq key, or Ollama on your Mac.',
)

ALL['omfs'] = dict(
    sub='Surgical anatomy, approaches and the lectures behind them. Every feature here is in the app today.',
    stars=[
        ('Record a lecture', 'Record and transcribe on your Mac, on the device. Each slide change is marked, so you can go back to the moment a slide was taught.', 'Mac'),
        ('Slides from a lecture', 'Turn a recorded lecture into slides that quote what was actually said, with related book slides for each passage.', 'Mac'),
        ('Hears the words of surgery', 'Recognition is tuned to your deck’s vocabulary and fixes terms such as “parotidectomy”, and flags passages that didn’t record clearly.', 'Mac'),
        ('Source books', 'Open the textbook page a slide came from, right beside it.', ''),
        ('Say “archeus”', 'Say the wake word, then your question. The orb shows your words as you speak, and it all stays on your Mac.', 'Mac'),
        ('Notes that link to slides', 'Pages with headings, to-dos, toggles, tables, images and callouts for pearls and pitfalls, plus chips that open a slide.', ''),
    ],
    groups=[
        ('Reader', [
            ('Teach mode', 'Hear a slide taught in a Siri or premium voice, at your speed.', ''),
            ('Mark it up', 'Annotate, point, highlight, add sticky notes and bookmarks.', ''),
            ('Find anything', 'Find in the deck, or search everything from Home.', ''),
            ('Clinical tools', 'Reference tools for clinic, built into the app.', 'Mac'),
        ]),
        ('Study', [
            ('Quiz and recall', 'Quiz yourself, mark your confidence and let spaced review bring material back when it’s due.', ''),
            ('Today’s focus', 'A day plan with study blocks, built around your exam date and goal.', ''),
            ('Cover mode', 'Hide the answer and give yourself time to think first.', ''),
        ]),
        ('Lectures', [
            ('Built for a long day', 'Up to four hours a recording. It keeps the Mac awake, works with Bluetooth mics and recovers a recording after a crash.', 'Mac'),
            ('Search every transcript', 'Find the moment something was said, across all your lectures.', 'Mac'),
            ('Bring your own audio', 'Import an audio file and transcribe it the same way.', 'Mac'),
            ('Export', 'The transcript, the audio, or the lecture as a deck.', 'Mac'),
        ]),
        ('Ask and Siri', [
            ('Ask archeus', 'Answers from your deck with slide citations, with your Ask history and “Ask me this tomorrow”.', ''),
            ('Siri AI', 'Apple Intelligence on your Mac summarizes the open slide, writes a three-question quiz, answers about the slide with its source, and summarizes a lecture with its key moments.', 'Mac'),
        ]),
        ('Notes', [
            ('Notes by slide or by page', 'Notes for each slide, and pages with icons, covers, favourites and sub-pages.', ''),
            ('Page history', 'Go back to an earlier version of any page.', ''),
            ('Organize', 'Re-outline a page with AI, or offline without it.', ''),
        ]),
        ('Mac and iPhone', [
            ('archeus Link', 'Pair with a 6-digit code over Wi-Fi, encrypted. Notes, progress and Ask history merge; a note changed on both is held for you to review.', ''),
            ('Your lectures on iPhone', 'Recordings, transcripts and note images are copied to your iPhone.', 'iPhone'),
            ('Profiles and a passcode', 'Separate profiles with a name, colour and photo, and a passcode lock.', 'Mac'),
        ]),
    ],
    note='Lecture recording and Siri AI need macOS 26 with Apple Intelligence. Ask archeus uses your own Groq or Claude key, or Ollama.',
)

ALL['ortho'] = dict(
    sub='A Mac study library for orthodontics. Every feature here is in the app today.',
    stars=[
        ('Narrated lessons', 'Hear a slide taught in a Siri or premium voice, at your speed.', ''),
        ('Source books', 'Open the textbook page a slide came from, right beside it.', ''),
        ('Ask archeus', 'Answers from your deck, with the slides they came from.', ''),
        ('Say “archeus”', 'Say the wake word, then your question, without touching the keyboard.', ''),
        ('Spaced review', 'Quiz yourself and let review bring material back when it’s due.', ''),
        ('Today’s plan', 'A day plan with study blocks, built around your exam date and goal.', ''),
    ],
    groups=[
        ('Reader', [
            ('12 units, 138 topics', 'Growth, diagnosis and treatment planning, with related topics a click away.', ''),
            ('Mark it up', 'Highlight, add sticky notes and bookmarks.', ''),
            ('Find anything', 'Find in the deck, or search everything from Home.', ''),
        ]),
        ('Study', [
            ('Question bank', 'Your scores, misses and confidence, kept over time.', ''),
            ('Cover mode', 'Hide the answer and give yourself time to think first.', ''),
            ('Organize your notes', 'Re-outline notes with AI.', ''),
        ]),
        ('On your Mac', [
            ('Keyboard first', 'Shortcuts for every view, and a sheet that lists them.', ''),
            ('Profiles and a passcode', 'Separate profiles, a passcode lock and rolling backups.', ''),
            ('Export', 'Back up your work or export it as Markdown.', ''),
        ]),
    ],
    note='Ask archeus uses your own Groq or Claude key, or Ollama.',
)

ALL['deck-tutor'] = dict(
    sub='Hear it taught, test yourself, mark it up and ask. Every feature here is in the app today.',
    stars=[
        ('Teach', 'Press Space and the slide is taught aloud with word-by-word subtitles. Repeat or skip a line, and set the speed from 0.75× to 2×.', ''),
        ('Hide answers', 'Question-style slides keep the answer covered until you’re ready. Then grade yourself Missed, Shaky or Got it. No cards to make.', ''),
        ('Ask archeus', 'Answers from your slides with citations you can tap. Ask for it as a lesson, a board-style answer, a vignette, a “why not” or a comparison.', ''),
        ('Folders from a practice test', 'Paste the question IDs from a practice test and the matching slides land in a folder, ready to drill.', 'Mac'),
        ('Siri AI', 'Apple Intelligence, on the device: summarize a slide, quiz yourself on it, or ask Siri about it and follow up by voice.', ''),
        ('archeus Link', 'Pair your Mac and iPhone with a 6-digit code over Wi-Fi. Highlights, ink, stickies, notes, folders, recall and Ask history all merge, encrypted.', ''),
    ],
    groups=[
        ('Study and recall', [
            ('Quick recall and due review', 'Spaced-repetition cards that bring a slide back when it’s due. Nothing new comes due in the last two days before the exam.', ''),
            ('Today’s plan', 'Your exam countdown, a daily quota and focus systems, through three phases: Start, Integrate and Sharpen.', ''),
            ('Levels and scores', 'See how much of each deck you’ve covered, and log your real practice-test scores. No made-up predictions.', ''),
            ('Reader view', 'Small slide text, shown as one large, easy column.', ''),
        ]),
        ('Finding things', [
            ('Search every deck', 'Find in the deck, or search every deck from Home.', ''),
            ('Outline, systems and bookmarks', 'Jump through the outline or by organ system, and keep your bookmarks a key away.', ''),
            ('Figures up close', 'Zoom a figure up to 8× and open the book page it came from.', ''),
        ]),
        ('Marking up', [
            ('Annotate', 'Pen, highlighter, arrow, text and eraser in your colours, plus a laser pointer that leaves no mark.', ''),
            ('Select text', 'Select a phrase for Explain, High-yield?, Read, Note or Copy.', ''),
            ('Sticky notes', 'Notes that stay on the slide.', ''),
            ('Notes pages', 'An outline for each slide, and pages with blocks, templates such as Case presentation and Self-test, page history and export to Markdown or PDF.', 'Mac'),
        ]),
        ('More from Ask archeus', [
            ('Vignette me and more', 'One-tap questions: Vignette me, The trap, Re-ask my miss, Explain my highlights, Worked example and Teach it back.', ''),
            ('After every answer', 'Simpler, Deeper, Ask me tomorrow, Add to folder and Note, plus Drill 5 on what you just read.', ''),
            ('Your choice of model', 'Groq for open models by default, or Claude Haiku, Sonnet and Opus with a Claude key. With no key it still finds the right slides.', ''),
            ('Beyond your slides', 'Turn on Beyond and the question also goes to the web, labeled as web.', ''),
            ('It remembers', 'Pin, edit or forget what it keeps about you, and go back through past conversations.', ''),
        ]),
        ('Voice and Siri', [
            ('Say “archeus”', 'Press M or say the wake word on your Mac, then ask out loud.', 'Mac'),
            ('Siri', 'Ask, summarize, explain this, quiz me, resume, open a deck or bookmark this slide. Slides show up in Spotlight too.', 'iPhone'),
            ('archeus · with you', 'A morning brief and check-ins through the day. It asks before it does anything.', ''),
        ]),
        ('Yours, and private', [
            ('The door', 'Profiles with a name, photo and colour behind a scrub-in screen, with a passcode, Touch ID on iPhone and ⌘L to lock the Mac.', ''),
            ('Stays on your Mac', 'Your record, notes and folders stay on your Mac. A question goes only to the AI service you chose, and Settings says exactly what is sent.', ''),
            ('Made for the keyboard', 'A key for nearly everything, a sheet that lists them, and a full menu bar.', 'Mac'),
        ]),
    ],
    note='Siri AI needs Apple Intelligence. Ask archeus uses your own Groq or Claude key.',
)

ALL['residency'] = dict(
    sub='Every OMFS program, your odds, your externships and the Match. Every feature here is in the app today.',
    stars=[
        ('Command center', 'Your programs with the soonest deadline first, what’s up next, your to-dos and your best fit so far, on one screen.', ''),
        ('Every program, in depth', 'Each program has eight tabs: profile, getting in, people, money and life, what applicants say, your scorecard, your notes and your plan.', ''),
        ('My chances', 'Enter your CBSE on any scale, GPA, class rank, research and externships. Each program gets a tier, from Strong to Long shot, with a likely range of invites.', ''),
        ('Should I retake?', 'What extra CBSE points would buy you, with retest noise taken into account and the odds shown as a range.', ''),
        ('Externship planner', 'Weeks that avoid clashes and CBSE study, the date to ask by, a documents tracker and a request email drafted for you.', ''),
        ('Ask with Siri AI', 'Apple Intelligence on your iPhone answers from your own list and shows what it used.', 'iPhone'),
    ],
    groups=[
        ('Programs', [
            ('All 114 programs', 'Every OMFS program listed in ADEA PASS. Search, filter by region or status, and sort by seats, deadline, odds or fit.', ''),
            ('Four-year, six-year or both', 'One switch changes the whole app to the track you’re after.', ''),
            ('Map', 'Every training site, coloured by track or by your odds.', ''),
            ('Compare', 'Programs side by side, line by line.', ''),
            ('Scorecard and fit', 'Rate twelve criteria and weight what matters to you. Your fit score follows.', ''),
        ]),
        ('Your application', [
            ('Deadlines', 'The next deadline for each program. If a program’s own page gives an earlier date, that’s the one you see.', ''),
            ('Calendar', 'Deadlines, interviews, externships, to-dos, letters and CBSE dates, with clashes flagged. Export it with alarms.', ''),
            ('Checklist', 'Application tasks month by month.', ''),
            ('Letters of recommendation', 'Each writer from Not asked yet to Thanked, with a reminder and a thank-you drafted for you.', ''),
            ('Pipeline', 'Your list by stage, from Researching to Ranking.', ''),
        ]),
        ('Planning', [
            ('Build my list', 'Pick regions, tracks, must-haves and a minimum first-year pay, and get a balanced list with what applying will cost.', ''),
            ('Does externing here matter?', 'For each program, whether an externship there is likely to count.', ''),
            ('Rank list', 'Drag to reorder, or order by fit.', ''),
        ]),
        ('Interviews and the field', [
            ('Interview prep', 'A question bank to browse, practise or drill as flashcards, filtered by category or by program, with answer outlines and day-of tips.', ''),
            ('Field guide', 'From the first year of dental school to the Match: tracks explained, the match by year, military programs and application tips, with where the data comes from.', ''),
            ('Notes', 'A tagged journal of calls, externships and interviews, with search.', ''),
        ]),
        ('Assistants and Siri', [
            ('Muse and Claude Duet', 'Ask for a change in plain words. Residency applies it and lists it in Recent changes, with Undo.', ''),
            ('Siri', '“What’s due?”, “What are my chances?”, “Add a note”, or ask what Residency says about a program.', 'iPhone'),
            ('Widgets', 'Your next deadline and your list on the Home Screen and Lock Screen.', 'iPhone'),
            ('Reminders', 'Switch on reminders for deadlines, interviews, externships, the CBSE and to-dos.', 'iPhone'),
        ]),
        ('Every device, yours alone', [
            ('Made for iPhone Duo', 'Folded, the controls sit by the camera. Open, it becomes a sidebar and a detail view, and the page you’re on carries over.', 'Duo'),
            ('Sync with no server', 'Pair over Wi-Fi with a 6-digit code, or use iCloud Drive. Changes merge field by field, and a clash asks which to keep.', ''),
            ('The door', 'A scrub-in lock screen with Face ID or Touch ID.', ''),
            ('Your data, your files', 'Search everything with ⌘K, back up, export your list as a spreadsheet, or erase it all.', ''),
        ]),
    ],
    note='Program data comes from ADEA PASS listings and the programs’ own pages, checked in 2026. Confirm dates with each program.',
)
