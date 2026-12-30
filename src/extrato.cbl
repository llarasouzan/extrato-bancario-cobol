      *> ---------------------------------------------------------------
      *> EXTRATO: processa um lote de lancamentos bancarios.
      *>
      *> Uso: extrato [contas] [lancamentos] [pasta de saida]
      *>
      *> Codigo de retorno: 0  = tudo certo
      *>                    4  = terminou, mas recusou lancamentos
      *>                    16 = lote interrompido, nenhuma saida valida
      *> ---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. EXTRATO.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           DECIMAL-POINT IS COMMA.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CONTAS       ASSIGN TO DYNAMIC WS-ARQ-CONTAS
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-STATUS.
           SELECT LANCAMENTOS  ASSIGN TO DYNAMIC WS-ARQ-LANCAMENTOS
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-STATUS.
           SELECT RELATORIO    ASSIGN TO DYNAMIC WS-ARQ-EXTRATO
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-STATUS.
           SELECT RECUSADOS    ASSIGN TO DYNAMIC WS-ARQ-RECUSADOS
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-STATUS.
           SELECT SALDOS       ASSIGN TO DYNAMIC WS-ARQ-SALDOS
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-STATUS.
           SELECT ORDENACAO    ASSIGN TO "ORDENA".

       DATA DIVISION.
       FILE SECTION.
       FD  CONTAS.
       01  ENT-REGISTRO.
           COPY REGCONTA REPLACING ==:P:== BY ==ENT==.
           05 ENT-SOBRA           PIC X(53).

       FD  LANCAMENTOS.
           COPY REGLANC REPLACING ==:P:== BY ==LAN==.

       FD  RELATORIO.
       01  REL-LINHA              PIC X(90).

       FD  RECUSADOS.
       01  REC-LINHA              PIC X(120).

       FD  SALDOS.
       01  SAI-REGISTRO.
           COPY REGCONTA REPLACING ==:P:== BY ==SAI==.

       SD  ORDENACAO.
       01  ORD-REGISTRO.
           05 ORD-CONTA           PIC X(06).
           05 ORD-DATA            PIC 9(08).
           05 ORD-NSU             PIC 9(06).
           05 ORD-LINHA           PIC 9(07).
           05 ORD-ORIGINAL        PIC X(120).

       WORKING-STORAGE SECTION.
       01  WS-ARQUIVOS.
           05 WS-ARQ-CONTAS       PIC X(250) VALUE "dados/contas.txt".
           05 WS-ARQ-LANCAMENTOS  PIC X(250)
                                  VALUE "dados/lancamentos.txt".
           05 WS-PASTA            PIC X(200) VALUE "saida".
           05 WS-ARQ-EXTRATO      PIC X(250).
           05 WS-ARQ-RECUSADOS    PIC X(250).
           05 WS-ARQ-SALDOS       PIC X(250).
       01  WS-STATUS              PIC X(02).
           88 STATUS-LIDO         VALUE "00" "04" "06".
           88 STATUS-CARACTER     VALUE "09" "34" "71".
           88 STATUS-CORTADO      VALUE "06".
           88 STATUS-FIM          VALUE "10".
       01  WS-ERRO                PIC X(100).

       01  WS-SITUACAO.
           05 FILLER              PIC X VALUE "N".
              88 SAIDAS-DEFINIDAS VALUE "S".
           05 FILLER              PIC X VALUE "N".
              88 RODAPE-LIDO      VALUE "S".
           05 FILLER              PIC X VALUE "N".
              88 FIM-ORDENACAO    VALUE "S".
           05 FILLER              PIC X VALUE "N".
              88 LINHA-ILEGIVEL   VALUE "S" FALSE "N".

       01  WS-PERIODO.
           05 WS-INICIO           PIC 9(08).
           05 WS-FIM              PIC 9(08).

      *> Lancamento que esta sendo aplicado na conta.
           COPY REGLANC REPLACING ==:P:== BY ==MOV==.
       01  WS-MOTIVO              PIC 9(02).
       01  WS-LINHA               PIC 9(07) VALUE ZERO.
       01  WS-LINHA-RECUSADA      PIC 9(07).
       01  WS-POSICAO             PIC 9(04) COMP-5.

      *> Uma posicao por NSU possivel: achar repetido nao exige busca.
       01  WS-NSUS.
           05 WS-NSU-USADO        PIC X OCCURS 999999 TIMES.

       01  WS-QTD-CONTAS          PIC 9(05) COMP-5 VALUE ZERO.
       01  WS-MAX-CONTAS          PIC 9(05) COMP-5 VALUE 5000.
       01  WS-TABELA-CONTAS.
           03 CTA-ITEM OCCURS 1 TO 5000 TIMES
                       DEPENDING ON WS-QTD-CONTAS
                       ASCENDING KEY IS CTA-CONTA
                       INDEXED BY IX-CONTA.
           COPY REGCONTA REPLACING ==:P:== BY ==CTA==.

       01  WS-CONTA-ATUAL.
           05 WS-SALDO            PIC S9(11)V99.
           05 WS-SALDO-NOVO       PIC S9(11)V99.
           05 WS-DISPONIVEL       PIC S9(13)V99.
           05 WS-CREDITOS         PIC S9(15)V99.
           05 WS-DEBITOS          PIC S9(15)V99.
           05 WS-QTD-MOVIMENTOS   PIC 9(07).

       01  WS-LOTE.
           05 WS-QTD-LIDOS        PIC 9(07) VALUE ZERO.
           05 WS-QTD-ACEITOS      PIC 9(07) VALUE ZERO.
           05 WS-QTD-RECUSADOS    PIC 9(07) VALUE ZERO.
           05 WS-VALOR-LIDO       PIC 9(15)V99 VALUE ZERO.
           05 WS-TOTAL-ANTERIOR   PIC S9(15)V99 VALUE ZERO.
           05 WS-TOTAL-CREDITOS   PIC S9(15)V99 VALUE ZERO.
           05 WS-TOTAL-DEBITOS    PIC S9(15)V99 VALUE ZERO.
           05 WS-TOTAL-FINAL      PIC S9(15)V99 VALUE ZERO.
           05 WS-PROVA            PIC S9(15)V99 VALUE ZERO.

           COPY MOTIVOS.

       01  WS-DATA-ENTRADA        PIC 9(08).
       01  WS-DATA-PARTES REDEFINES WS-DATA-ENTRADA.
           05 WS-ANO              PIC 9(04).
           05 WS-MES              PIC 9(02).
           05 WS-DIA              PIC 9(02).
       01  WS-DATA-ESCRITA.
           05 WS-DIA-ESCRITO      PIC 9(02).
           05 FILLER              PIC X VALUE "/".
           05 WS-MES-ESCRITO      PIC 9(02).
           05 FILLER              PIC X VALUE "/".
           05 WS-ANO-ESCRITO      PIC 9(04).

       01  LIN-SEPARADOR          PIC X(90) VALUE ALL "=".
       01  LIN-TITULO.
           05 FILLER              PIC X(54)
                                  VALUE "EXTRATO DE CONTA CORRENTE".
           05 FILLER              PIC X(13) VALUE "PERIODO".
           05 TIT-INICIO          PIC X(10).
           05 FILLER              PIC X(03) VALUE " A ".
           05 TIT-FIM             PIC X(10).
       01  LIN-CONTA.
           05 FILLER              PIC X(08) VALUE "AGENCIA ".
           05 LC-AGENCIA          PIC X(04).
           05 FILLER              PIC X(09) VALUE "   CONTA ".
           05 LC-NUMERO           PIC X(05).
           05 FILLER              PIC X VALUE "-".
           05 LC-DIGITO           PIC X.
           05 FILLER              PIC X(03) VALUE SPACES.
           05 LC-TITULAR          PIC X(30).
       01  LIN-COLUNAS.
           05 FILLER              PIC X(12) VALUE "DATA".
           05 FILLER              PIC X(08) VALUE "NSU".
           05 FILLER              PIC X(44) VALUE "HISTORICO".
           05 FILLER              PIC X(20) VALUE "VALOR".
           05 FILLER              PIC X(06) VALUE "SALDO".
       01  LIN-MOVIMENTO.
           05 LM-DATA             PIC X(10).
           05 FILLER              PIC X(02) VALUE SPACES.
           05 LM-NSU              PIC X(06).
           05 FILLER              PIC X(02) VALUE SPACES.
           05 LM-HISTORICO        PIC X(30).
           05 FILLER              PIC X(02) VALUE SPACES.
           05 LM-VALOR            PIC ZZ.ZZZ.ZZZ.ZZ9,99-.
           05 FILLER              PIC X(02) VALUE SPACES.
           05 LM-SALDO            PIC ZZ.ZZZ.ZZZ.ZZ9,99-.
       01  LIN-VALOR.
           05 LV-TEXTO            PIC X(66).
           05 LV-VALOR            PIC ZZZ.ZZZ.ZZZ.ZZZ.ZZ9,99-.
       01  LIN-RECUSA.
           05 LR-LINHA            PIC Z(06)9.
           05 FILLER              PIC X(02) VALUE SPACES.
           05 FILLER              PIC X VALUE "R".
           05 LR-CODIGO           PIC 9(02).
           05 FILLER              PIC X(02) VALUE SPACES.
           05 LR-MOTIVO           PIC X(34).
           05 FILLER              PIC X(02) VALUE SPACES.
           05 LR-ORIGINAL         PIC X(65).
       01  WS-QTD-ESCRITA         PIC Z(06)9.
       01  WS-VALOR-ESCRITO       PIC ZZZ.ZZZ.ZZZ.ZZZ.ZZ9,99-.

       PROCEDURE DIVISION.
       PRINCIPAL.
           PERFORM DEFINIR-ARQUIVOS
           PERFORM CARREGAR-CONTAS
           PERFORM ABRIR-SAIDAS
           SORT ORDENACAO
               ON ASCENDING KEY ORD-CONTA ORD-DATA ORD-NSU
               INPUT PROCEDURE IS LER-LANCAMENTOS
               OUTPUT PROCEDURE IS EMITIR-EXTRATOS
           IF SORT-RETURN NOT = ZERO
               MOVE "A ordenacao dos lancamentos falhou." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           PERFORM CONFERIR-LOTE
           PERFORM MOSTRAR-RESUMO
           CLOSE RELATORIO RECUSADOS SALDOS
           IF WS-QTD-RECUSADOS > ZERO
               MOVE 4 TO RETURN-CODE
           END-IF
           STOP RUN.

      *> ------------------------- preparacao --------------------------
       DEFINIR-ARQUIVOS.
           ACCEPT WS-ARQ-CONTAS FROM ARGUMENT-VALUE
               ON EXCEPTION CONTINUE
           END-ACCEPT
           ACCEPT WS-ARQ-LANCAMENTOS FROM ARGUMENT-VALUE
               ON EXCEPTION CONTINUE
           END-ACCEPT
           ACCEPT WS-PASTA FROM ARGUMENT-VALUE
               ON EXCEPTION CONTINUE
           END-ACCEPT
           STRING FUNCTION TRIM(WS-PASTA) "/extrato.txt"
               DELIMITED BY SIZE INTO WS-ARQ-EXTRATO
           STRING FUNCTION TRIM(WS-PASTA) "/recusados.txt"
               DELIMITED BY SIZE INTO WS-ARQ-RECUSADOS
           STRING FUNCTION TRIM(WS-PASTA) "/saldos.txt"
               DELIMITED BY SIZE INTO WS-ARQ-SALDOS
      *> Sem isto, usar os saldos de um lote como cadastro do seguinte,
      *> na mesma pasta, apagaria o proprio arquivo de entrada.
           IF WS-ARQ-CONTAS = WS-ARQ-SALDOS
               MOVE "O cadastro de contas esta na pasta de saida."
                   TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           SET SAIDAS-DEFINIDAS TO TRUE.

       CARREGAR-CONTAS.
           OPEN INPUT CONTAS
           IF WS-STATUS NOT = "00"
               STRING "Nao abri o cadastro de contas: "
                   FUNCTION TRIM(WS-ARQ-CONTAS)
                   DELIMITED BY SIZE INTO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           PERFORM LER-CONTA
           PERFORM UNTIL STATUS-FIM
               PERFORM GUARDAR-CONTA
               PERFORM LER-CONTA
           END-PERFORM
           CLOSE CONTAS
           IF WS-QTD-CONTAS = ZERO
               MOVE "O cadastro de contas esta vazio." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF.

       LER-CONTA.
           READ CONTAS
               AT END CONTINUE
           END-READ
           IF NOT STATUS-LIDO AND NOT STATUS-FIM
               MOVE "Erro ao ler o cadastro de contas." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF.

      *> A ordem crescente e exigida pela busca binaria (SEARCH ALL) e
      *> pela emissao, que percorre contas e lancamentos juntos.
       GUARDAR-CONTA.
           IF ENT-CONTA NOT NUMERIC OR ENT-SALDO NOT NUMERIC
              OR ENT-LIMITE NOT NUMERIC OR ENT-SOBRA NOT = SPACES
              OR (ENT-SINAL NOT = "+" AND ENT-SINAL NOT = "-")
               STRING "Cadastro de contas com linha invalida: "
                   ENT-REGISTRO(1:50) DELIMITED BY SIZE INTO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           IF WS-QTD-CONTAS = WS-MAX-CONTAS
               MOVE "O cadastro passou de 5000 contas." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           IF WS-QTD-CONTAS > ZERO
               IF ENT-CONTA NOT > CTA-CONTA(WS-QTD-CONTAS)
                   STRING "Conta repetida ou fora de ordem: " ENT-CONTA
                       DELIMITED BY SIZE INTO WS-ERRO
                   PERFORM INTERROMPER
               END-IF
           END-IF
           ADD 1 TO WS-QTD-CONTAS
           MOVE ENT-REGISTRO TO CTA-ITEM(WS-QTD-CONTAS).

       ABRIR-SAIDAS.
           CALL "CBL_CREATE_DIR" USING WS-PASTA
           OPEN OUTPUT RELATORIO
           PERFORM CONFERIR-GRAVACAO
           OPEN OUTPUT RECUSADOS
           PERFORM CONFERIR-GRAVACAO
           OPEN OUTPUT SALDOS
           PERFORM CONFERIR-GRAVACAO
           MOVE "  LINHA  COD  MOTIVO" TO REC-LINHA
           MOVE "REGISTRO ORIGINAL" TO REC-LINHA(51:17)
           WRITE REC-LINHA
           PERFORM CONFERIR-GRAVACAO.

      *> ------------------ entrada do SORT: validacao -----------------
       LER-LANCAMENTOS.
           OPEN INPUT LANCAMENTOS
           IF WS-STATUS NOT = "00"
               STRING "Nao abri o arquivo de lancamentos: "
                   FUNCTION TRIM(WS-ARQ-LANCAMENTOS)
                   DELIMITED BY SIZE INTO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           MOVE ALL "N" TO WS-NSUS
           PERFORM LER-LINHA
           PERFORM TRATAR-CABECALHO
           PERFORM LER-LINHA
           PERFORM UNTIL STATUS-FIM
               PERFORM TRATAR-LINHA
               PERFORM LER-LINHA
           END-PERFORM
           CLOSE LANCAMENTOS
           IF NOT RODAPE-LIDO
               MOVE "Falta o rodape: o arquivo pode estar cortado."
                   TO WS-ERRO
               PERFORM INTERROMPER
           END-IF.

       LER-LINHA.
           SET LINHA-ILEGIVEL TO FALSE
           PERFORM LER-TRECHO
           IF STATUS-CARACTER
               SET LINHA-ILEGIVEL TO TRUE
           END-IF
           IF STATUS-CORTADO
               PERFORM DESCARTAR-RESTO
           END-IF
           ADD 1 TO WS-LINHA.

      *> Uma linha maior que o registro chega em varios trechos. Fica
      *> so o primeiro, para ela contar como um registro recusado.
       DESCARTAR-RESTO.
           SET LINHA-ILEGIVEL TO TRUE
           MOVE LAN-REGISTRO TO MOV-REGISTRO
           PERFORM UNTIL NOT STATUS-CORTADO
               PERFORM LER-TRECHO
           END-PERFORM
           MOVE MOV-REGISTRO TO LAN-REGISTRO
           MOVE "00" TO WS-STATUS.

       LER-TRECHO.
           READ LANCAMENTOS
               AT END CONTINUE
           END-READ
           IF NOT STATUS-LIDO AND NOT STATUS-CARACTER
              AND NOT STATUS-FIM
               MOVE "Erro ao ler o arquivo de lancamentos." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF.

       TRATAR-CABECALHO.
           IF STATUS-FIM OR NOT LAN-CABECALHO
              OR LAN-INICIO NOT NUMERIC OR LAN-FIM NOT NUMERIC
               MOVE "Cabecalho ausente ou invalido." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           IF FUNCTION TEST-DATE-YYYYMMDD(LAN-INICIO) NOT = ZERO
              OR FUNCTION TEST-DATE-YYYYMMDD(LAN-FIM) NOT = ZERO
              OR LAN-INICIO > LAN-FIM
               MOVE "Periodo invalido no cabecalho." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           MOVE LAN-INICIO TO WS-INICIO
           MOVE LAN-FIM TO WS-FIM.

       TRATAR-LINHA.
           EVALUATE TRUE
               WHEN RODAPE-LIDO AND LAN-REGISTRO = SPACES
                   CONTINUE
               WHEN RODAPE-LIDO
                   MOVE "Ha registros depois do rodape." TO WS-ERRO
                   PERFORM INTERROMPER
               WHEN LAN-RODAPE
                   PERFORM TRATAR-RODAPE
               WHEN OTHER
                   PERFORM TRATAR-LANCAMENTO
           END-EVALUATE.

      *> O rodape traz a quantidade e a soma que o remetente enviou.
      *> Se nao baterem, o arquivo chegou incompleto ou alterado.
       TRATAR-RODAPE.
           IF LAN-QUANTIDADE NOT NUMERIC OR LAN-TOTAL NOT NUMERIC
               MOVE "Rodape invalido." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           IF LAN-QUANTIDADE NOT = WS-QTD-LIDOS
               MOVE "A quantidade do rodape nao bate com o arquivo."
                   TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           IF LAN-TOTAL NOT = WS-VALOR-LIDO
               MOVE "A soma do rodape nao bate com o arquivo."
                   TO WS-ERRO
               PERFORM INTERROMPER
           END-IF
           SET RODAPE-LIDO TO TRUE.

       TRATAR-LANCAMENTO.
           ADD 1 TO WS-QTD-LIDOS
           IF LAN-VALOR NUMERIC
               ADD LAN-VALOR TO WS-VALOR-LIDO
           END-IF
           IF LINHA-ILEGIVEL
               MOVE 1 TO WS-MOTIVO
           ELSE
               CALL "VALIDA" USING LAN-REGISTRO WS-INICIO WS-FIM
                                   WS-MOTIVO
           END-IF
           IF WS-MOTIVO = ZERO
               PERFORM CONFERIR-CADASTRO
           END-IF
           IF WS-MOTIVO = ZERO
               MOVE "S" TO WS-NSU-USADO(LAN-NSU)
               MOVE LAN-CONTA TO ORD-CONTA
               MOVE LAN-DATA TO ORD-DATA
               MOVE LAN-NSU TO ORD-NSU
               MOVE WS-LINHA TO ORD-LINHA
               MOVE LAN-REGISTRO TO ORD-ORIGINAL
               RELEASE ORD-REGISTRO
           ELSE
               MOVE LAN-REGISTRO TO MOV-REGISTRO
               MOVE WS-LINHA TO WS-LINHA-RECUSADA
               PERFORM RECUSAR
           END-IF.

       CONFERIR-CADASTRO.
           IF WS-NSU-USADO(LAN-NSU) = "S"
               MOVE 3 TO WS-MOTIVO
           ELSE
               SEARCH ALL CTA-ITEM
                   AT END
                       MOVE 6 TO WS-MOTIVO
                   WHEN CTA-CONTA(IX-CONTA) = LAN-CONTA
                       CONTINUE
               END-SEARCH
           END-IF.

       RECUSAR.
           ADD 1 TO WS-QTD-RECUSADOS
           MOVE WS-LINHA-RECUSADA TO LR-LINHA
           MOVE WS-MOTIVO TO LR-CODIGO
           MOVE MOTIVO-TEXTO(WS-MOTIVO) TO LR-MOTIVO
           MOVE MOV-REGISTRO TO LR-ORIGINAL
      *> Caracteres de controle impediriam a gravacao da linha.
           PERFORM VARYING WS-POSICAO FROM 1 BY 1
                   UNTIL WS-POSICAO > LENGTH OF LR-ORIGINAL
               IF LR-ORIGINAL(WS-POSICAO:1) < SPACE
                   MOVE "?" TO LR-ORIGINAL(WS-POSICAO:1)
               END-IF
           END-PERFORM
           MOVE LIN-RECUSA TO REC-LINHA
           WRITE REC-LINHA
           PERFORM CONFERIR-GRAVACAO.

      *> ------------------- saida do SORT: extratos -------------------
       EMITIR-EXTRATOS.
           PERFORM PEGAR-ORDENADO
           PERFORM VARYING IX-CONTA FROM 1 BY 1
                   UNTIL IX-CONTA > WS-QTD-CONTAS
               PERFORM ABRIR-CONTA
               PERFORM UNTIL FIM-ORDENACAO
                       OR ORD-CONTA NOT = CTA-CONTA(IX-CONTA)
                   PERFORM APLICAR-LANCAMENTO
                   PERFORM PEGAR-ORDENADO
               END-PERFORM
               PERFORM FECHAR-CONTA
           END-PERFORM.

       PEGAR-ORDENADO.
           RETURN ORDENACAO
               AT END SET FIM-ORDENACAO TO TRUE
           END-RETURN.

       ABRIR-CONTA.
           MOVE CTA-SALDO(IX-CONTA) TO WS-SALDO
           IF CTA-SINAL(IX-CONTA) = "-"
               MULTIPLY -1 BY WS-SALDO
           END-IF
           MOVE ZERO TO WS-CREDITOS WS-DEBITOS WS-QTD-MOVIMENTOS
           ADD WS-SALDO TO WS-TOTAL-ANTERIOR
           MOVE LIN-SEPARADOR TO REL-LINHA
           PERFORM IMPRIMIR
           MOVE WS-INICIO TO WS-DATA-ENTRADA
           PERFORM ESCREVER-DATA
           MOVE WS-DATA-ESCRITA TO TIT-INICIO
           MOVE WS-FIM TO WS-DATA-ENTRADA
           PERFORM ESCREVER-DATA
           MOVE WS-DATA-ESCRITA TO TIT-FIM
           MOVE LIN-TITULO TO REL-LINHA
           PERFORM IMPRIMIR
           MOVE CTA-AGENCIA(IX-CONTA) TO LC-AGENCIA
           MOVE CTA-CONTA(IX-CONTA)(1:5) TO LC-NUMERO
           MOVE CTA-CONTA(IX-CONTA)(6:1) TO LC-DIGITO
           MOVE CTA-TITULAR(IX-CONTA) TO LC-TITULAR
           MOVE LIN-CONTA TO REL-LINHA
           PERFORM IMPRIMIR
           MOVE SPACES TO REL-LINHA
           PERFORM IMPRIMIR
           MOVE LIN-COLUNAS TO REL-LINHA
           PERFORM IMPRIMIR
           MOVE "SALDO ANTERIOR" TO LV-TEXTO
           MOVE WS-SALDO TO LV-VALOR
           PERFORM IMPRIMIR-VALOR.

      *> A falta de saldo so pode ser vista aqui, com os lancamentos em
      *> ordem de data: antes do SORT o saldo do dia nao existe.
       APLICAR-LANCAMENTO.
           MOVE ORD-ORIGINAL TO MOV-REGISTRO
           MOVE ZERO TO WS-MOTIVO
           IF MOV-CREDITO
               ADD WS-SALDO MOV-VALOR GIVING WS-SALDO-NOVO
                   ON SIZE ERROR MOVE 13 TO WS-MOTIVO
               END-ADD
           ELSE
               COMPUTE WS-DISPONIVEL = WS-SALDO + CTA-LIMITE(IX-CONTA)
               IF MOV-VALOR > WS-DISPONIVEL
                   MOVE 12 TO WS-MOTIVO
               ELSE
                   SUBTRACT MOV-VALOR FROM WS-SALDO
                       GIVING WS-SALDO-NOVO
               END-IF
           END-IF
           IF WS-MOTIVO = ZERO
               PERFORM IMPRIMIR-MOVIMENTO
           ELSE
               MOVE ORD-LINHA TO WS-LINHA-RECUSADA
               PERFORM RECUSAR
           END-IF.

       IMPRIMIR-MOVIMENTO.
           MOVE WS-SALDO-NOVO TO WS-SALDO
           ADD 1 TO WS-QTD-MOVIMENTOS WS-QTD-ACEITOS
           MOVE MOV-VALOR TO LM-VALOR
           IF MOV-CREDITO
               ADD MOV-VALOR TO WS-CREDITOS
           ELSE
               ADD MOV-VALOR TO WS-DEBITOS
               MULTIPLY MOV-VALOR BY -1 GIVING LM-VALOR
           END-IF
           MOVE MOV-DATA TO WS-DATA-ENTRADA
           PERFORM ESCREVER-DATA
           MOVE WS-DATA-ESCRITA TO LM-DATA
           MOVE MOV-NSU TO LM-NSU
           MOVE MOV-HISTORICO TO LM-HISTORICO
           MOVE WS-SALDO TO LM-SALDO
           MOVE LIN-MOVIMENTO TO REL-LINHA
           PERFORM IMPRIMIR.

       FECHAR-CONTA.
           IF WS-QTD-MOVIMENTOS = ZERO
               MOVE "SEM MOVIMENTO NO PERIODO" TO REL-LINHA
               PERFORM IMPRIMIR
           END-IF
           MOVE "TOTAL DE CREDITOS" TO LV-TEXTO
           MOVE WS-CREDITOS TO LV-VALOR
           PERFORM IMPRIMIR-VALOR
           MOVE "TOTAL DE DEBITOS" TO LV-TEXTO
           MULTIPLY WS-DEBITOS BY -1 GIVING LV-VALOR
           PERFORM IMPRIMIR-VALOR
           MOVE "SALDO FINAL" TO LV-TEXTO
           MOVE WS-SALDO TO LV-VALOR
           PERFORM IMPRIMIR-VALOR
           MOVE "LIMITE CONTRATADO" TO LV-TEXTO
           MOVE CTA-LIMITE(IX-CONTA) TO LV-VALOR
           PERFORM IMPRIMIR-VALOR
           MOVE SPACES TO REL-LINHA
           PERFORM IMPRIMIR
           ADD WS-CREDITOS TO WS-TOTAL-CREDITOS
           ADD WS-DEBITOS TO WS-TOTAL-DEBITOS
           PERFORM GRAVAR-SALDO.

       GRAVAR-SALDO.
           MOVE CTA-ITEM(IX-CONTA) TO SAI-REGISTRO
           MOVE WS-SALDO TO SAI-SALDO
           IF WS-SALDO < ZERO
               MOVE "-" TO SAI-SINAL
           ELSE
               MOVE "+" TO SAI-SINAL
           END-IF
           ADD WS-SALDO TO WS-TOTAL-FINAL
           WRITE SAI-REGISTRO
           PERFORM CONFERIR-GRAVACAO.

      *> ------------------------- fechamento --------------------------
       CONFERIR-LOTE.
           COMPUTE WS-PROVA = WS-TOTAL-ANTERIOR + WS-TOTAL-CREDITOS
                            - WS-TOTAL-DEBITOS
           IF WS-PROVA NOT = WS-TOTAL-FINAL
              OR WS-QTD-LIDOS NOT = WS-QTD-ACEITOS + WS-QTD-RECUSADOS
               MOVE "O lote nao fecha." TO WS-ERRO
               PERFORM INTERROMPER
           END-IF.

       MOSTRAR-RESUMO.
           DISPLAY "LOTE PROCESSADO"
           MOVE WS-QTD-CONTAS TO WS-QTD-ESCRITA
           DISPLAY "Contas .............. " WS-QTD-ESCRITA
           MOVE WS-QTD-LIDOS TO WS-QTD-ESCRITA
           DISPLAY "Lancamentos lidos ... " WS-QTD-ESCRITA
           MOVE WS-QTD-ACEITOS TO WS-QTD-ESCRITA
           DISPLAY "Aceitos ............. " WS-QTD-ESCRITA
           MOVE WS-QTD-RECUSADOS TO WS-QTD-ESCRITA
           DISPLAY "Recusados ........... " WS-QTD-ESCRITA
           MOVE WS-TOTAL-ANTERIOR TO WS-VALOR-ESCRITO
           DISPLAY "Saldo anterior " WS-VALOR-ESCRITO
           MOVE WS-TOTAL-CREDITOS TO WS-VALOR-ESCRITO
           DISPLAY "Creditos       " WS-VALOR-ESCRITO
           MULTIPLY WS-TOTAL-DEBITOS BY -1 GIVING WS-VALOR-ESCRITO
           DISPLAY "Debitos        " WS-VALOR-ESCRITO
           MOVE WS-TOTAL-FINAL TO WS-VALOR-ESCRITO
           DISPLAY "Saldo final    " WS-VALOR-ESCRITO
           DISPLAY "Arquivos em: " FUNCTION TRIM(WS-PASTA).

      *> --------------------------- apoio -----------------------------
       ESCREVER-DATA.
           MOVE WS-DIA TO WS-DIA-ESCRITO
           MOVE WS-MES TO WS-MES-ESCRITO
           MOVE WS-ANO TO WS-ANO-ESCRITO.

       IMPRIMIR-VALOR.
           MOVE LIN-VALOR TO REL-LINHA
           PERFORM IMPRIMIR.

       IMPRIMIR.
           WRITE REL-LINHA
           PERFORM CONFERIR-GRAVACAO.

       CONFERIR-GRAVACAO.
           IF WS-STATUS(1:1) NOT = "0" OR WS-STATUS = "09"
               STRING "Nao consegui gravar em "
                   FUNCTION TRIM(WS-PASTA) ", status " WS-STATUS
                   DELIMITED BY SIZE INTO WS-ERRO
               PERFORM INTERROMPER
           END-IF.

      *> Apaga as saidas para ninguem usar um extrato pela metade.
       INTERROMPER.
           DISPLAY "LOTE INTERROMPIDO: " FUNCTION TRIM(WS-ERRO)
               UPON SYSERR
           IF SAIDAS-DEFINIDAS
               CLOSE RELATORIO RECUSADOS SALDOS
               CALL "CBL_DELETE_FILE" USING WS-ARQ-EXTRATO
               CALL "CBL_DELETE_FILE" USING WS-ARQ-RECUSADOS
               CALL "CBL_DELETE_FILE" USING WS-ARQ-SALDOS
           END-IF
           MOVE 16 TO RETURN-CODE
           STOP RUN.

       END PROGRAM EXTRATO.
