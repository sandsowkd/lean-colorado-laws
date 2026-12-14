"""Offline regression tests for continuing from the archived municipal snapshot."""
from pathlib import Path
from tempfile import TemporaryDirectory
import hashlib
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from import_municipalcodes import resume_collection

class ContinueTest(unittest.TestCase):
    def setUp(self):
        self.cache=TemporaryDirectory()
        self.addCleanup(self.cache.cleanup)
        self.work=Path(self.cache.name)
        self.origin='https://example.municipal.codes/'
        self.row=dict(id='Code:1',citation='§ 1',text='Preserve me.',url=self.origin+'Code/1#1')
        self.saved=dict(records=[self.row],visited=[self.origin,self.origin+'Code/1'],
                        pending=[dict(url=self.origin+'Code/2',issue="FileNotFoundError")])
        self.info=dict(id='example',records=1,pending=1,url=self.origin)
        no_requests=patch('subprocess.run',side_effect=AssertionError("Unexpected network request"))
        no_requests.start()
        self.addCleanup(no_requests.stop)

    def add(self,link,body):
        key=hashlib.sha256((self.origin+link).encode()).hexdigest()[:20]
        (self.work/(key+'.html')).write_text('<html><body><main>'+body+'</main></body></html>')

    def merge(self):
        return resume_collection(self.info,self.saved,self.work)

    def test_empty_cache(self):
        r=self.merge()
        self.assertEqual(list(r['records'].values()),[self.row])
        self.assertEqual(r['pending'],self.saved['pending'])

    def test_new_cache_preserves_and_discovers(self):
        self.add('Code/2','<article data-short-cite="Sec 2" id="2"><header>Heading</header><p>New rule</p></article>'
                 '<li class="tocItem"><a href="/Code/3">Next</a></li>'
                 '<li class="tocItem"><a href="/Code/1">Earlier</a></li>'
                 '<li class="tocItem"><a href="https://other.example/code">Outside</a></li>')
        r=self.merge()
        self.assertEqual(r['records']['Code:1'],self.row)
        self.assertEqual(r['records']['Code:2']['text'],'New rule')
        self.assertEqual([x['url'] for x in r['pending']],[self.origin+'Code/3'])
        self.info.update(records=2)
        self.saved.update(records=list(r['records'].values()),pending=r['pending'],visited=sorted(r['seen']-{self.origin+'Code/3'}))
        self.assertEqual(self.merge()['records'],r['records'])

    def test_existing_id_preserved(self):
        self.add('Code/2','<article data-short-cite="Sec 1" id="1"><p>Inconsistent</p></article>')
        r=self.merge()
        self.assertEqual(r['records']['Code:1'],self.row)
        self.assertIn('Different text', r['pending'][0]['issue'])

    def test_inconsistent_counts(self):
        self.info['records']=2
        with self.assertRaises(ValueError):self.merge()

    def test_no_silent_drops(self):
        self.add('Code/2','No articles')
        self.assertEqual(self.merge()['pending'][0]['url'],self.origin+'Code/2')

if __name__=='__main__':unittest.main()
