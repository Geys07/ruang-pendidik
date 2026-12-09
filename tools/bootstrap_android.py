import pathlib, tempfile, subprocess, shutil, xml.etree.ElementTree as ET
root=pathlib.Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as t:
 p=pathlib.Path(t)/'ruangpendidik'
 subprocess.run(['flutter','create','--no-pub','--platforms=android','--org','com.galva.dashboard',str(p)],check=True)
 if (root/'android').exists(): raise SystemExit('Refusing to overwrite Android scaffold')
 shutil.copytree(p/'android',root/'android')
ns='http://schemas.android.com/apk/res/android'
ET.register_namespace('android',ns)
m=root/'android/app/src/main/AndroidManifest.xml'
tree=ET.parse(m); r=tree.getroot()
for permission in ['INTERNET','CAMERA']:
 ET.SubElement(r,'uses-permission',{f'{{{ns}}}name':'android.permission.'+permission})
a=r.find('application'); a.set(f'{{{ns}}}label','Ruang Pendidik Recovery')
# Separate application ID prevents overwriting the original installed app.
for g in (root/'android/app').glob('build.gradle*'):
 s=g.read_text(); import re
 s=re.sub(r'(applicationId\s*=?\s*["\'])com.galva.dashboard.ruangpendidik(["\'])',r'\g<1>com.galva.dashboard.ruangpendidik.recovery\2',s); g.write_text(s)
for folder in (root/'recovered_android_resources/res').glob('mipmap-*'):
 target=root/'android/app/src/main/res'/folder.name.replace('-v4',''); target.mkdir(exist_ok=True)
 shutil.copy2(folder/'launcher_icon.png',target/'ic_launcher.png')
tree.write(m,encoding='utf-8',xml_declaration=True)
