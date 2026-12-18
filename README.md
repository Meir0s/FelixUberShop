<div align="center">

# 🛒 FelixUberShop

### Sistema de Gestão de Encomendas Online

[
[
[

***

*Trabalho Prático de Avaliação — LPI / Linguagens Web*
*Ano Letivo 2025/2026*

</div>

***

## 📖 Sobre o Projeto

A **FelixUberShop** é uma aplicação web para a gestão de encomendas de uma mercearia online. Desenvolvida em **JSP + MySQL**, a plataforma permite a gestão completa de utilizadores, produtos, encomendas e carteiras digitais, com diferentes níveis de acesso conforme o perfil do utilizador.

A aplicação foi desenvolvida no âmbito da Unidade Curricular de **Linguagens de Programação para a Internet / Linguagens Web**, da Licenciatura em Engenharia Informática / Informática e Multimédia da **Escola Superior de Tecnologia de Castelo Branco**.

***

## ✨ Funcionalidades

### 👤 Visitante
- Consulta do site institucional da mercearia (localização, contactos, horários)
- Consulta de produtos, preços e promoções

### 🛍️ Cliente
- Registo e Login/Logout com sessões protegidas
- Consulta e edição de dados pessoais
- Gestão de carteira digital (consultar saldo, adicionar e levantar saldo)
- Gestão de encomendas (criar, editar, cancelar, consultar)
- Pagamento via carteira digital

### 🧑‍💼 Funcionário
- Todas as funcionalidades de cliente (para qualquer cliente)
- Gestão de encomendas de clientes
- Gestão de saldo de carteiras de clientes
- Visualização e edição de dados pessoais

### 🔧 Administrador
- Gestão de produtos (criar, editar, desativar, consultar)
- Gestão de utilizadores
- Gestão de informações e promoções dinâmicas
- Gestão de encomendas e carteiras de todos os clientes
- Acesso ao registo de auditoria completo

***

## 🗂️ Estrutura do Projeto

```
TiagoSoares_RubenAgostinho/
│
├── basedados/
│   ├── basedados.h          # Módulo de ligação à base de dados MySQL
│   ├── criar_bd.sql         # Script de criação e inicialização da BD
│   └── apagar_bd.sql        # Script de limpeza da BD
│
├── paginas/                 # Todo o código JSP da aplicação
│
└── relatorio/
    └── relatorio.pdf        # Relatório final do projeto
```

***

## 🛠️ Tecnologias Utilizadas

| Tecnologia | Utilização |
|---|---|
| **JSP** (Java Server Pages) | Desenvolvimento da aplicação web |
| **MySQL** | Armazenamento e gestão de dados |
| **HTML / CSS / JavaScript** | Interface do utilizador |
| **SQL** | Scripts de base de dados |

***

## 🚀 Como Executar

### Pré-requisitos

- Servidor com suporte a JSP (ex: Apache Tomcat)
- MySQL Server instalado e a correr

### Passos

1. **Clone o repositório:**
   ```bash
   git clone https://github.com/<utilizador>/felixubershop.git
   ```

2. **Crie a base de dados:**
   ```bash
   mysql -u root -p < basedados/criar_bd.sql
   ```

3. **Configure a ligação à BD** no ficheiro `basedados/basedados.h`

4. **Implemente a aplicação** no servidor Tomcat (pasta `paginas/`)

5. **Aceda à aplicação** no browser em `http://localhost:8080/felixubershop`

***

## 👥 Utilizadores de Teste

| Perfil | Username | Password |
|---|---|---|
| Cliente | `cliente` | `cliente` |
| Funcionário | `funcionario` | `funcionario` |
| Administrador | `admin` | `admin` |

> ⚠️ Estes utilizadores são criados automaticamente pelo script `criar_bd.sql`.

***

## 👨‍💻 Equipa de Desenvolvimento

<div align="center">

| | Nome | Curso |
|---|---|---|
| 👨‍🎓 | **Tiago Soares** | Engenharia Informática / Informática e Multimédia |
| 👨‍🎓 | **Ruben Agostinho** | Engenharia Informática / Informática e Multimédia |

🏫 **Escola Superior de Tecnologia de Castelo Branco**
📅 Ano Letivo 2025 / 2026

</div>

***

## 📋 Licença

Este projeto foi desenvolvido para fins académicos no âmbito da UC de LPI/LW.
**© 2026 Tiago Soares & Ruben Agostinho — EST Castelo Branco**

***

<div align="center">
  <sub>Feito com ☕ e muito JSP</sub>
</div>
