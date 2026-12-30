import random
import tempfile
import unittest
from pathlib import Path

from apoio import RAIZ, com_digito, conta, lancamento, lote, rodar

ANA = com_digito(10001)
BIA = com_digito(20002)


class Caso(unittest.TestCase):
    def setUp(self):
        temporaria = tempfile.TemporaryDirectory()
        self.addCleanup(temporaria.cleanup)
        self.pasta = Path(temporaria.name)

    def processar(self, linhas, contas=None, fim_de_linha="\n"):
        contas = contas or [conta(ANA, 10000), conta(BIA, 0, 5000)]
        for nome, conteudo in (("contas.txt", contas), ("lote.txt", linhas)):
            texto = "".join(linha + fim_de_linha for linha in conteudo)
            (self.pasta / nome).write_bytes(texto.encode("latin-1"))
        return rodar(self.pasta / "contas.txt", self.pasta / "lote.txt",
                     self.pasta / "saida")

    def conferir_interrompido(self, resultado, trecho):
        self.assertEqual(resultado.codigo, 16, resultado.tela)
        self.assertIn(trecho, resultado.erro)
        for nome in ("extrato.txt", "recusados.txt", "saldos.txt"):
            self.assertFalse((resultado.pasta / nome).exists(), nome)


class Saldos(Caso):
    def test_soma_creditos_e_subtrai_debitos(self):
        r = self.processar(lote([
            lancamento(1, ANA, 2550), lancamento(2, ANA, 1025, "D"),
            lancamento(3, BIA, 1)]))
        self.assertEqual(r.codigo, 0, r.erro)
        self.assertEqual(r.saldos(), {ANA: 11525, BIA: 1})

    def test_ordena_por_data_antes_de_aplicar(self):
        # O débito vem antes no arquivo, mas só cabe depois do crédito.
        r = self.processar(lote([
            lancamento(1, ANA, 15000, "D", "20261220"),
            lancamento(2, ANA, 9000, "C", "20261205")]))
        self.assertEqual(r.codigo, 0)
        self.assertEqual(r.saldos()[ANA], 4000)
        texto = "\n".join(r.linhas("extrato.txt"))
        self.assertLess(texto.index("05/12/2026"), texto.index("20/12/2026"))

    def test_usa_o_limite_ate_o_ultimo_centavo(self):
        r = self.processar(lote([lancamento(1, BIA, 5000, "D")]))
        self.assertEqual(r.codigo, 0)
        self.assertEqual(r.saldos()[BIA], -5000)

    def test_recusa_debito_um_centavo_acima_do_limite(self):
        r = self.processar(lote([lancamento(1, BIA, 5001, "D")]))
        self.assertEqual(r.recusas(), [(2, "R12")])
        self.assertEqual(r.saldos()[BIA], 0)

    def test_saldo_anterior_negativo(self):
        r = self.processar(lote([lancamento(1, ANA, 300)]),
                           [conta(ANA, -1000, 2000)])
        self.assertEqual(r.saldos(), {ANA: -700})

    def test_conta_sem_movimento_aparece_no_extrato(self):
        r = self.processar(lote([]))
        self.assertEqual(r.codigo, 0)
        texto = "\n".join(r.linhas("extrato.txt"))
        self.assertEqual(texto.count("SEM MOVIMENTO NO PERIODO"), 2)

    def test_recusa_credito_que_estoura_o_campo(self):
        r = self.processar(lote([lancamento(1, ANA, 1)]),
                           [conta(ANA, 9999999999999)])
        self.assertEqual(r.recusas(), [(2, "R13")])
        self.assertEqual(r.saldos()[ANA], 9999999999999)

    def test_saldos_servem_de_cadastro_para_o_lote_seguinte(self):
        r = self.processar(lote([lancamento(1, BIA, 4000, "D")]))
        proximo = rodar(r.pasta / "saldos.txt", self.pasta / "lote.txt",
                        self.pasta / "seguinte")
        self.assertEqual(proximo.recusas(), [(2, "R12")])
        self.assertEqual(proximo.saldos()[BIA], -4000)


class Recusas(Caso):
    def test_um_registro_ruim_de_cada_tipo(self):
        ok = lancamento(1, ANA, 100)
        errado = ANA[:5] + str((int(ANA[5]) + 1) % 10)
        casos = [
            ("R01", "5" + lancamento(2, ANA, 100)[1:]),
            ("R01", lancamento(2, ANA, 100) + "X"),
            ("R01", ""),
            ("R02", lancamento("00A002", ANA, 100)),
            ("R02", lancamento(0, ANA, 100)),
            ("R03", ok),
            ("R04", lancamento(2, "10A019", 100)),
            ("R05", lancamento(2, errado, 100)),
            ("R06", lancamento(2, com_digito(30003), 100)),
            ("R07", lancamento(2, ANA, 100, data="20261232")),
            ("R07", lancamento(2, ANA, 100, data="2026120 ")),
            ("R08", lancamento(2, ANA, 100, data="20261130")),
            ("R08", lancamento(2, ANA, 100, data="20270101")),
            ("R09", lancamento(2, ANA, 100, "X")),
            ("R10", lancamento(2, ANA, 0)),
            ("R10", lancamento(2, ANA, "00000001,0000")),
            ("R11", lancamento(2, ANA, 100, historico="")),
        ]
        r = self.processar(lote([ok] + [linha for _, linha in casos]))
        self.assertEqual(r.codigo, 4, r.erro)
        esperado = [(n, codigo) for n, (codigo, _) in enumerate(casos, 3)]
        self.assertEqual(r.recusas(), esperado)
        self.assertEqual(r.saldos()[ANA], 10100)

    def test_nsu_recusado_pode_ser_reenviado_corrigido(self):
        r = self.processar(lote([
            lancamento(7, ANA, 100, "X"), lancamento(7, ANA, 100)]))
        self.assertEqual(r.recusas(), [(2, "R09")])
        self.assertEqual(r.saldos()[ANA], 10100)

    def test_29_de_fevereiro_so_em_ano_bissexto(self):
        for ano, recusas in (("2028", []), ("2027", [(2, "R07")])):
            with self.subTest(ano=ano):
                r = self.processar(lote(
                    [lancamento(1, ANA, 1, data=ano + "0229")],
                    ano + "0201", ano + "0301"))
                self.assertEqual(r.recusas(), recusas)

    def test_caractere_de_controle_recusa_so_a_linha(self):
        r = self.processar(lote([
            lancamento(1, ANA, 100, historico="COM\x01CONTROLE\t"),
            lancamento(2, ANA, 100)]))
        self.assertEqual(r.codigo, 4, r.erro)
        self.assertEqual(r.recusas(), [(2, "R01")])
        self.assertEqual(r.saldos()[ANA], 10100)

    def test_linha_muito_longa_e_uma_recusa_so(self):
        r = self.processar(lote([
            lancamento(1, ANA, 100) + "9" * 400, lancamento(2, ANA, 100)]))
        self.assertEqual(r.recusas(), [(2, "R01")])
        self.assertEqual(r.saldos()[ANA], 10100)


class LoteInterrompido(Caso):
    def test_problemas_no_arquivo_de_lancamentos(self):
        bom = [lancamento(1, ANA, 100)]
        casos = {
            "Cabecalho ausente": bom,
            "Periodo invalido": lote(bom, "20261231", "20261201"),
            "Falta o rodape": lote(bom)[:-1],
            "quantidade do rodape": lote(bom, quantidade=2),
            "soma do rodape": lote(bom, total=99),
            "depois do rodape": lote(bom) + bom,
        }
        for trecho, linhas in casos.items():
            with self.subTest(trecho):
                self.conferir_interrompido(self.processar(linhas), trecho)

    def test_problemas_no_cadastro(self):
        casos = {
            "fora de ordem": [conta(BIA), conta(ANA)],
            "repetida": [conta(ANA), conta(ANA)],
            "linha invalida": [conta(ANA).replace("+", "*")],
        }
        for trecho, contas in casos.items():
            with self.subTest(trecho):
                self.conferir_interrompido(
                    self.processar(lote([]), contas), trecho)

    def test_apaga_as_saidas_do_lote_anterior(self):
        bom = lote([lancamento(1, ANA, 100)])
        self.assertEqual(self.processar(bom).codigo, 0)
        self.conferir_interrompido(self.processar(bom[:-1]), "Falta o rodape")

    def test_arquivo_que_nao_existe(self):
        r = rodar(self.pasta / "nada.txt", self.pasta / "nada.txt",
                  self.pasta / "saida")
        self.conferir_interrompido(r, "Nao abri o cadastro")

    def test_nao_apaga_cadastro_que_esta_na_pasta_de_saida(self):
        self.processar(lote([]))
        saldos = self.pasta / "saida" / "saldos.txt"
        antes = saldos.read_bytes()
        r = rodar(f"{self.pasta / 'saida'}/saldos.txt",
                  self.pasta / "lote.txt", self.pasta / "saida")
        self.assertEqual(r.codigo, 16)
        self.assertEqual(saldos.read_bytes(), antes)


class ArquivosInteiros(Caso):
    def test_aceita_fim_de_linha_do_windows(self):
        r = self.processar(lote([lancamento(1, ANA, 100)]), fim_de_linha="\r\n")
        self.assertEqual(r.codigo, 0, r.erro)
        self.assertEqual(r.saldos()[ANA], 10100)

    def test_exemplo_do_projeto(self):
        dados = RAIZ / "dados"
        r = rodar(dados / "contas.txt", dados / "lancamentos.txt",
                  self.pasta / "saida")
        self.assertEqual(r.codigo, 4, r.erro)
        self.assertEqual(sorted({c for _, c in r.recusas()}),
                         [f"R{n:02d}" for n in range(1, 13)])

    def test_vinte_mil_lancamentos_batem_com_calculo_em_python(self):
        sorteio = random.Random(2026)
        numeros = [com_digito(n) for n in range(100, 400)]
        saldos = {n: sorteio.randint(-50000, 500000) for n in numeros}
        limites = {n: 50000 for n in numeros}
        cadastro = [conta(n, saldos[n], limites[n]) for n in numeros]
        movimentos = [
            (sorteio.choice(numeros), f"202612{sorteio.randint(1, 31):02d}", nsu,
             sorteio.choice("CDD"), sorteio.randint(1, 90000))
            for nsu in sorteio.sample(range(1, 1000000), 20000)
        ]
        linhas = [lancamento(nsu, n, valor, natureza, data)
                  for n, data, nsu, natureza, valor in movimentos]
        recusados = 0
        for n, _, _, natureza, valor in sorted(movimentos):
            if natureza == "C":
                saldos[n] += valor
            elif valor <= saldos[n] + limites[n]:
                saldos[n] -= valor
            else:
                recusados += 1
        r = self.processar(lote(linhas), cadastro)
        self.assertGreater(recusados, 0)
        self.assertEqual(len(r.recusas()), recusados)
        self.assertEqual(r.saldos(), saldos)


if __name__ == "__main__":
    unittest.main()
