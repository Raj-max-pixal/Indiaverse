# the voice itself; parts of the library that only other languages need are left out
import sys, importlib.abc, importlib.machinery
from unittest.mock import MagicMock
class Stub(importlib.abc.MetaPathFinder, importlib.abc.Loader):      # parts that this voice does not need
    N={'gruut_ipa','torchaudio','gruut','jieba','pypinyin','mutagen','transformers','umap','trainer_','hangul_romanize','jamo','g2pkk','bangla','bnnumerizer','bnunicodenormalizer','MeCab','cutlet','unidic','spacy','nltk','encodec','pandas','k_diffusion','matplotlib'}
    def find_spec(self,n,p=None,t=None): return importlib.machinery.ModuleSpec(n,self,is_package=True) if n.split('.')[0] in self.N else None
    def create_module(self,spec): m=MagicMock(name=spec.name); m.__spec__=spec; m.__path__=[]; m.__name__=spec.name; m.__version__='4.40.0'; return m
    def exec_module(self,m): pass
sys.meta_path.append(Stub())
import json, os
def engine(folder):
    import torch; torch.set_num_threads(1); from TTS.utils.synthesizer import Synthesizer
    s = Synthesizer(tts_checkpoint=folder + '/fastpitch/small.pth', tts_config_path=folder + '/fastpitch/c2.json', vocoder_checkpoint=folder + '/hifigan/small.pth', vocoder_config=folder + '/hifigan/config.json', use_cuda=False)
    def say(t, who, path): s.save_wav(s.tts(t, speaker_name=who, split_sentences=len(t) > 90), path)
    return say
