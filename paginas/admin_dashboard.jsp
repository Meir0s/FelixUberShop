<%@ page contentType="text/html; charset=UTF-8" %>
<%
    // Proteção: só administradores acedem a esta página
    String tipoConta = (String) session.getAttribute("TipoConta");
    if (tipoConta == null || !tipoConta.equals("admin")) {
        response.sendRedirect("login.jsp");
        return;
    }
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle        = "Painel de Administração";
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar à página inicial pública --%>
    <a class="link-voltar" href="index.jsp">Página Inicial</a>

    <h2>⚙️ Painel de Administração</h2>
    <p style="color: var(--texto-suave); margin-bottom: 32px;">
        Bem-vindo, <strong style="color: var(--texto);"><%= utilizadorLogado %></strong>.
        Escolha a área que pretende gerir.
    </p>

    <div class="admin-grid">

        <a href="gerir_encomendas.jsp" class="admin-card">
            <span class="admin-card-icon">📦</span>
            <div class="admin-card-body">
                <strong>Gerir Encomendas</strong>
                <span>Consultar, criar, editar e marcar encomendas de todos os clientes.</span>
            </div>
        </a>

        <a href="gerir_carteira.jsp" class="admin-card">
            <span class="admin-card-icon">💳</span>
            <div class="admin-card-body">
                <strong>Carteiras de Clientes</strong>
                <span>Visualizar saldos e efetuar carregamentos ou ajustes manuais.</span>
            </div>
        </a>

        <a href="carteira.jsp" class="admin-card">
            <span class="admin-card-icon">🏪</span>
            <div class="admin-card-body">
                <strong>Carteira da Loja</strong>
                <span>Consultar o balanço financeiro e saldo acumulado da FelixUberShop.</span>
            </div>
        </a>

        <a href="admin_produtos.jsp" class="admin-card">
            <span class="admin-card-icon">🍏</span>
            <div class="admin-card-body">
                <strong>Gestão de Catálogo</strong>
                <span>Adicionar produtos, atualizar preços, descrições ou suspender artigos.</span>
            </div>
        </a>

        <a href="admin_utilizadores.jsp" class="admin-card">
            <span class="admin-card-icon">👥</span>
            <div class="admin-card-body">
                <strong>Gestão de Utilizadores</strong>
                <span>Criar ou editar contas de Clientes, Funcionários e Administradores.</span>
            </div>
        </a>

        <a href="admin_historico_carteira.jsp" class="admin-card">
            <span class="admin-card-icon">🔍</span>
            <div class="admin-card-body">
                <strong>Registo de Auditoria</strong>
                <span>Histórico completo de transações monetárias efetuadas na plataforma.</span>
            </div>
        </a>

        <a href="perfil.jsp" class="admin-card">
            <span class="admin-card-icon">👤</span>
            <div class="admin-card-body">
                <strong>Os Meus Dados</strong>
                <span>Alterar informações de perfil ou atualizar a password de acesso.</span>
            </div>
        </a>

        <a href="admin_promocoes.jsp" class="admin-card">
            <span class="admin-card-icon">👥</span>
            <div class="admin-card-body">
                <strong>Gestão de Promoções</strong>
                <span>Criar ou editar promoções.</span>
            </div>
        </a>

    </div>

</div>

<%@ include file="rodape.jsp" %>