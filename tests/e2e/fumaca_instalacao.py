"""Fumaça pós-instalação (usada na CI de Windows, Mac e Linux): espera a ferramenta e o servidor do celular
subirem pelo iniciador e confere as três portas. HTTPS é verificado contra a CA local, como no celular."""
import ssl
import sys
import time
import urllib.request
from pathlib import Path

CA = Path("dados/movel/tls/ca.crt")
ALVOS = [("http://localhost:8501/_stcore/health", None, b"ok"),
         ("http://localhost:8080/ca.crt", None, b"BEGIN CERTIFICATE"),
         ("https://localhost:8443/api/hora", "ca", b"agora"),
         ("https://localhost:8443/", "ca", b"app.js")]


def buscar(url, ctx):
    with urllib.request.urlopen(url, timeout=5, context=ctx) as r:
        return r.read()


limite = time.time() + float(sys.argv[1] if len(sys.argv) > 1 else 180)
pendentes = list(ALVOS)
while pendentes and time.time() < limite:
    for alvo in list(pendentes):
        url, verif, esperado = alvo
        try:
            ctx = ssl.create_default_context(cafile=str(CA)) if verif else None
            if esperado in buscar(url, ctx):
                print("OK  ", url)
                pendentes.remove(alvo)
        except Exception as exc:  # noqa: BLE001 — ainda subindo
            ultimo = f"{url}: {exc}"
    time.sleep(2)
if pendentes:
    print("FALHOU:", [a[0] for a in pendentes], "| último erro:", ultimo)
    sys.exit(1)
print("Instalação funcionando: ferramenta, certificado e app do celular.")
