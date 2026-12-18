<%@ page contentType="text/html; charset=UTF-8" %>
<%
    // Proteção: apenas funcionarios acedem a esta página
    String tipoConta = (String) session.getAttribute("TipoConta");
    if (tipoConta == null || !tipoConta.equals("funcionario")) {
        response.sendRedirect("login.jsp");
        return;
    }
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = "Painel de Funcionário";
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar à página inicial --%>
    <a class="link-voltar" href="index.jsp">Página Inicial</a>

    <h2>💼 Painel de Funcionário</h2>
    <p style="color:var(--texto-suave); margin-bottom:32px;">
        Bem-vindo, <strong style="color:var(--texto);"><%= utilizadorLogado %></strong>.
        Escolha a área que pretende gerir.
    </p>

    <div class="admin-grid">

        <a href="gerir_encomendas.jsp" class="admin-card">
            <span class="admin-card-icon">📦</span>
            <div class="admin-card-body">
                <strong>Gerir Encomendas</strong>
                <span>Ver listagem global de pedidos, registar novas encomendas ou marcar como entregues.</span>
            </div>
        </a>

        <a href="gerir_carteira.jsp" class="admin-card">
            <span class="admin-card-icon">💳</span>
            <div class="admin-card-body">
                <strong>Carteiras de Clientes</strong>
                <span>Consultar o saldo de qualquer cliente e realizar carregamentos ou levantamentos manuais.</span>
            </div>
        </a>

        <a href="perfil.jsp" class="admin-card">
            <span class="admin-card-icon">👤</span>
            <div class="admin-card-body">
                <strong>Os Meus Dados</strong>
                <span>Atualizar o seu nome, email ou alterar a password da sua conta.</span>
            </div>
        </a>
    </div>
</div>

<%@ include file="rodape.jsp" %>