# Negação inteira no CFG tipado

O CFG tipado representa `-valor` com a operação 15. O lowering aceita operandos
inteiros assinados (`int` e o tipo inteiro assinado preservado no IR), conserva o
tipo do operando e registra o offset do operador. O verificador exige um valor
escalar do mesmo tipo no topo da pilha e sem propriedade de coleção. A emissão
gera a instrução de negação inteira usada pelo formato SnBC.

Esta extensão alcança funções elegíveis ao CFG que têm fluxo de controle.
Demais funções ainda podem seguir os caminhos anteriores de emissão. A fixture
`TypedCfgUnaryNegation.moi` exercita negação em inicialização e atribuição,
os dois ramos de um `if` e retorna 42. `TypedCfgUnaryNegationInvalid.moi` exige
o diagnóstico `MOISL4009` para operando booleano.

Após construir o compilador, execute o gate com o binário do predecessor obtido
da revisão Git fixada para o bootstrap:

```sh
sh scripts/test-typed-cfg-unary-negation.sh \
  build/bootstrap/mois-bootstrap "$MOIL_PREDECESSOR" build/bootstrap/typed-ir-neg-gate
```

O gate compara saída e código de saída na VM Mois, no executor de referência e
no binário nativo aarch64, além de conferir o diagnóstico da fixture inválida.
