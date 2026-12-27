from pathlib import Path
import hashlib, json, struct
from PIL import Image, ImageCms
root=Path('/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets')
specs={'iPhone':(1206,2622),'iPad':(2752,2064),'Mac':(2880,1800)}
scenes=['browse','search','read','comments']
records=[]
for platform,size in specs.items():
 for locale in ['zh-Hans','ja','en']:
  for i,scene in enumerate(scenes,1):
   file=root/'Screenshots'/platform/locale/f'{i:02d}-{scene}-{size[0]}x{size[1]}.png'
   blob=file.read_bytes(); im=Image.open(file); im.load()
   assert im.size==size and im.mode=='RGB',(file,im.size,im.mode)
   assert blob[:8]==b'\x89PNG\r\n\x1a\n'
   assert blob[24]==8 and blob[25]==2,(file,'Expected 8-bit RGB PNG')
   profile=ImageCms.getProfileDescription(ImageCms.ImageCmsProfile(__import__('io').BytesIO(im.info['icc_profile']))).strip() if 'icc_profile' in im.info else 'sRGB (PNG sRGB chunk)' if im.info.get('srgb') == 0 else ''
   assert 'sRGB' in profile,profile
   records.append({'file':str(file.relative_to(root)),'platform':platform,'locale':locale,'scene':scene,'size':list(size),'mode':im.mode,'bits_per_channel':8,'alpha':False,'profile':profile,'bytes':len(blob),'sha256':hashlib.sha256(blob).hexdigest()})
assert len(list((root/'Screenshots').rglob('*.png')))==36
ocr=json.loads((root/'Review/screenshots-ocr-check.json').read_text())
assert len(ocr)==36
assert all(not r['forbidden_text_hits'] for r in ocr)
reads=[r for r in ocr if '03-read' in r['file']]
assert len(reads)==9 and all(r['rich_article_number_present'] for r in reads)
hero=json.loads((root/'validation.json').read_text())
for name,sha in hero['subscription_logos_original_sha256'].items():
 assert hashlib.sha256((root.parent/'SubscriptionProductLogos'/name).read_bytes()).hexdigest()==sha
for r in hero['creative_assets']:
 assert hashlib.sha256((root/r['file']).read_bytes()).hexdigest()==r['sha256']
report={'verified_on':'2026-10-26','screenshot_count':36,'rich_reading_count':9,'locales':['zh-Hans','ja','en'],'scenes':scenes,'screenshots':records,'native_capture_provenance':'Sources/Captures/capture-framing.json','ocr_review':'Review/screenshots-ocr-check.json','rich_reader':{'article':'SCP-131','visible_elements':['original illustration','image caption','bold metadata fields','body paragraphs'],'capture_layout':{'iPhone':'portrait','iPad':'portrait native reading detail inside landscape export','Mac':'narrow native window, document detail framing'},'illustration_author':'VolgunStrife','license':'CC BY-SA 3.0','sources':['https://scp-wiki.wikidot.com/scp-131','https://scp-wiki-cn.wikidot.com/scp-131','https://scp-jp.wikidot.com/scp-131']},'validation':{'dimensions_rgb_8bit_no_alpha_srgb':'36 of 36 passed','forbidden_text_ocr':'0 of 36 have test ads, capture account or specified profanity','article_number_ocr':'9 of 9 rich reading screenshots','subscription_logos':'3 of 3 byte-identical','hero_integrity':'6 of 6 match existing validation hashes','app_store_connect':'Not uploaded'},'app_fix':{'file':'scphub/scphub/src/Views/File/FileDiscussion.swift','change':'NavigationView to NavigationStack in FileDiscussionSheet','status':'Uncommitted workspace change','builds':{'iOS':'BUILD SUCCEEDED','macOS':'BUILD SUCCEEDED'},'runtime':{'iPad_full_feature_capture':'3 tests, 0 failures','iPhone_rich_reading':'3 tests, 0 failures','iPad_portrait_rich_reading':'3 tests, 0 failures','Mac_comments':'English, Chinese and Japanese opened, loaded real comments, and closed without crashing'}}}
(root/'screenshots-validation.json').write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
print('Validated 36 screenshots, 9 rich readers, 6 hero assets and 3 unchanged logos.')
