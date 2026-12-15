#!/bin/zsh
# Crea un certificado de firma local para KAI Trackpad.
#
# Con firma ad-hoc, cada compilación produce una identidad nueva y macOS
# olvida el permiso de Accesibilidad. Con este certificado la identidad es
# estable: se concede una vez y sobrevive a las recompilaciones.
#
#   ./scripts/local-cert.sh            crea e importa "KAI Trackpad Local"
#   ./scripts/local-cert.sh "Mi nombre"
#
# No hace falta cuenta de Apple Developer. El certificado es autofirmado y
# solo sirve en este Mac.
set -eu
cd -- "${0:A:h}/.."

name="${1:-KAI Trackpad Local}"
work="$(mktemp -d)"
pass="kai-local"

if security find-identity -p codesigning 2>/dev/null | grep -q "\"$name\""; then
  echo "Ya existe «$name»; no se crea otro."
  exit 0
fi

openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
  -keyout "$work/key.pem" -out "$work/cert.pem" -subj "/CN=$name/O=KAI" \
  -addext "basicConstraints=critical,CA:false" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning" 2>/dev/null

# Algoritmos antiguos: es lo que acepta el marco de seguridad de macOS.
openssl pkcs12 -export -legacy -macalg sha1 \
  -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES \
  -out "$work/id.p12" -inkey "$work/key.pem" -in "$work/cert.pem" \
  -passout "pass:$pass" -name "$name" 2>/dev/null

security import "$work/id.p12" -k ~/Library/Keychains/login.keychain-db \
  -P "$pass" -T /usr/bin/codesign -A >/dev/null
rm -rf "$work"

echo "Certificado «$name» creado en el llavero de inicio."
echo "Compile con ./build.sh: lo usará solo y el permiso de Accesibilidad dejará de perderse."
