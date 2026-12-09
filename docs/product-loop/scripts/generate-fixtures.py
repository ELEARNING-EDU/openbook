"""Synthetic book fixtures, authored for OpenBook; CC0. Run from workspace root."""
from pathlib import Path
import hashlib,json,struct,zlib,zipfile,io
ROOT=Path(__file__).resolve().parents[3]
def png(rgb):
 def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
 return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',20,30,8,2,0,0,0))+chunk(b'IDAT',zlib.compress((b'\0'+bytes(rgb)*20)*30))+chunk(b'IEND',b'')
def pdf():
 objs=[b'<< /Type /Catalog /Pages 2 0 R >>',b'<< /Type /Pages /Kids [3 0 R 5 0 R] /Count 2 >>',b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Resources << >> /Contents 4 0 R >>',b'<< /Length 29 >>\nstream\n1 0 0 rg 0 0 200 300 re f\nendstream',b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 200] /Rotate 90 /Resources << >> /Contents 6 0 R >>',b'<< /Length 29 >>\nstream\n0 0 1 rg 0 0 300 200 re f\nendstream']
 # actual stream lengths, not guessed
 import re
 objs=[re.sub(rb'/Length \d+', lambda m:b'/Length '+str(len(o.split(b'stream\n')[1].split(b'endstream')[0])).encode(),o) if b'stream\n' in o else o for o in objs]
 out=b'%PDF-1.4\n'; offsets=[0]
 for i,o in enumerate(objs,1): offsets.append(len(out)); out+=str(i).encode()+b' 0 obj\n'+o+b'\nendobj\n'
 start=len(out); out+=b'xref\n0 7\n0000000000 65535 f \n'
 for off in offsets[1:]: out+=f'{off:010d} 00000 n \n'.encode()
 return out+f'trailer\n<< /Size 7 /Root 1 0 R >>\nstartxref\n{start}\n%%EOF\n'.encode()
fb2='''<?xml version="1.0" encoding="UTF-8"?><FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink"><description><title-info><book-title>Sách thử nghiệm</book-title><author><first-name>Minh</first-name><last-name>An</last-name></author><lang>vi</lang></title-info></description><body><section><title><p>Chương Một</p></title><p>Tiếng Việt 😀 é. <strong>Ánh sáng</strong> và <emphasis>biển cả</emphasis>.</p><section><title><p>Chương Hai</p></title><p>Trang tiếp theo.</p></section></section></body><body name="notes"><section id="n1"><p>Ghi chú cuối sách.</p></section></body></FictionBook>'''.encode()
zipbuf=io.BytesIO()
with zipfile.ZipFile(zipbuf,'w',zipfile.ZIP_DEFLATED) as z:
 for name,color in [('10.png',(0,0,255)),('2.png',(0,255,0)),('01.png',(255,0,0))]:
  info=zipfile.ZipInfo(name,date_time=(1980,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;z.writestr(info,png(color))
 z.writestr(zipfile.ZipInfo('__MACOSX/._1.png',date_time=(1980,1,1,0,0,0)),b'ignored')
def kindle(version=3, compression=1, drm=False, fixed=False):
 text=b'<html><head><title>OpenBook sample</title></head><body><h1>Chapter 1</h1><p>OpenBook mobile format fixture.</p></body></html>'
 header=bytearray(78); header[:15]=b'OpenBook sample'; header[60:68]=b'BOOKMOBI'; struct.pack_into('>H',header,76,2)
 if version==8:
  mobi=bytearray(b'MOBI'+struct.pack('>5I',264,2,65001,1,8)+b'\xff'*240)
  for off,value in [(68,280),(72,15),(76,9),(100,0),(108,0),(112,0),(196,0),(204,0),(212,0),(224,0)]:struct.pack_into('>I',mobi,off,value)
  exth = b'EXTH'+struct.pack('>4I',24,1,122,12)+b'true' if fixed else b''
  if fixed:
   struct.pack_into('>I',mobi,112,0x40);struct.pack_into('>I',mobi,68,304)
  suffix=exth+b'OpenBook sample'
 else:
  mobi=b'MOBI'+struct.pack('>5I',24,2,65001,1,3);suffix=b''
 rec0=struct.pack('>HHIHHHH',compression,0,len(text),1,4096,1 if drm else 0,0)+mobi+suffix
 return bytes(header)+struct.pack('>II',94,0)+struct.pack('>II',94+len(rec0),1)+rec0+text
files={'sample.fb2':fb2,'sample.pdf':pdf(),'sample.cbz':zipbuf.getvalue(),'xxe.fb2':b'<!DOCTYPE FictionBook [<!ENTITY leak SYSTEM "file:///etc/passwd">]><FictionBook><body><section><p>&leak;</p></section></body></FictionBook>','corrupt.pdf':b'%PDF-1.4\ntruncated'}
files.update({'sample.mobi':kindle(), 'palmdoc.mobi':kindle(compression=2), 'sample.azw3':kindle(version=8), 'protected.mobi':kindle(drm=True), 'fixed.azw3':kindle(version=8,fixed=True)})
upstream=ROOT/'android/third_party/libmobi/tests/fixtures/huff-hybrid.mobi'
if not upstream.is_file():raise SystemExit('Missing required upstream HUFF conformance fixture')
files['huff-hybrid.mobi']=upstream.read_bytes()
for base in [ROOT/'android/app/src/test/resources/book-formats',ROOT/'ios/EpubReaderTests/Fixtures/book-formats',ROOT/'android/app/src/androidTest/assets/book-formats']:
 base.mkdir(parents=True,exist_ok=True)
 (base/'UPSTREAM-NOTICE.md').write_bytes((upstream.parent/'NOTICE.md').read_bytes())
 for name,data in files.items():(base/name).write_bytes(data)
 (base/'manifest.json').write_text(json.dumps([{'id':n,'sha256':hashlib.sha256(d).hexdigest(),'source':('libmobi v0.12 tests/samples/sample-unicode-huffdic.mobi' if n=='huff-hybrid.mobi' else 'OpenBook synthetic generator'),'license':('LGPL-3.0-or-later (upstream distribution)' if n=='huff-hybrid.mobi' else 'CC0-1.0')} for n,d in files.items()],ensure_ascii=False,indent=2)+'\n')
print('Generated',len(files),'fixtures per platform (10 authored, 1 upstream)')
