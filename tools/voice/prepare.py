# makes the paths local and drops what is only needed for training
import json, torch, os
b=__import__('sys').argv[1].rstrip('/')+'/'
c=json.load(open(b+'fastpitch/config.json')); print({k:c.get(k) for k in ['model','use_phonemes','text_cleaner','speakers_file']}); c['speakers_file']=b+'fastpitch/speakers.pth'; c['model_args']['speakers_file']=b+'fastpitch/speakers.pth'; json.dump(c,open(b+'fastpitch/c2.json','w'))
print(torch.load(b+'fastpitch/speakers.pth',weights_only=True))
for k in ['fastpitch','hifigan']:
    f=b+k+'/best_model.pth'; d=torch.load(f,map_location='cpu',weights_only=False,mmap=True); print(k,list(d.keys())); torch.save({'model':d['model']},b+k+'/small.pth'); del d; os.remove(f); print(os.path.getsize(b+k+'/small.pth')//1000000)
