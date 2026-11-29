"""Pastas da versão celular, ao lado do banco (respeita GESTAO_DB, então testes ficam isolados)."""
import os
import time
from pathlib import Path

from app.config import caminho_banco

WEB = Path(__file__).resolve().parent / "web"


def raiz() -> Path:
    p = caminho_banco().parent / "movel"
    p.mkdir(parents=True, exist_ok=True)
    return p


def fila() -> Path:
    p = raiz() / "fila"
    p.mkdir(exist_ok=True)
    return p


def resultados() -> Path:
    p = raiz() / "resultados"
    p.mkdir(exist_ok=True)
    return p


def tls() -> Path:
    p = raiz() / "tls"
    p.mkdir(exist_ok=True)
    return p


def referencias() -> Path:
    return raiz() / "referencias.json"


def acessos() -> Path:
    return raiz() / "acessos.json"


def segredo() -> Path:
    return raiz() / "segredo.key"


def trocar(origem, destino, tentativas: int = 20) -> None:
    """Troca atômica (o servidor nunca lê arquivo pela metade). No Windows a troca falha enquanto o outro processo
    está com o arquivo aberto para leitura; a leitura dura milissegundos, então basta tentar de novo."""
    for i in range(tentativas):
        try:
            os.replace(origem, destino)
            return
        except PermissionError:
            if i == tentativas - 1:
                raise
            time.sleep(0.05)
