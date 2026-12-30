#!/usr/bin/env bash
# Compila o APK da Escala Dia Sim Dia Nao sem Gradle.
# Precisa de: JDK 17+, Android SDK (platform android-34 e build-tools 34.0.0).
# Uso: ANDROID_HOME=/caminho/do/sdk bash tools/build_apk.sh
# Assinatura: se a variavel ESCALA_KEYSTORE apontar para um keystore existente,
# usa ele (senha em ESCALA_KEYSTORE_PASS, padrao "android"); senao gera um
# keystore de teste na hora (serve para instalar do zero, nao atualiza por cima
# de uma instalacao assinada com outra chave).
set -euo pipefail
cd "$(dirname "$0")/.."
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
BT="$SDK/build-tools/34.0.0"
ANDROID_JAR="$SDK/platforms/android-34/android.jar"
VERSION="$(tr -d ' \n' < VERSION.txt)"
python3 tools/gerar_icone.py
rm -rf build
mkdir -p build/compiled-res build/classes build/dex dist
"$BT/aapt2" compile --dir app/res -o build/compiled-res/res.zip
"$BT/aapt2" link -o build/app-unsigned.apk -I "$ANDROID_JAR" \
  --manifest app/AndroidManifest.xml build/compiled-res/res.zip --auto-add-overlay
find app/src -name '*.java' > build/sources.txt
javac --release 8 -encoding UTF-8 -cp "$ANDROID_JAR" -d build/classes @build/sources.txt
"$BT/d8" --lib "$ANDROID_JAR" --min-api 26 --output build/dex $(find build/classes -name '*.class')
(cd build/dex && zip -q ../app-unsigned.apk classes.dex)
"$BT/zipalign" -f -p 4 build/app-unsigned.apk build/app-aligned.apk
KS="${ESCALA_KEYSTORE:-}"
if [ -z "$KS" ] || [ ! -f "$KS" ]; then
  KS="build/debug.keystore"
  keytool -genkeypair -keystore "$KS" -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
  echo "AVISO: assinado com chave de teste gerada agora."
fi
OUT="dist/Escala-Dia-Sim-Dia-Nao-v${VERSION}.apk"
"$BT/apksigner" sign --ks "$KS" --ks-pass "pass:${ESCALA_KEYSTORE_PASS:-android}" \
  --key-pass "pass:${ESCALA_KEYSTORE_PASS:-android}" --out "$OUT" build/app-aligned.apk
"$BT/apksigner" verify --verbose "$OUT"
ls -lh "$OUT"
sha256sum "$OUT"
