DROP DATABASE IF EXISTS FelixUberShop;
CREATE DATABASE FelixUberShop;
USE FelixUberShop;

-- Tabela UTILIZADOR
CREATE TABLE utilizador (
    id_utilizador INT AUTO_INCREMENT PRIMARY KEY,
    nome          VARCHAR(100) NOT NULL,
    email         VARCHAR(100),
    username      VARCHAR(50) NOT NULL UNIQUE,
    password      VARCHAR(255) NOT NULL,
    perfil        ENUM('cliente','funcionario','admin') NOT NULL,
    estado        ENUM('ativo','inativo') NOT NULL DEFAULT 'ativo'
);

-- Tabela CARTEIRA
CREATE TABLE carteira (
    id_carteira   INT AUTO_INCREMENT PRIMARY KEY,
    saldo         DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    id_utilizador INT UNIQUE,
    tipo          ENUM('cliente','loja') NOT NULL,
    FOREIGN KEY (id_utilizador) REFERENCES utilizador(id_utilizador)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- Tabela PRODUTO
CREATE TABLE produto (
    id_produto INT AUTO_INCREMENT PRIMARY KEY,
    nome       VARCHAR(100) NOT NULL,
    descricao  VARCHAR(255),
    preco      DECIMAL(10,2) NOT NULL,
    estado     ENUM('ativo','inativo') NOT NULL DEFAULT 'ativo'
);

-- Tabela PROMOCAO
CREATE TABLE promocao (
    id_promocao INT AUTO_INCREMENT PRIMARY KEY,
    titulo      VARCHAR(100) NOT NULL,
    descricao   VARCHAR(255),
    percentagem DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    id_produto  INT NOT NULL,
    estado      ENUM('ativa','inativa') NOT NULL DEFAULT 'ativa',
    FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- Tabela ENCOMENDA
CREATE TABLE encomenda (
    id_encomenda       INT AUTO_INCREMENT PRIMARY KEY,
    identificador_unico VARCHAR(100) NOT NULL UNIQUE,
    data_encomenda     DATETIME NOT NULL,
    valor_total        DECIMAL(10,2) NOT NULL,
    estado             ENUM('pendente','ativa','cancelada','expirada','eliminada','concluida') NOT NULL DEFAULT 'pendente',
    id_utilizador      INT NOT NULL,
    FOREIGN KEY (id_utilizador) REFERENCES utilizador(id_utilizador)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- Tabela ENCOMENDA_PRODUTO
CREATE TABLE encomenda_produto (
    id_encomenda   INT NOT NULL,
    id_produto     INT NOT NULL,
    quantidade     INT NOT NULL,
    preco_unitario DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id_encomenda, id_produto),
    FOREIGN KEY (id_encomenda) REFERENCES encomenda(id_encomenda)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- Tabela HISTORICO_CARTEIRA
CREATE TABLE historico_carteira (
    id_historico        INT AUTO_INCREMENT PRIMARY KEY,
    data_operacao       DATETIME NOT NULL,
    tipo_operacao       VARCHAR(50) NOT NULL,
    valor               DECIMAL(10,2) NOT NULL,
    id_carteira_origem  INT NULL,
    id_carteira_destino INT NULL,
    id_utilizador       INT NULL,
    FOREIGN KEY (id_carteira_origem) REFERENCES carteira(id_carteira)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (id_carteira_destino) REFERENCES carteira(id_carteira)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (id_utilizador) REFERENCES utilizador(id_utilizador)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- UTILIZADORES
INSERT INTO utilizador (nome, email, username, password, perfil, estado) VALUES
('Cliente Teste',    'cliente@felixubershop.pt',     'cliente',     MD5('cliente'),     'cliente',     'ativo'),
('Funcionario Teste','funcionario@felixubershop.pt', 'funcionario', MD5('funcionario'), 'funcionario', 'ativo'),
('Administrador',    'admin@felixubershop.pt',        'admin',       MD5('admin'),       'admin',       'ativo');

-- CARTEIRAS
INSERT INTO carteira (saldo, id_utilizador, tipo) VALUES
( 50.00, 1,    'cliente'),
(100.00, 2,    'cliente'),
(500.00, 3,    'cliente'),
(  0.00, NULL, 'loja');

-- PRODUTOS
INSERT INTO produto (nome, descricao, preco, estado) VALUES
('Arroz 1kg',       'Pacote de arroz branco 1kg',       1.20, 'ativo'),
('Leite Meio-Gordo','Pack de leite meio-gordo',          0.85, 'ativo'),
('Pão de Forma',    'Pão fatiado para pequeno-almoço',   1.50, 'ativo'),
('Massa Espiral',   'Massa alimentar espiral 500g',      0.99, 'ativo');

-- PROMOCOES
INSERT INTO promocao (titulo, descricao, percentagem, id_produto, estado) VALUES
('Promoção Arroz',      'Desconto especial no arroz',            10.00, 1, 'ativa'),
('Promoção Leite',      'Campanha de leite com desconto',        15.00, 2, 'ativa'),
('Promoção Pão',        'Pão de forma em promoção esta semana',   5.00, 3, 'inativa');

-- ENCOMENDAS
INSERT INTO encomenda (identificador_unico, data_encomenda, valor_total, estado, id_utilizador) VALUES
('1-2026-05-15-3.05', '2026-05-15 10:00:00', 3.05, 'ativa',    1),
('1-2026-05-15-2.35', '2026-05-15 12:30:00', 2.35, 'pendente', 1);

-- ENCOMENDA_PRODUTO
INSERT INTO encomenda_produto (id_encomenda, id_produto, quantidade, preco_unitario) VALUES
(1, 1, 1, 1.20),
(1, 2, 2, 0.85),
(2, 3, 1, 1.50),
(2, 4, 1, 0.99);

-- HISTORICO_CARTEIRA
INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) VALUES
('2026-05-15 10:05:00', 'pagamento_encomenda', 3.05, 1, 4, 1),
('2026-05-15 11:00:00', 'adicionar_saldo',     10.00, NULL, 1, 1),
('2026-05-15 12:35:00', 'levantar_saldo',       5.00, 1, NULL, 1);