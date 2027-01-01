# Modelo de banco de dados para e-commerce

Projeto do desafio "Refinando um Projeto Conceitual de Banco de Dados – E-COMMERCE", da DIO, a partir das aulas da professora Juliana Mascarenhas. O modelo cobre a venda de produtos em uma plataforma online, da conta do cliente até a entrega.

[![Diagrama do modelo de e-commerce, com 17 tabelas](modelo-ecommerce.png)](modelo-ecommerce.png)

Clique na imagem para ampliar o diagrama, com tabelas, tipos, chaves e cardinalidades.

O script de criação para MySQL está em **[schema.sql](schema.sql)**.

## Cenário

- A plataforma vende produtos próprios e de vendedores terceiros.
- Um produto pode ter vários fornecedores e ficar em vários estoques.
- O cliente se cadastra com CPF ou CNPJ e pode ter vários endereços.
- Um pedido reúne um ou mais produtos, pode ser cancelado e tem prazo de devolução.
- O endereço de entrega é usado para calcular o frete.

## O que o desafio pediu

| Requisito | Solução |
|---|---|
| A conta é PF ou PJ, nunca as duas | `cliente` guarda os dados comuns; `pessoa_fisica` e `pessoa_juridica` guardam os específicos. A coluna `tipo` faz parte da chave estrangeira, e o banco recusa a segunda opção. |
| Mais de uma forma de pagamento | `forma_pagamento` guarda as formas cadastradas pelo cliente; `pagamento` registra o que foi usado em cada pedido. |
| Entrega com status e código de rastreio | `entrega` tem status próprio, separado do status do pedido. |

## Decisões de modelagem

- **Endereço em tabela própria.** Clientes, fornecedores, vendedores, estoques e pedidos usam a mesma estrutura. Um endereço já usado em pedido não deve ser editado: cadastra-se um novo, para preservar o histórico.
- **A loja também é um vendedor.** Todo item vendido tem um vendedor, sem tratar a loja como exceção.
- **Uma entrega por vendedor em cada pedido.** Produtos de vendedores diferentes saem de lugares diferentes, com frete e rastreio próprios.
- **Preço por vendedor.** O preço atual fica em `produto_vendedor`. O valor pago fica em `item_pedido`, e reajustes não alteram pedidos antigos.
- **Só se compra de quem vende.** `item_pedido` referencia o par produto e vendedor.
- **Dados de cartão.** Apenas o token e os quatro últimos dígitos são guardados, nunca o número completo ou o CVV.

## Limites conhecidos

Estas regras ficam a cargo da aplicação:

- garantir que todo cliente tenha o registro de PF ou PJ preenchido;
- garantir que a forma de pagamento usada pertença ao cliente do pedido;
- garantir que o pedido tenha ao menos um item, e que cada entrega seja de um vendedor presente no pedido.

A logística da transportadora, como rotas e veículos, está fora do escopo.

## Como executar

Requer MySQL 8.0.16 ou superior, versão a partir da qual as regras `CHECK` são aplicadas. O script cria o banco `ecommerce`, que ainda não pode existir no servidor.

```bash
mysql -u root -p < schema.sql
```
