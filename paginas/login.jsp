<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>


<%
    /*
     * Variaveis de sessao necessarias para o cabecalho.
     * Na pagina de login o utilizador ainda nao esta autenticado.
     */
    String pageTitle = "Login";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta = (String) session.getAttribute("TipoConta");
    String mensagem = "";
%>


<%-- Processar formulario de login via POST --%>
<%
    /*
     * AUTENTICACAO
     * Verifica se o username e password correspondem a um utilizador ativo na base de dados.
     * Se sim, guarda os dados na sessao e redireciona para a pagina inicial.
     * Se nao, apresenta mensagem de erro.
     */
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String user = request.getParameter("username");
        String pass = request.getParameter("password");

        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;

        try {
            conn = connectBD();

            /* Verificar credenciais na base de dados */
            ps = conn.prepareStatement(
                "SELECT * FROM utilizador WHERE username = ? AND password = MD5(?) AND estado = 'ativo'");
            ps.setString(1, user);
            ps.setString(2, pass);
            rs = ps.executeQuery();

            if (rs.next()) {
                /* Login com sucesso — guardar dados na sessao */
                session.setAttribute("login", rs.getString("username"));
                session.setAttribute("id_utilizador", rs.getInt("id_utilizador"));
                session.setAttribute("TipoConta", rs.getString("perfil"));
                session.setAttribute("email", rs.getString("email"));

                /* Redirecionar para a pagina inicial */
                response.sendRedirect("index.jsp");
                return;
            } else {
                mensagem = "Credenciais incorretas ou conta inativa!";
            }
        } catch (Exception e) {
            mensagem = "Erro na base de dados: " + e.getMessage();
        } finally {
            /* Fechar ligacoes para nao sobrecarregar o servidor */
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>


<%@ include file="cabecalho.jsp" %>


<div class="container">

    <a class="link-voltar" href="index.jsp">Página Inicial</a>

    <h2>🔑 Login</h2>

    <%-- Mensagem de erro --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="mensagem-erro"><%= mensagem %></div>
    <% } %>

    <%-- Formulario de login --%>
    <form method="POST" action="login.jsp" class="form-perfil">

        <div class="form-secao">
            <h3>🍏 Bem-vindo à FelixUberShop</h3>

            <div class="form-campo">
                <label>Username</label>
                <input type="text" name="username" required placeholder="O seu username">
            </div>

            <div class="form-campo">
                <label>Password</label>
                <input type="password" name="password" required placeholder="A sua password">
            </div>
        </div>

        <button type="submit">🔑 Entrar</button>

        <p style="text-align:center; font-size:13px; color:var(--texto-suave);">
            Ainda não tem conta? <a href="registo.jsp">Registe-se aqui</a>
        </p>

    </form>

</div>


<%@ include file="rodape.jsp" %>