      *> ---------------------------------------------------------------
      *> VALIDA: confere os campos de um lancamento.
      *> Devolve zero se estiver tudo certo ou o codigo do primeiro
      *> problema (textos em MOTIVOS.cpy). Nao le arquivos.
      *> ---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. VALIDA.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-NUMERO              PIC 9(05).
       01  WS-ALGARISMOS REDEFINES WS-NUMERO.
           05 WS-ALGARISMO        PIC 9(01) OCCURS 5 TIMES.
       01  WS-POSICAO             PIC 9(02) COMP-5.
       01  WS-SOMA                PIC 9(04) COMP-5.
       01  WS-DIGITO              PIC 9(02) COMP-5.

       LINKAGE SECTION.
           COPY REGLANC REPLACING ==:P:== BY ==LK==.
       01  LK-PERIODO-INICIO      PIC 9(08).
       01  LK-PERIODO-FIM         PIC 9(08).
       01  LK-MOTIVO              PIC 9(02).

       PROCEDURE DIVISION USING LK-REGISTRO LK-PERIODO-INICIO
                                LK-PERIODO-FIM LK-MOTIVO.
       CONFERIR.
           MOVE ZERO TO LK-MOTIVO
           EVALUATE TRUE
               WHEN NOT LK-DETALHE
               WHEN LK-SOBRA NOT = SPACES
                   MOVE 1 TO LK-MOTIVO
               WHEN LK-NSU NOT NUMERIC
               WHEN LK-NSU = ZERO
                   MOVE 2 TO LK-MOTIVO
               WHEN LK-CONTA NOT NUMERIC
                   MOVE 4 TO LK-MOTIVO
               WHEN OTHER
                   PERFORM CONFERIR-DIGITO
           END-EVALUATE
           IF LK-MOTIVO = ZERO
               PERFORM CONFERIR-MOVIMENTO
           END-IF
           GOBACK.

      *> Modulo 11 com pesos 2 a 6, da direita para a esquerda.
      *> Quando a conta da 10 ou 11, o digito e zero.
       CONFERIR-DIGITO.
           MOVE LK-NUMERO TO WS-NUMERO
           MOVE ZERO TO WS-SOMA
           PERFORM VARYING WS-POSICAO FROM 1 BY 1
                   UNTIL WS-POSICAO > 5
               COMPUTE WS-SOMA = WS-SOMA
                   + WS-ALGARISMO(WS-POSICAO) * (7 - WS-POSICAO)
           END-PERFORM
           COMPUTE WS-DIGITO = 11 - FUNCTION MOD(WS-SOMA, 11)
           IF WS-DIGITO > 9
               MOVE ZERO TO WS-DIGITO
           END-IF
           IF WS-DIGITO NOT = LK-DIGITO
               MOVE 5 TO LK-MOTIVO
           END-IF.

       CONFERIR-MOVIMENTO.
           EVALUATE TRUE
               WHEN LK-DATA NOT NUMERIC
                   MOVE 7 TO LK-MOTIVO
               WHEN FUNCTION TEST-DATE-YYYYMMDD(LK-DATA) NOT = ZERO
                   MOVE 7 TO LK-MOTIVO
               WHEN LK-DATA < LK-PERIODO-INICIO
               WHEN LK-DATA > LK-PERIODO-FIM
                   MOVE 8 TO LK-MOTIVO
               WHEN NOT LK-CREDITO AND NOT LK-DEBITO
                   MOVE 9 TO LK-MOTIVO
               WHEN LK-VALOR NOT NUMERIC
                   MOVE 10 TO LK-MOTIVO
               WHEN LK-VALOR = ZERO
                   MOVE 10 TO LK-MOTIVO
               WHEN LK-HISTORICO = SPACES
                   MOVE 11 TO LK-MOTIVO
           END-EVALUATE.

       END PROGRAM VALIDA.
