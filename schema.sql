-- E-commerce: modelo relacional
-- Requer MySQL 8.0.16 ou superior (versões anteriores ignoram CHECK)

CREATE DATABASE ecommerce CHARACTER SET utf8mb4;
USE ecommerce;

-- ---------------------------------------------------------------
-- Clientes e endereços
-- ---------------------------------------------------------------

-- Um endereço usado em pedido não deve ser editado: cadastre um novo,
-- para preservar o histórico.
CREATE TABLE endereco (
  id_endereco INT          NOT NULL AUTO_INCREMENT,
  cep         CHAR(8)      NOT NULL,
  logradouro  VARCHAR(150) NOT NULL,
  numero      VARCHAR(10)  NOT NULL,
  complemento VARCHAR(60)  NULL,
  bairro      VARCHAR(80)  NOT NULL,
  cidade      VARCHAR(80)  NOT NULL,
  uf          CHAR(2)      NOT NULL,
  PRIMARY KEY (id_endereco)
);

CREATE TABLE cliente (
  id_cliente INT          NOT NULL AUTO_INCREMENT,
  tipo       CHAR(2)      NOT NULL,
  nome       VARCHAR(150) NOT NULL,
  email      VARCHAR(254) NOT NULL,
  telefone   VARCHAR(20)  NULL,
  PRIMARY KEY (id_cliente),
  UNIQUE KEY uq_cliente_email (email),
  -- Alvo das FKs compostas de pessoa_fisica e pessoa_juridica
  UNIQUE KEY uq_cliente_tipo (id_cliente, tipo),
  CONSTRAINT ck_cliente_tipo CHECK (tipo IN ('PF', 'PJ'))
);

-- A FK (id_cliente, tipo) junto com o CHECK impede que a mesma conta
-- seja PF e PJ ao mesmo tempo.
CREATE TABLE pessoa_fisica (
  id_cliente INT      NOT NULL,
  tipo       CHAR(2)  NOT NULL DEFAULT 'PF',
  cpf        CHAR(11) NOT NULL,
  PRIMARY KEY (id_cliente),
  UNIQUE KEY uq_pf_cpf (cpf),
  CONSTRAINT ck_pf_tipo CHECK (tipo = 'PF'),
  CONSTRAINT fk_pf_cliente FOREIGN KEY (id_cliente, tipo)
    REFERENCES cliente (id_cliente, tipo)
);

CREATE TABLE pessoa_juridica (
  id_cliente   INT          NOT NULL,
  tipo         CHAR(2)      NOT NULL DEFAULT 'PJ',
  cnpj         CHAR(14)     NOT NULL,
  razao_social VARCHAR(150) NOT NULL,
  PRIMARY KEY (id_cliente),
  UNIQUE KEY uq_pj_cnpj (cnpj),
  CONSTRAINT ck_pj_tipo CHECK (tipo = 'PJ'),
  CONSTRAINT fk_pj_cliente FOREIGN KEY (id_cliente, tipo)
    REFERENCES cliente (id_cliente, tipo)
);

CREATE TABLE cliente_endereco (
  id_cliente  INT         NOT NULL,
  id_endereco INT         NOT NULL,
  apelido     VARCHAR(30) NULL,
  PRIMARY KEY (id_cliente, id_endereco),
  CONSTRAINT fk_ce_cliente FOREIGN KEY (id_cliente)
    REFERENCES cliente (id_cliente),
  CONSTRAINT fk_ce_endereco FOREIGN KEY (id_endereco)
    REFERENCES endereco (id_endereco)
);

-- ---------------------------------------------------------------
-- Produtos, fornecedores, vendedores e estoque
-- ---------------------------------------------------------------

CREATE TABLE fornecedor (
  id_fornecedor INT          NOT NULL AUTO_INCREMENT,
  razao_social  VARCHAR(150) NOT NULL,
  cnpj          CHAR(14)     NOT NULL,
  id_endereco   INT          NOT NULL,
  PRIMARY KEY (id_fornecedor),
  UNIQUE KEY uq_fornecedor_cnpj (cnpj),
  CONSTRAINT fk_fornecedor_endereco FOREIGN KEY (id_endereco)
    REFERENCES endereco (id_endereco)
);

-- A própria loja também é cadastrada aqui, junto com os terceiros.
CREATE TABLE vendedor (
  id_vendedor  INT          NOT NULL AUTO_INCREMENT,
  razao_social VARCHAR(150) NOT NULL,
  cnpj         CHAR(14)     NOT NULL,
  id_endereco  INT          NOT NULL,
  PRIMARY KEY (id_vendedor),
  UNIQUE KEY uq_vendedor_cnpj (cnpj),
  CONSTRAINT fk_vendedor_endereco FOREIGN KEY (id_endereco)
    REFERENCES endereco (id_endereco)
);

CREATE TABLE produto (
  id_produto INT          NOT NULL AUTO_INCREMENT,
  nome       VARCHAR(120) NOT NULL,
  categoria  VARCHAR(60)  NOT NULL,
  descricao  VARCHAR(500) NULL,
  PRIMARY KEY (id_produto)
);

CREATE TABLE produto_fornecedor (
  id_produto    INT NOT NULL,
  id_fornecedor INT NOT NULL,
  PRIMARY KEY (id_produto, id_fornecedor),
  CONSTRAINT fk_pfor_produto FOREIGN KEY (id_produto)
    REFERENCES produto (id_produto),
  CONSTRAINT fk_pfor_fornecedor FOREIGN KEY (id_fornecedor)
    REFERENCES fornecedor (id_fornecedor)
);

CREATE TABLE produto_vendedor (
  id_produto  INT           NOT NULL,
  id_vendedor INT           NOT NULL,
  preco       DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id_produto, id_vendedor),
  CONSTRAINT ck_pv_preco CHECK (preco >= 0),
  CONSTRAINT fk_pv_produto FOREIGN KEY (id_produto)
    REFERENCES produto (id_produto),
  CONSTRAINT fk_pv_vendedor FOREIGN KEY (id_vendedor)
    REFERENCES vendedor (id_vendedor)
);

CREATE TABLE estoque (
  id_estoque  INT         NOT NULL AUTO_INCREMENT,
  nome        VARCHAR(60) NOT NULL,
  id_vendedor INT         NOT NULL,
  id_endereco INT         NOT NULL,
  PRIMARY KEY (id_estoque),
  CONSTRAINT fk_estoque_vendedor FOREIGN KEY (id_vendedor)
    REFERENCES vendedor (id_vendedor),
  CONSTRAINT fk_estoque_endereco FOREIGN KEY (id_endereco)
    REFERENCES endereco (id_endereco)
);

CREATE TABLE produto_estoque (
  id_produto INT NOT NULL,
  id_estoque INT NOT NULL,
  quantidade INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id_produto, id_estoque),
  CONSTRAINT ck_pe_quantidade CHECK (quantidade >= 0),
  CONSTRAINT fk_pe_produto FOREIGN KEY (id_produto)
    REFERENCES produto (id_produto),
  CONSTRAINT fk_pe_estoque FOREIGN KEY (id_estoque)
    REFERENCES estoque (id_estoque)
);

-- ---------------------------------------------------------------
-- Pedido, pagamento e entrega
-- ---------------------------------------------------------------

CREATE TABLE pedido (
  id_pedido   INT          NOT NULL AUTO_INCREMENT,
  id_cliente  INT          NOT NULL,
  id_endereco INT          NOT NULL,
  data_pedido DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status      VARCHAR(20)  NOT NULL DEFAULT 'ABERTO',
  descricao   VARCHAR(200) NULL,
  PRIMARY KEY (id_pedido),
  CONSTRAINT ck_pedido_status
    CHECK (status IN ('ABERTO', 'CONFIRMADO', 'CONCLUIDO', 'CANCELADO')),
  CONSTRAINT fk_pedido_cliente FOREIGN KEY (id_cliente)
    REFERENCES cliente (id_cliente),
  CONSTRAINT fk_pedido_endereco FOREIGN KEY (id_endereco)
    REFERENCES endereco (id_endereco)
);

-- preco_unitario guarda o preço no momento da compra.
CREATE TABLE item_pedido (
  id_pedido      INT           NOT NULL,
  id_produto     INT           NOT NULL,
  id_vendedor    INT           NOT NULL,
  quantidade     INT           NOT NULL,
  preco_unitario DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id_pedido, id_produto, id_vendedor),
  CONSTRAINT ck_item_quantidade CHECK (quantidade > 0),
  CONSTRAINT ck_item_preco CHECK (preco_unitario >= 0),
  CONSTRAINT fk_item_pedido FOREIGN KEY (id_pedido)
    REFERENCES pedido (id_pedido),
  -- Só permite comprar de quem realmente vende o produto
  CONSTRAINT fk_item_produto_vendedor FOREIGN KEY (id_produto, id_vendedor)
    REFERENCES produto_vendedor (id_produto, id_vendedor)
);

-- Nunca armazenar número completo do cartão nem CVV.
CREATE TABLE forma_pagamento (
  id_forma_pagamento INT          NOT NULL AUTO_INCREMENT,
  id_cliente         INT          NOT NULL,
  tipo               VARCHAR(20)  NOT NULL,
  token_cartao       VARCHAR(255) NULL,
  ultimos_digitos    CHAR(4)      NULL,
  PRIMARY KEY (id_forma_pagamento),
  CONSTRAINT ck_fp_tipo
    CHECK (tipo IN ('CARTAO_CREDITO', 'CARTAO_DEBITO', 'PIX', 'BOLETO')),
  CONSTRAINT fk_fp_cliente FOREIGN KEY (id_cliente)
    REFERENCES cliente (id_cliente)
);

CREATE TABLE pagamento (
  id_pagamento       INT           NOT NULL AUTO_INCREMENT,
  id_pedido          INT           NOT NULL,
  id_forma_pagamento INT           NOT NULL,
  valor              DECIMAL(10,2) NOT NULL,
  status             VARCHAR(20)   NOT NULL DEFAULT 'PENDENTE',
  data_pagamento     DATETIME      NULL,
  PRIMARY KEY (id_pagamento),
  CONSTRAINT ck_pagamento_valor CHECK (valor > 0),
  CONSTRAINT ck_pagamento_status
    CHECK (status IN ('PENDENTE', 'APROVADO', 'RECUSADO', 'ESTORNADO')),
  CONSTRAINT fk_pagamento_pedido FOREIGN KEY (id_pedido)
    REFERENCES pedido (id_pedido),
  CONSTRAINT fk_pagamento_forma FOREIGN KEY (id_forma_pagamento)
    REFERENCES forma_pagamento (id_forma_pagamento)
);

-- Uma entrega (pacote) por vendedor dentro de cada pedido.
CREATE TABLE entrega (
  id_entrega       INT           NOT NULL AUTO_INCREMENT,
  id_pedido        INT           NOT NULL,
  id_vendedor      INT           NOT NULL,
  status           VARCHAR(20)   NOT NULL DEFAULT 'PREPARANDO',
  codigo_rastreio  VARCHAR(50)   NULL,
  valor_frete      DECIMAL(10,2) NOT NULL,
  data_entrega     DATETIME      NULL,
  limite_devolucao DATE          NULL,
  PRIMARY KEY (id_entrega),
  UNIQUE KEY uq_entrega_pedido_vendedor (id_pedido, id_vendedor),
  CONSTRAINT ck_entrega_frete CHECK (valor_frete >= 0),
  CONSTRAINT ck_entrega_status
    CHECK (status IN ('PREPARANDO', 'ENVIADO', 'EM_TRANSITO', 'ENTREGUE', 'DEVOLVIDO', 'CANCELADO')),
  CONSTRAINT fk_entrega_pedido FOREIGN KEY (id_pedido)
    REFERENCES pedido (id_pedido),
  CONSTRAINT fk_entrega_vendedor FOREIGN KEY (id_vendedor)
    REFERENCES vendedor (id_vendedor)
);
