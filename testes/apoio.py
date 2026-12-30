"""Monta arquivos de entrada e roda o programa COBOL para os testes."""

import os
import shutil
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PROGRAMA = RAIZ / "bin" / ("extrato.exe" if os.name == "nt" else "extrato")
MSYS2 = r"C:\msys64\ucrt64"


def ambiente():
    env = dict(os.environ)
    if os.name == "nt" and not shutil.which("cobc"):
        env["PATH"] = MSYS2 + r"\bin" + os.pathsep + env["PATH"]
        env["COB_CONFIG_DIR"] = MSYS2 + r"\share\gnucobol\config"
    return env


def com_digito(numero):
    """Acrescenta o dígito verificador (módulo 11, pesos 2 a 6)."""
    texto = f"{numero:05d}"
    soma = sum(int(n) * peso for n, peso in zip(texto, (6, 5, 4, 3, 2)))
    digito = 11 - soma % 11
    return texto + str(0 if digito > 9 else digito)


def conta(numero, saldo=0, limite=0, titular="PESSOA FICTICIA"):
    """Valores em centavos."""
    sinal = "-" if saldo < 0 else "+"
    return f"0001{numero}{titular:<30}{sinal}{abs(saldo):013d}{limite:013d}"


def lancamento(nsu, conta, valor, natureza="C", data="20261210", historico="TESTE"):
    nsu = f"{nsu:06d}" if isinstance(nsu, int) else nsu
    valor = f"{valor:013d}" if isinstance(valor, int) else valor
    return f"1{nsu}{conta}{data}{natureza}{valor}{historico:<30}"


def lote(linhas, inicio="20261201", fim="20261231", quantidade=None, total=None):
    if quantidade is None:
        quantidade = len(linhas)
    if total is None:
        valores = [linha[22:35] for linha in linhas]
        total = sum(int(v) for v in valores if len(v) == 13 and v.isdecimal())
    return [f"0{inicio}{fim}", *linhas, f"9{quantidade:06d}{total:017d}"]


class Resultado:
    def __init__(self, processo, pasta):
        self.codigo = processo.returncode
        self.tela = processo.stdout
        self.erro = processo.stderr
        self.pasta = pasta

    def linhas(self, nome):
        return (self.pasta / nome).read_text("latin-1").splitlines()

    def saldos(self):
        """Saldo final de cada conta, em centavos."""
        return {
            linha[4:10]: int(linha[40:54])
            for linha in self.linhas("saldos.txt")
        }

    def recusas(self):
        """Pares (linha do arquivo, código do motivo)."""
        return [
            (int(linha[:7]), linha[9:12]) for linha in self.linhas("recusados.txt")[1:]
        ]


def rodar(contas, lancamentos, saida):
    processo = subprocess.run(
        [PROGRAMA, str(contas), str(lancamentos), str(saida)],
        capture_output=True, text=True, encoding="latin-1",
        env=ambiente(), timeout=60,
    )
    return Resultado(processo, Path(saida))
