# Modelo de objetos da Moi e princípios SOLID

Estudo para a [issue #64](https://github.com/moislang/moil/issues/64) · Revisão `738c4795dd536c09da46633774c8c006fe35fb80` · 23/12/2026

Este levantamento separa comportamento observado e propostas para a especificação. O [ADR-0007](../decisions/ADR-0007-object-model.md) registra restrições históricas para escrever o próprio compilador. A [descrição do subconjunto](../roadmap/subset.md) documenta o que o usuário da linguagem pode esperar hoje. Uma decisão para a v1 precisa dizer como migrar os dois.

## Decisão recomendada

Preservar uma classe concreta com identidade, composição e invariantes próprios. Usar interfaces para as dependências que o cliente pode substituir em execução e traits para capacidades expressas em algoritmos genéricos. Dar à struct uma semântica de dado, com movimento por padrão e cópia apenas quando demonstrada segura. Adiar herança de estado e sobrecarga até que a resolução de cada chamada tenha um único resultado em todos os caminhos.

| Declaração | Papel proposto | Construção, estado e extensão |
| --- | --- | --- |
| `class` | Entidade ou serviço com identidade | Um construtor de instância. Campos privados por padrão numa edição futura. Métodos públicos protegem o estado. Dependências explícitas. Sem classe base implícita. |
| `struct` | Produto de dados com campos nomeados | Mesmas regras com e sem parâmetros de tipo. Inicialização completa e igualdade por campos do mesmo tipo. Começar sem identidade pública nem herança. Admitir métodos e capacidades sob as mesmas regras de acesso. |
| `interface` | Papel nominal definido por quem consome o serviço | Sem estado, construtor ou instanciação direta. Uma classe pode declarar vários papéis. Conversão preserva o receptor. Contratos pequenos permitem substituir o provedor sem recompilar a lógica do cliente quando a ABI permitir. |
| `trait` | Capacidade demonstrada por uma implementação coerente | Sem estado por instância. Aceitar `impl` no pacote do tipo ou da capacidade. Resolver restrições genéricas antes da emissão. Preservar o despacho dinâmico hoje utilizado por traits durante a migração. |

Esses papéis são uma proposta. O compilador já compartilha boa parte do mecanismo de conformidade entre interfaces e traits. Manter esse núcleo comum permite especializar as regras de uso sem duplicar a implementação. Não há motivo para exigir uma interface para cada classe.

## O que a revisão faz

**Base de comparação anterior à migração de genéricos.** O verificador de arquitetura contabilizou 85 módulos na raiz e 84 nativos. A busca incluiu frontend, análise, semântica, emissão, IR, VM, runtime, bibliotecas, exemplos, testes e regras do Makefile. As referências a linhas são da revisão estudada.

### P0 — impedir que um programa inválido chegue à VM

| Caso reduzido | Resultado medido | Correção e critério de aceite |
| --- | --- | --- |
| Método de instância ou estático marcado `private`, chamado por `main` | Ambos retornaram 42. Leitura e escrita externas de campo privado deram `MOISL4023`. | Exigir acesso permitido antes da escolha da rota de emissão. Provar que a chamada interna continua válida e a externa falha em chamada direta, receptor projetado, referência de método e reflexão. |
| Mesmo método privado declarado na classe ou no bloco `impl` | A conformidade declarada na classe falhou com `MOISL4012`. Com `impl`, o despacho retornou 42, tanto para interface quanto para trait. | Registrar modificadores em um único ponto e validar a origem dos membros. Um bloco externo não deve ganhar acesso ao estado privado do tipo apenas por declarar uma implementação. |
| `interface Read { method read(): int }` e `let b = Read()` | O construtor e o literal vazio foram aceitos. `b.read()` terminou com código 70, rotina sem corpo. Mesma falha com trait. | Admitir construção de tipos concretos apenas. Rejeitar também métodos sem corpo em classes comuns, preservando as declarações nativas reconhecidas no runtime. |
| `class Box { var value: int = "oops" }` seguido de `Box()` e soma de 1 ao campo | Compilou, mas a soma terminou com código 70 por operandos incompatíveis. O argumento explícito `Box("oops")` num campo inteiro sem inicializador foi rejeitado com `MOISL4007`. | Tipar o inicializador na declaração, inclusive para classe não instanciada. Verificar campos obrigatórios em toda saída do construtor. Impedir uso prematuro de `this` e acesso a campos ainda sem valor. |
| Atribuir `a` a `b`, alterar `b.value` e ler `a.value` | Tanto em classe como em struct, `let a = Box(1)` retornou 42. Com `let a: Box = Box(1)` ou `let a = Box { value: 1 }`, houve `MOISL5001`. | Resolver o tipo da chamada antes da verificação de movimentos. Fixar a mesma regra para forma nominal, posicional, inferida e anotada. Repetir para fábricas, retornos e tipos aninhados. |

**Onde intervir.** [ScopeParse](../../bootstrap/src/frontend/ScopeParse.moi) registra privacidade no corpo do tipo, mas o bloco `impl` consome modificadores sem fazer o registro equivalente (linhas 253–300 e 459–470). [ObjectIr](../../bootstrap/src/ir/ObjectIr.moi) restringe o método privado na rota de grafo de fluxo de controle (CFG), enquanto [ScopeEmit](../../bootstrap/src/codegen/ScopeEmit.moi) resolve por dono e nome sem impor a mesma barreira no caminho geral. A cobertura dos dois exemplos privados foi `cfg=1` e `stack=1`. Recusar a otimização de uma função deixa aberta a rota de pilha. Só uma rejeição semântica encerra a compilação.

Em [ScopeEmit](../../bootstrap/src/codegen/ScopeEmit.moi), as entradas de construção excluem enum sem exigir classe ou struct, e `scopeEmitCtor` emite o inicializador diretamente. [EmitStmt](../../bootstrap/src/codegen/EmitStmt.moi) emite a instrução 52 para rotina sem corpo. Em [BorrowCheck](../../bootstrap/src/semantic/BorrowCheck.moi), a chamada com nome simples procura uma função e o literal procura a declaração do tipo (linhas 358–392 e 423–438). [Unit](../../bootstrap/src/core/Unit.moi) devolve tipo desconhecido quando não encontra a função. Isso explica por que a anotação muda a informação disponível para o verificador.

### P1 — previsibilidade da declaração e da construção

| Observação | Regra proposta |
| --- | --- |
| Campos `let` de classe e struct aceitaram escrita posterior e retornaram 42. Um `let` local reatribuído deu `MOISL4005`. | Separar vínculo imutável, campo de atribuição única e mutabilidade do objeto referenciado. Permitir uma inicialização do campo em cada caminho do construtor. |
| A classe com `value: int = 42` e `other: int` devolveu 42 por `Box()` e 0 por `Box { other: 1 }`. Foi possível fornecer campo privado por nome e posição sem construtor explícito. | Um único plano de construção para chamada e literal. Aplicar inicializadores uma vez na ordem declarada. Restringir a construção implícita que expõe estado privado. Manter o bloqueio já existente de literal com construtor explícito. |
| Duas declarações do mesmo campo e duas entradas com o mesmo nome no literal foram aceitas. No literal, trocar a ordem trocou o resultado de 42 para 7. | Diagnosticar a segunda ocorrência e indicar a primeira. Distinguir colisões de campos e de métodos. |
| `struct Box` rejeitou método, campo privado e inicializador com `MOISL2001`. A versão `Box<T>` aceitou os três em testes separados e o método retornou 42. | Um parser de membros com políticas por espécie de tipo. Adicionar `<T>` deve alterar a parametrização, sem liberar outra gramática. |
| `override` sem contrato compilou e retornou 42. `class B : A` com `A` concreta deu `MOISL4012`. `public private` e campo `static` foram aceitos. | Reservar `override` até existir método substituível, ou exigir um alvo único. Rejeitar modificadores contraditórios e campo estático sem semântica definida. |
| Duas instâncias distintas da mesma classe com campos iguais compararam iguais. Dois tipos concretos vazios com métodos diferentes, vistos pela mesma interface, também. | Especificar identidade separadamente de igualdade. Propor identidade para classes e igualdade estrutural nominal para structs. Antes de mudar `==`, validar chaves, hash, conjuntos, ciclos e código existente. |

[ParseDecl](../../bootstrap/src/frontend/ParseDecl.moi) escolhe entre `parseStruct` e `scopeParseClass` conforme a presença de parâmetros (linhas 531–534). Ambos os parsers consomem `let` ou `var` sem preservar essa decisão nos dados do campo. [EmitExpr](../../bootstrap/src/codegen/EmitExpr.moi) usa o valor padrão do tipo quando falta um campo no literal. A igualdade profunda percorre os campos na [VM](../../bootstrap/src/vm/VmOps.moi) e no [runtime nativo](../../bootstrap/runtime/Value.moi). A observação de execução refere-se à VM.

### P1 — papéis e resolução de contratos

- **Preservar o que funciona.** `InterfaceDispatch` e `TraitDispatch` retornaram 86. `TypedCfgReferences` e `TypedCfgGenericConstructor` retornaram 42. Método ausente ou assinatura inválida resultou em `MOISL4012`, implementação duplicada em `MOISL4018`, método duplicado em `MOISL4020`, ambiguidade entre limites em `MOISL4022` e implementação por terceiro pacote em `MOISL4032`. Uma única implementação satisfez duas interfaces de assinatura idêntica.
- **Explicitar a diferença entre os papéis.** Tanto `class Box : Read` com trait quanto `impl Read for Box` com interface funcionaram. A implementação por struct falhou. O corpo de método em trait foi aceito, mas não satisfez sozinho a implementação. Decidir se haverá métodos padrão. Até lá, diagnosticar o corpo sem efeito. Para dois requisitos homônimos incompatíveis, exigir adaptador explícito ou rejeitar a ambiguidade, independentemente da ordem de arquivos.
- **Preservar a aplicação genérica.** `class Box<T> : Read` com `Read<int>` no consumo funcionou e `Read<string>` sobre `Box<int>` falhou. `class Box : Read<int>` foi rejeitada no `<`. [TypeContracts](../../bootstrap/src/core/TypeContracts.moi) compara argumentos por posição e [ScopeParse](../../bootstrap/src/frontend/ScopeParse.moi) vincula os parâmetros do dono em ordem. Registrar a aplicação do contrato completa, inclusive tipos fixos, repetidos, reordenados e aninhados.
- **Não perder o tipo no despacho.** A chamada genérica medida usou a pilha. O CFG de [ObjectIr](../../bootstrap/src/ir/ObjectIr.moi) limita contratos a receptores não genéricos e chamadas síncronas com retorno escalar. A [VM](../../bootstrap/src/vm/VmValue.moi) e a [emissão nativa](../../bootstrap/src/backend/native/NativeImage.moi) procuram o nome qualificado do método. Antes de permitir sobrecargas ou especializações conflitantes, definir uma identidade que inclua pacote, tipo e aplicação do contrato. Verificar a mesma seleção na [rota legada](../../bootstrap/src/codegen/LegacyDispatch.moi).

## SOLID aplicado a um caso real

Referência conceitual — Klaus Iglberger, *The SOLID Principles*, Core C++, maio de 2020, PDF fornecido para a análise, pp. 11, 16–24, 57–63, 66–70, 72–87 e 89–103. Os princípios orientam decisões de projeto. Apenas parte delas admite uma verificação mecânica.

A biblioteca [io.stream](../../bootstrap/library/io/stream/) já oferece um bom caso de referência. [MemoryStream](../../bootstrap/library/io/stream/MemoryStream.moi) combina leitura e escrita. [BufferedWriter](../../bootstrap/library/io/stream/BufferedWriter.moi) combina escrita e descarga, recebe um `ByteWriter` no construtor e mantém a fila internamente.

| Princípio | Decisão concreta | Como comprovar |
| --- | --- | --- |
| SRP — responsabilidade única | Manter armazenamento em `RingBuffer<int>`, validação de byte em `Octet` e política de descarga em `BufferedWriter`. | Trocar a política de descarga sem alterar a validação do byte. Revisar dependências por responsabilidade, sem impor limite arbitrário de métodos. |
| OCP — aberto para extensão | Uma nova saída implementa `ByteWriter`. Uma operação de cópia depende de leitor e escritor. | Adicionar um escritor de teste sem editar o cliente ou criar uma seleção por tipo concreto. Para um conjunto fechado de variantes, preferir enum e verificação de exaustividade. |
| LSP — substituição | [ByteWriter](../../bootstrap/library/io/stream/ByteWriter.moi) promete que `false` significa que o byte não foi aceito. | Aplicar a mesma suíte a todos os escritores. Forçar recusa, liberar capacidade e repetir. Verificar ordem e ausência de duplicação, inclusive numa descarga parcial. Assinaturas iguais não provam essa propriedade. |
| ISP — segregação de interfaces | Exigir só `ByteWriter` quando basta gravar, e `Flushable` apenas de quem precisa descarregar. | Um escritor sem leitura nem descarga deve satisfazer o consumidor de escrita. O mesmo valor deve falhar em um consumidor que exige leitura. |
| DIP — inversão de dependência | Definir o contrato no limite da aplicação. Montar o objeto concreto no ponto de entrada e injetá-lo pelo construtor. | Executar o mesmo serviço com um provedor real e um simulado. Testar também o uso do receptor armazenado em campo privado. |

Para LSP, começar com parâmetros e resultado invariantes após substituição dos tipos, mesma modalidade de chamada e nenhum requisito ou efeito adicional. A relação de variância pode ser ampliada depois de especificar mutabilidade e posse. Pré-condições, pós-condições e invariantes observáveis precisam de documentação e testes compartilhados. O compilador pode rejeitar uma assinatura errada, mas não pode concluir apenas pelos tipos que um relógio é monotônico.

### Exemplo verificado de composição

O programa a seguir retornou 42 na VM e não produziu diagnósticos no esquema 4. A leitura segue pelo contrato armazenado no objeto. Trocar o relógio exige mudar apenas a construção. A garantia de escrita única em `let` continua pendente.

```mois
package audit

interface Clock {
    method now(): int
}

class FixedClock : Clock {
    private let instant: int
    public constructor(instant: int) { this.instant = instant }
    public method now(): int { return this.instant }
}

class Timer {
    private let clock: Clock
    public constructor(clock: Clock) { this.clock = clock }
    public method elapsed(start: int): int {
        return this.clock.now() - start
    }
}

func main(): int {
    let timer = Timer(FixedClock(50))
    return timer.elapsed(8)
}
```

## Ordem de implementação sugerida

1. **Validar cada declaração uma vez.** [#64](https://github.com/moislang/moil/issues/64), [#162](https://github.com/moislang/moil/issues/162) e [#28](https://github.com/moislang/moil/issues/28). Guardar espécie, dono, visibilidade, mutabilidade, modificadores e origem de cada membro. Resolver receptores e verificar a permissão antes da emissão. Priorizar acesso privado, contratos não instanciáveis, corpos ausentes e tipos dos inicializadores. Fazer os casos negativos falharem com código, arquivo e intervalo precisos, sem gerar imagem.
2. **Resolver construção e posse em conjunto.** [#91](https://github.com/moislang/moil/issues/91). Compartilhar o resultado de resolução entre verificação de movimento, tipo inferido, análise do editor e geração de código. Cobrir construtor parcial, campos obrigatórios, cópia de valores com referências e empréstimo por chamada. Não mudar implicitamente o significado das structs mutáveis usadas no bootstrap. Migrar as que representam contexto compartilhado para classe ou empréstimo explícito antes de introduzir cópia por valor.
3. **Unificar a resolução de métodos.** [#60](https://github.com/moislang/moil/issues/60), [#61](https://github.com/moislang/moil/issues/61), [#62](https://github.com/moislang/moil/issues/62) e [#98](https://github.com/moislang/moil/issues/98). Produzir um resultado com dono, receptor, assinatura instanciada, visibilidade, origem da implementação e modo de despacho. Consumir esse resultado no CFG, na pilha, na reflexão e no editor. Repetir com arquivos em ordem inversa, dois papéis com o mesmo nome de método, classes homônimas de pacotes diferentes e argumentos genéricos aninhados.
4. **Manter limites de responsabilidade no compilador.** [CompilerState](../../bootstrap/src/core/Unit.moi) reúne 132 campos `public var` no trecho da revisão examinada. Extrair primeiro a tabela de membros e as consultas de tipos. Os três módulos de [semântica](../../bootstrap/src/semantic/) importam `codegen`. Levar as consultas puras de tipo para `core` ou `semantic` e fazer a emissão depender delas. Evitar que a regra de chamada dependa de nomes especiais como `Flow`, `limit` e `count` em [ScopeEmit](../../bootstrap/src/codegen/ScopeEmit.moi). Provar que uma classe de outro pacote com os mesmos nomes preserva seu comportamento.
5. **Migrar com compatibilidade explícita.** [#77](https://github.com/moislang/moil/issues/77) e [#81](https://github.com/moislang/moil/issues/81). Ao mudar visibilidade padrão, igualdade ou cópia, emitir avisos de migração antes da troca. Manter as mudanças de ABI versionadas. Condicionar cada promessa de estabilidade a casos positivos e negativos, ao ponto fixo e à execução nos alvos anunciados.

## Como reproduzir

O levantamento usou Windows x86-64 e o bootstrap de `moislang/moi-toolchain` preparado pela [ação do repositório](../../.github/actions/setup-toolchain/action.yml). O teste `BootstrapCapabilities` retornou 42. A ferramenta local sem a compatibilidade do CI falhou nesse teste. Suas medições foram descartadas. Usar diretório temporário exclusivo por processo do bootstrap.

Foram selecionados os 100 arquivos diretamente em `bootstrap/fixtures` com uma declaração de classe, struct, interface, trait ou impl no início de linha, admitindo espaço e visibilidade. Outros 100 programas isolados variaram modificadores, construção, posse, igualdade e contratos. A compilação de arquivo avulso e `analyze --schema-version 4` concordaram sobre aceitação em 200/200 casos. Foram aceitos 45 arquivos do repositório e 71 experimentos. As rejeições incluem testes negativos e arquivos que exigem dependências de projeto. Estes números não são uma taxa de aprovação da suíte. Houve 93 execuções de bytecode nessa amostra, incluindo as falhas de execução acima. A concordância de status também não implica diagnósticos idênticos.

Exemplo mínimo para observar o problema de acesso, no arquivo `Probe.moi`

```mois
package audit
class Box { private method secret(): int { return 42 } }
func main(): int { let b = Box() return b.secret() }
```

```sh
make bootstrap-build
compiler=build/bootstrap/mois-bootstrap
"$compiler" Probe.moi Probe.mlbc
"$compiler" Probe.mlbc run
"$compiler" analyze Probe.moi --schema-version 4
"$compiler" --ir-coverage Probe.moi
```

Verificar o código de saída de cada comando separadamente. Repetir uma vez com `public` e outra movendo a chamada para dentro da classe. Para o problema de posse, substituir a classe por `class Box { var value: int }` e o corpo de `main` por `let a = Box(1) let b = a b.value = 42 return a.value`. Repetir com `let a: Box = Box(1)`. Para o inicializador, usar `class Box { var value: int = "oops" }` com `let b = Box() return b.value + 1`.

A emissão de assembly para Linux x86-64 foi verificada para `InterfaceDispatch`, `TraitDispatch` e o exemplo de injeção com `Service` da matriz. O código nativo não foi executado. O [subconjunto WebAssembly](../webassembly.md) exclui objetos. Os resultados acima descrevem a revisão estudada, enquanto a [migração de genéricos](../architecture/library-domains.md) é uma alteração posterior da árvore de trabalho.
