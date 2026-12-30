# Extrato bancário em lote

Programa em COBOL que lê um arquivo de lançamentos, recusa os inválidos com o motivo e gera o extrato e o saldo de cada conta. Roda no terminal, de uma vez só, como os processamentos noturnos dos bancos.

![Terminal com o resumo do lote, 16 lançamentos aceitos e 12 recusados, e a lista de recusas com os motivos](capturas/lote.png)

![Terminal com o extrato de duas contas: data, histórico, valor e saldo de cada lançamento](capturas/extrato.png)

Todas as pessoas, contas e valores são inventados. Os textos não têm acento porque cada campo ocupa um número fixo de posições.

## Como funciona

1. Carrega o cadastro de contas na memória.
2. Lê os lançamentos e confere cada um. Os inválidos vão para `recusados.txt`.
3. Ordena os válidos por conta, data e NSU (o número único do lançamento) com o `SORT` do COBOL.
4. Aplica os lançamentos em ordem e recusa o débito que passa do saldo mais o limite.
5. Confere se saldo anterior + créditos - débitos é igual ao saldo final.

O arquivo de lançamentos termina com um rodapé que diz quantos registros foram enviados e a soma dos valores. Se não bater, ou se o rodapé faltar, o arquivo pode ter chegado cortado: o lote para e as saídas são apagadas.

### Motivos de recusa

| Código | Motivo |
| --- | --- |
| R01 | linha fora do layout |
| R02, R03 | NSU inválido ou repetido |
| R04, R05, R06 | conta inválida, com dígito errado ou não cadastrada |
| R07, R08 | data inválida ou fora do período |
| R09 | natureza diferente de C (crédito) ou D (débito) |
| R10 | valor inválido ou zerado |
| R11 | histórico em branco |
| R12 | saldo e limite insuficientes |
| R13 | saldo não cabe no campo |

O dígito da conta usa módulo 11 com pesos de 2 a 6. É uma regra escolhida para este projeto: cada banco tem a sua.

### Código de retorno

Permite que outro programa saiba o que aconteceu sem ler a tela.

| Código | Significado |
| --- | --- |
| 0 | tudo certo |
| 4 | terminou, mas recusou lançamentos |
| 16 | lote interrompido, sem arquivos de saída |

## Arquivos

| Arquivo | O que é |
| --- | --- |
| `dados/contas.txt` | cadastro, em ordem crescente de conta |
| `dados/lancamentos.txt` | cabeçalho com o período, lançamentos e rodapé |
| `saida/extrato.txt` | extrato de todas as contas |
| `saida/recusados.txt` | linhas recusadas e o motivo |
| `saida/saldos.txt` | saldos finais, no mesmo formato do cadastro |

As posições de cada campo estão em [`copybooks/REGCONTA.cpy`](copybooks/REGCONTA.cpy) e [`copybooks/REGLANC.cpy`](copybooks/REGLANC.cpy). Os valores ficam sem vírgula: `0000000420000` é R$ 4.200,00.

## Tecnologias

- COBOL, com o compilador GnuCOBOL 3.2
- Python só nos testes, sem bibliotecas extras

## Como rodar

No Windows, instale o [MSYS2](https://www.msys2.org/) na pasta padrão e depois o GnuCOBOL:

```powershell
C:\msys64\usr\bin\bash.exe -lc "pacman -Sy --needed --noconfirm mingw-w64-ucrt-x86_64-gnucobol"
```

Na pasta do projeto:

```powershell
.\compilar.cmd
.\rodar.cmd
```

O exemplo termina com código 4, porque traz 12 lançamentos errados de propósito. Para usar outros arquivos:

```powershell
.\rodar.cmd dados\contas.txt dados\lancamentos.txt outra-saida
```

O projeto foi testado apenas no Windows.

## Como testar

Precisa do Python 3.

```powershell
.\testar.cmd
```

São 21 testes, que montam arquivos, rodam o programa compilado e conferem as saídas. Um deles processa 20 mil lançamentos sorteados e compara todos os saldos com um cálculo separado, feito em Python.

## Próximos passos

- Guardar as contas em arquivo indexado, para não depender da memória
- Gerar um extrato por conta em arquivos separados
- Aceitar estorno ligado ao lançamento original
