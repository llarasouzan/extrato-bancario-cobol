      *> Registro do arquivo de lancamentos. O tipo diz qual e a linha:
      *> 0 = cabecalho, 1 = lancamento, 9 = rodape.
       01  :P:-REGISTRO.
           05 :P:-TIPO            PIC X(01).
              88 :P:-CABECALHO    VALUE "0".
              88 :P:-DETALHE      VALUE "1".
              88 :P:-RODAPE       VALUE "9".
           05 :P:-DADOS           PIC X(119).
           05 :P:-LANCAMENTO      REDEFINES :P:-DADOS.
              10 :P:-NSU          PIC 9(06).
              10 :P:-CONTA.
                 15 :P:-NUMERO    PIC 9(05).
                 15 :P:-DIGITO    PIC 9(01).
              10 :P:-DATA         PIC 9(08).
              10 :P:-NATUREZA     PIC X(01).
                 88 :P:-CREDITO   VALUE "C".
                 88 :P:-DEBITO    VALUE "D".
              10 :P:-VALOR        PIC 9(11)V99.
              10 :P:-HISTORICO    PIC X(30).
              10 :P:-SOBRA        PIC X(55).
           05 :P:-DADOS-CABECALHO REDEFINES :P:-DADOS.
              10 :P:-INICIO       PIC 9(08).
              10 :P:-FIM          PIC 9(08).
              10 FILLER           PIC X(103).
           05 :P:-DADOS-RODAPE    REDEFINES :P:-DADOS.
              10 :P:-QUANTIDADE   PIC 9(06).
              10 :P:-TOTAL        PIC 9(15)V99.
              10 FILLER           PIC X(96).
