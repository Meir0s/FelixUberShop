<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>


<%
    /*
     * Variaveis de sessao necessarias para o cabecalho.
     * Na pagina de registo o utilizador ainda nao esta autenticado.
     */
    String pageTitle = "Registo";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta = (String) session.getAttribute("TipoConta");
    String mensagem = "";
%>


<%-- Processar formulario de registo via POST --%>
<%
    /*
     * REGISTO DE CLIENTE
     * Verifica se o username ja existe na base de dados.
     * Se nao existir, insere o novo utilizador com password encriptada em MD5
     * e cria automaticamente uma carteira com saldo 0 para o novo cliente.
     */
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String nome = request.getParameter("nome");
        String email = request.getParameter("email");
        String user = request.getParameter("username");
        String pass = request.getParameter("password");

        Connection conn = null;
        PreparedStatement psCheck = null;
        PreparedStatement psUser = null;
        PreparedStatement psCarteira = null;
        ResultSet rs = null;

        try {
            conn = connectBD();

            /* Verificar se o username ja esta em uso */
            psCheck = conn.prepareStatement(
                "SELECT id_utilizador FROM utilizador WHERE username = ?");
            psCheck.setString(1, user);
            rs = psCheck.executeQuery();

            if (rs.next()) {
                mensagem = "Este username já está em uso!";
            } else {
                rs.close();

                /* Inserir o novo utilizador com password encriptada em MD5 */
                psUser = conn.prepareStatement(
                    "INSERT INTO utilizador (nome, email, username, password, perfil, estado) " +
                    "VALUES (?, ?, ?, MD5(?), 'cliente', 'ativo')",
                    PreparedStatement.RETURN_GENERATED_KEYS);
                psUser.setString(1, nome);
                psUser.setString(2, email);
                psUser.setString(3, user);
                psUser.setString(4, pass);
                psUser.executeUpdate();

                /* Obter o ID do utilizador recem criado */
                rs = psUser.getGeneratedKeys();
                int idNovoUtilizador = 0;
                if (rs.next()) idNovoUtilizador = rs.getInt(1);
                rs.close();

                /* Criar carteira do cliente com saldo inicial 0 */
                psCarteira = conn.prepareStatement(
                    "INSERT INTO carteira (saldo, id_utilizador, tipo) VALUES (0.00, ?, 'cliente')");
                psCarteira.setInt(1, idNovoUtilizador);
                psCarteira.executeUpdate();

                mensagem = "Registo efetuado com sucesso!";
            }
        } catch (Exception e) {
            mensagem = "Erro ao registar: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (psCheck != null) psCheck.close();
            if (psUser != null) psUser.close();
            if (psCarteira != null) psCarteira.close();
            if (conn != null) conn.close();
        }
    }
%>


<%@ include file="cabecalho.jsp" %>


<div class="container">

    <a class="link-voltar" href="index.jsp">Página Inicial</a>

    <h2>📝 Registo de Cliente</h2>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("sucesso") ? "mensagem-sucesso" : "mensagem-erro" %>">
            <%= mensagem %>
            <% if (mensagem.contains("sucesso")) { %>
                &nbsp;<a href="login.jsp">Fazer Login</a>
            <% } %>
        </div>
    <% } %>

    <%-- Formulario de registo --%>
    <form method="POST" action="registo.jsp" class="form-perfil">

        <div class="form-secao">
            <h3>🍏 Nova Conta</h3>

            <div class="form-campo">
                <label>Nome Completo</label>
                <input type="text" name="nome" required placeholder="O seu nome completo">
            </div>

            <div class="form-campo">
                <label>Email</label>
                <input type="email" name="email" placeholder="O seu email">
            </div>

            <div class="form-campo">
                <label>Username</label>
                <input type="text" name="username" required placeholder="Escolha um username">
            </div>

            <div class="form-campo">
                <label>Password</label>
                <input type="password" name="password" required placeholder="Escolha uma password">
            </div>
        </div>

        <button type="submit">📝 Registar</button>

        <p style="text-align:center; font-size:13px; color:var(--texto-suave);">
            Já tem conta? <a href="login.jsp">Faça login aqui</a>
        </p>

    </form>

</div>


<%@ include file="rodape.jsp" %>