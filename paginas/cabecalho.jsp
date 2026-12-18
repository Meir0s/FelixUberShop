<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>

<%-- Navegacao principal — incluir no topo de cada pagina com <%@ include file="cabecalho.jsp" %> --%>
<!DOCTYPE html>
<html lang="pt">
<head>
    <meta charset="UTF-8">
    <title><%= pageTitle != null ? pageTitle + " - FelixUberShop" : "FelixUberShop" %></title>
    <link rel="stylesheet" type="text/css" href="estilo.css">
</head>
<body>
<nav>
    <a href="index.jsp" class="nav-logo">🍏 FelixUberShop</a>
    <div class="nav-links">
        <% if (utilizadorLogado == null) { %>
            <a href="login.jsp">🔑 Login</a>
            <a href="registo.jsp">📝 Registo</a>
            <a href="index.jsp#sobre-nos">ℹ️ Sobre Nós</a>
        <% } else { %>
            <span>Olá, <strong><%= utilizadorLogado %></strong></span>
            <% if (tipoConta.equals("cliente")) { %>
                <a href="carteira.jsp">💳 Carteira</a>
                <a href="carrinho.jsp">🛒 Carrinho</a>
                <a href="encomendas.jsp">📦 Encomendas</a>
                <a href="perfil.jsp">👤 Perfil</a>
            <% } else if (tipoConta.equals("admin")) { %>
                <a href="admin_dashboard.jsp" class="nav-dashboard">⚙️ Painel Administração</a>
            <% } else if (tipoConta.equals("funcionario")) { %>
                <a href="funcionario_dashboard.jsp" class="nav-dashboard">💼 Funcionário</a>
            <% } %>
            <a href="index.jsp#sobre-nos">ℹ️ Sobre Nós</a>
            <a href="logout.jsp" class="nav-logout">Sair</a>
        <% } %>
    </div>
</nav>