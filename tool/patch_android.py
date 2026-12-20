"""Adapte le dossier android/ généré par `flutter create` (exécuté dans la CI).

- nom affiché « Mes repas », allowBackup désactivé
- icône de l'application
- signature release avec la clé fournie par les secrets GitHub (jamais dans le dépôt)
- R8 (minify) activé en release
"""
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(ROOT, "android", "app")
MANIFEST = os.path.join(APP, "src", "main", "AndroidManifest.xml")


def read(p):
    with open(p, encoding="utf-8") as fh:
        return fh.read()


def write(p, s):
    with open(p, "w", encoding="utf-8") as fh:
        fh.write(s)


# 1. Manifest
m = read(MANIFEST)
m = re.sub(r'android:label="[^"]*"', 'android:label="Mes repas"', m, count=1)
if "android:allowBackup" not in m:
    m = m.replace("<application",
                  '<application\n        android:allowBackup="false"\n'
                  '        android:fullBackupContent="false"', 1)
write(MANIFEST, m)

# 2. Icônes
res_src = os.path.join(ROOT, "icon", "res")
res_dst = os.path.join(APP, "src", "main", "res")
for folder in os.listdir(res_src):
    dst = os.path.join(res_dst, folder)
    os.makedirs(dst, exist_ok=True)
    for f in os.listdir(os.path.join(res_src, folder)):
        shutil.copy(os.path.join(res_src, folder, f), os.path.join(dst, f))

# 3. Signature + R8
kts = os.path.join(APP, "build.gradle.kts")
groovy = os.path.join(APP, "build.gradle")
signing = os.environ.get("KEYSTORE_PATH")
if os.path.exists(kts):
    g = read(kts)
    if not signing:
        g = g.replace('signingConfig = signingConfigs.getByName("debug")',
                      'signingConfig = signingConfigs.getByName("debug")\n'
                      '            isMinifyEnabled = true\n'
                      '            isShrinkResources = true')
    if signing:
        block = '''    signingConfigs {
        create("release") {
            storeFile = file(System.getenv("KEYSTORE_PATH"))
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS")
            keyPassword = System.getenv("KEY_PASSWORD")
        }
    }

    buildTypes {'''
        g = g.replace("    buildTypes {", block, 1)
        g = g.replace('signingConfig = signingConfigs.getByName("debug")',
                      'signingConfig = signingConfigs.getByName("release")\n'
                      '            isMinifyEnabled = true\n'
                      '            isShrinkResources = true')
    write(kts, g)
elif os.path.exists(groovy):
    g = read(groovy)
    if signing:
        block = '''    signingConfigs {
        release {
            storeFile file(System.getenv("KEYSTORE_PATH"))
            storePassword System.getenv("KEYSTORE_PASSWORD")
            keyAlias System.getenv("KEY_ALIAS")
            keyPassword System.getenv("KEY_PASSWORD")
        }
    }

    buildTypes {'''
        g = g.replace("    buildTypes {", block, 1)
        g = g.replace("signingConfig signingConfigs.debug",
                      "signingConfig signingConfigs.release\n"
                      "            minifyEnabled true\n"
                      "            shrinkResources true")
    write(groovy, g)
else:
    sys.exit("build.gradle introuvable")

if signing and "release" not in read(kts if os.path.exists(kts) else groovy):
    sys.exit("signature release non appliquée")
print("android/ adapté (signature release: %s)" % ("oui" if signing else "NON"))
