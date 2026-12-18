<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>


<%
    /*
     * Controlo de acesso — qualquer utilizador autenticado pode aceder aos seus dados pessoais.
     * Se nao houver sessao ativa, redireciona para login.
     */
    String pageTitle = "Dados Pessoais";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta = (String) session.getAttribute("TipoConta");
    int idUtilizador = (Integer) session.getAttribute("id_utilizador");
    String mensagem = "";

    if (tipoConta == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    String nome = "";
    String email = "";
    String username = "";
%>


<%-- Carregar dados atuais do utilizador via GET --%>
<%
    /*
     * CARREGAR DADOS
     * Quando a pagina e acedida por GET, vai buscar os dados atuais do utilizador
     * para pre-preencher o formulario.
     */
    if (request.getMethod().equalsIgnoreCase("GET")) {
        try {
            conn = connectBD();
            ps = conn.prepareStatement("SELECT * FROM utilizador WHERE id_utilizador = ?");
            ps.setInt(1, idUtilizador);
            rs = ps.executeQuery();
            if (rs.next()) {
                nome = rs.getString("nome");
                email = rs.getString("email");
                username = rs.getString("username");
            }
        } catch (Exception e) {
            mensagem = "Erro ao carregar dados: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>


<%-- Processar formulario quando submetido via POST --%>
<%
    /*
     * GUARDAR DADOS
     * Verifica sempre a password atual antes de guardar qualquer alteracao.
     * Se a password estiver correta, atualiza os dados pessoais e opcionalmente a password.
     * Atualiza tambem os atributos da sessao para refletir as alteracoes.
     */
    if (request.getMethod().equalsIgnoreCase("POST")) {
        nome = request.getParameter("nome");
        email = request.getParameter("email");
        username = request.getParameter("username");
        String passwordNova = request.getParameter("passwordNova");
        String passwordAtual = request.getParameter("passwordAtual");

        try {
            conn = connectBD();

            /* Verificar se a password atual esta correta antes de guardar */
            ps = conn.prepareStatement(
                "SELECT id_utilizador FROM utilizador WHERE id_utilizador = ? AND password = MD5(?)");
            ps.setInt(1, idUtilizador);
            ps.setString(2, passwordAtual);
            rs = ps.executeQuery();

            if (!rs.next()) {
                mensagem = "Password atual incorreta!";
            } else {
                rs.close(); ps.close();

                if (passwordNova != null && !passwordNova.isEmpty()) {
                    /* Atualizar dados e password */
                    ps = conn.prepareStatement(
                        "UPDATE utilizador SET nome=?, email=?, username=?, password=MD5(?) WHERE id_utilizador=?");
                    ps.setString(1, nome);
                    ps.setString(2, email);
                    ps.setString(3, username);
                    ps.setString(4, passwordNova);
                    ps.setInt(5, idUtilizador);
                } else {
                    /* Atualizar dados sem alterar password */
                    ps = conn.prepareStatement(
                        "UPDATE utilizador SET nome=?, email=?, username=? WHERE id_utilizador=?");
                    ps.setString(1, nome);
                    ps.setString(2, email);
                    ps.setString(3, username);
                    ps.setInt(4, idUtilizador);
                }
                ps.executeUpdate();

                /* Atualizar dados na sessao */
                session.setAttribute("login", username);
                session.setAttribute("nome", nome);
                session.setAttribute("email", email);

                mensagem = "Dados atualizados com sucesso!";
            }
        } catch (Exception e) {
            mensagem = "Erro ao guardar dados: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>


<%@ include file="cabecalho.jsp" %>


<div class="container">

    <%-- Botao de voltar dinamico conforme o perfil do utilizador --%>
    <% if (tipoConta.equals("admin")) { %>
        <a class="link-voltar" href="admin_dashboard.jsp">Dashboard</a>
    <% } else if (tipoConta.equals("funcionario")) { %>
        <a class="link-voltar" href="funcionario_dashboard.jsp">Dashboard</a>
    <% } else { %>
        <a class="link-voltar" href="index.jsp">Página Inicial</a>
    <% } %>

    <h2>👤 Dados Pessoais</h2>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("sucesso") ? "mensagem-sucesso" : "mensagem-erro" %>">
            <%= mensagem %>
        </div>
    <% } %>

    <%-- Formulario de edicao dos dados pessoais --%>
    <form method="POST" action="perfil.jsp" class="form-perfil">

        <div class="form-secao">
            <h3>📋 Informações da Conta</h3>

            <div class="form-campo">
                <label>Nome</label>
                <input type="text" name="nome" value="<%= nome %>" required>
            </div>

            <div class="form-campo">
                <label>Email</label>
                <input type="email" name="email" value="<%= email %>">
            </div>

            <div class="form-campo">
                <label>Username</label>
                <input type="text" name="username" value="<%= username %>" required>
            </div>

            <div class="form-campo">
                <label>Nova password <span style="font-weight:400; color:var(--texto-suave);">(deixar em branco para não alterar)</span></label>
                <input type="password" name="passwordNova" placeholder="Nova password">
            </div>
        </div>

        <div class="form-secao">
            <h3>🔒 Confirmar Alterações</h3>

            <div class="form-campo">
                <label>Password atual</label>
                <input type="password" name="passwordAtual" required placeholder="Introduza a sua password atual">
            </div>
        </div>

        <button type="submit">💾 Guardar Alterações</button>

    </form>

</div>


<%@ include file="rodape.jsp" %>