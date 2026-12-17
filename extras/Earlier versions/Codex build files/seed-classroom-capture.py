import base64
import json
from datetime import datetime, timedelta, timezone
from html import escape
from pathlib import Path

root = Path('work/classroom-capture-data-path').read_text().strip()
dest = Path(root) / 'Documents' / 'archeus Classroom'
for sub in ('state', 'corpus', 'quizzes'):
    (dest / sub).mkdir(parents=True, exist_ok=True)

now = datetime.now(timezone.utc)
stamp = lambda days=0: (now + timedelta(days=days)).isoformat(timespec='milliseconds').replace('+00:00', 'Z')
date = lambda days=0: (now + timedelta(days=days)).date().isoformat()
device = {'id': 'classroom-marketing-fixture', 'name': 'Example library', 'kind': 'mac'}
molar = base64.b64encode(Path('work/capture-review/classroom-illustration.jpg').read_bytes()).decode()
examples = [
    ('Which tissue covers the crown of a tooth?', 'Enamel', ['Dentin','Cementum','Pulp'], 'Enamel is the mineralized outer layer of the crown.', 'Crown anatomy'),
    ('Which tissue lies directly beneath enamel?', 'Dentin', ['Pulp','Gingiva','Alveolar bone'], 'Dentin forms most of the tooth and supports the layer of enamel above it.', 'Crown anatomy'),
    ('What do we call the surface of a tooth nearest the tongue?', 'Lingual', ['Buccal','Mesial','Distal'], 'Lingual refers to the tongue-facing surface.', 'Dental terminology'),
    ('Which term means toward the midline of the dental arch?', 'Mesial', ['Distal','Occlusal','Apical'], 'Mesial means toward the midline in the dental arch.', 'Dental terminology'),
    ('Where is the pulp chamber in a molar?', 'Inside the crown', ['On the biting surface','Outside the root','In the gingiva'], 'The pulp chamber sits inside the crown and continues into the root canals.', 'Pulp'),
    ('Which term describes the biting surface of a molar?', 'Occlusal', ['Lingual','Apical','Cervical'], 'Occlusal is the surface on which the posterior teeth meet.', 'Dental terminology'),
    ('What is the visible part of the tooth above the gumline called?', 'Clinical crown', ['Root apex','Pulp canal','Cementum'], 'The clinical crown is the part of the tooth visible in the mouth.', 'Crown anatomy'),
    ('Which tooth class usually has the broadest chewing surface?', 'Molars', ['Incisors','Canines','Premolars'], 'Molars have broad chewing surfaces for grinding.', 'Tooth morphology'),
    ('What covers the outer surface of a tooth root?', 'Cementum', ['Enamel','Pulp','Gingiva'], 'Cementum covers the root surface and helps anchor the tooth.', 'Root anatomy'),
    ('Which part is closest to the tip of a tooth root?', 'Apex', ['Cusp','Crown','Marginal ridge'], 'The apex is the tip of the tooth root.', 'Root anatomy'),
]
library = [
    ('anatomy', 'Dental Anatomy', '#1FBCF5', 'tooth', 8, 'Unit 2 review', [('molar', 'Tooth Structure'), ('terms', 'Dental Terminology')]),
    ('restorative', 'Restorative Dentistry', '#34D399', 'cross.case', 15, 'Foundations', [('landmarks', 'Tooth Landmarks')]),
    ('perio', 'Periodontology', '#ACA6F7', 'waveform.path', 23, 'Foundations', [('roots', 'Root Anatomy')]),
]
manifest = {'format': 1, 'written': stamp(), 'device': device, 'classes': []}
progress = {}
for cix, (classid, name, color, icon, days, examname, quizzes) in enumerate(library):
    cls = {'id':classid, 'name':name, 'color':color, 'icon':icon, 'exam_date':None, 'exams':[]}
    exam = {'id':classid+'-review', 'name':examname, 'exam_date':date(days), 'quizzes':[]}
    items = []
    for qix, (quizid, quizname) in enumerate(quizzes):
        file = 'quizzes/'+quizid+'.html'
        page = ['<!doctype html><html lang="en"><meta charset="utf-8"><title>'+escape(quizname)+'</title><body>']
        for i in range(len(examples)):
            stem, answer, other, why, topic = examples[(i + cix + 2*qix) % len(examples)]
            qid = str(i+1)
            choices = other.copy()
            answer_at = ((i * 3) + 1) % 4
            choices.insert(answer_at, answer)
            opts = dict(zip('ABCD', choices))
            correct = 'ABCD'[answer_at]
            items.append({'key':quizid+':'+qid, 'quiz_id':quizid, 'qid':qid, 'quiz':quizname, 'exam':examname,
                          'stem':stem, 'options':opts, 'answer':correct, 'explanation':why,
                          'text':' '.join([stem,*choices,why,topic])})
            frame = '<div class="q-slide-col"><img alt="Illustration of the structure of a tooth" src="data:image/jpeg;base64,'+molar+'"></div>'
            options = ''.join('<div class="option" data-letter="'+k+'">'+escape(v)+'</div>' for k,v in opts.items())
            page.append('<article class="q-card" data-qid="'+qid+'" data-answer="'+correct+'">'+frame+
                        '<span class="q-topic">'+escape(topic)+'</span><div class="q-stem">'+escape(stem)+'</div>'+
                        options+'<div class="explanation">'+escape(why)+'</div></article>')
            if quizid == 'molar' and i < 3 or quizid == 'terms' and i in [0,3] or quizid == 'landmarks' and i < 2:
                progress.setdefault(quizid, {'answers':{},'reset_t':None,'bookmarks':{},'pos':{'qid':'2','t':stamp(-2)}})
                progress[quizid]['answers'][qid] = {'l':correct if i == 1 else 'ABCD'[(answer_at+1)%4], 'ok':i==1,'t':stamp(-2)}
                if i == 1:
                    progress[quizid]['bookmarks'][qid] = {'on':True,'t':stamp(-2)}
        page.append('</body></html>')
        path = dest / file
        path.write_text('\n'.join(page))
        exam['quizzes'].append({'id':quizid,'name':quizname,'n_questions':len(examples),'file':file,'size':path.stat().st_size,'added':stamp(-10)})
    cls['exams'].append(exam)
    manifest['classes'].append(cls)
    (dest / 'corpus' / (classid+'.json')).write_text(json.dumps({'format':1,'class_id':classid,'written':stamp(),'items':items}))
(dest / 'manifest.json').write_text(json.dumps(manifest))
(dest / 'state' / 'classroom-marketing-fixture.json').write_text(json.dumps({'format':1,'written':stamp(-2),'device':device,'quizzes':progress}))
print('Fixture uses three authored sample classes and fully original synthetic question records.')
