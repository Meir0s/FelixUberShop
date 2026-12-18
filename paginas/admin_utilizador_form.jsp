<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>
<%
    // Proteção: apenas admins acedem a esta página
    String tipoConta = (String) session.getAttribute("TipoConta");
    if (tipoConta == null || !tipoConta.equals("admin")) {
        response.sendRedirect("login.jsp");
        return;
    }

    // Se tem id é editar, se não tem é criar
    String  idParam  = request.getParameter("id");
    boolean isEditar = (idParam != null && !idParam.isEmpty());

    String mensagem  = "";
    String nome = "";
    String email = "";
    String username  = "";
    String perfil = "cliente";
    String estado = "ativo";
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = isEditar ? "Editar Utilizador" : "Novo Utilizador";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Carregar dados do utilizador se for editar --%>
<%
    if (isEditar && request.getMethod().equalsIgnoreCase("GET")) {
        try {
            conn = connectBD();
            ps = conn.prepareStatement("SELECT * FROM utilizador WHERE id_utilizador=?");
            ps.setInt(1, Integer.parseInt(idParam));
            rs = ps.executeQuery();
            if (rs.next()) {
                nome = rs.getString("nome");
                email = rs.getString("email");
                username = rs.getString("username");
                perfil = rs.getString("perfil");
                estado = rs.getString("estado");
            } 
        } catch (Exception e) {
            mensagem = "Erro ao carregar utilizador: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%-- Processar formulário quando submetido via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        nome = request.getParameter("nome");
        email = request.getParameter("email");
        username = request.getParameter("username");
        perfil = request.getParameter("perfil");
        estado = request.getParameter("estado");
        String password = request.getParameter("password");

        try {
            conn = connectBD();

            if (isEditar) {
                // Atualizar utilizador — só muda password se foi preenchida
                if (password != null && !password.isEmpty()) {
                    ps = conn.prepareStatement(
                        "UPDATE utilizador SET nome=?, email=?, username=?, password=MD5(?), perfil=?, estado=? WHERE id_utilizador=?");
                    ps.setString(1, nome);
                    ps.setString(2, email);
                    ps.setString(3, username);
                    ps.setString(4, password);
                    ps.setString(5, perfil);
                    ps.setString(6, estado);
                    ps.setInt(7, Integer.parseInt(idParam));
                } else {
                    ps = conn.prepareStatement(
                        "UPDATE utilizador SET nome=?, email=?, username=?, perfil=?, estado=? WHERE id_utilizador=?");
                    ps.setString(1, nome);
                    ps.setString(2, email);
                    ps.setString(3, username);
                    ps.setString(4, perfil);
                    ps.setString(5, estado);
                    ps.setInt(6, Integer.parseInt(idParam));
                }
            } else {
                // Criar novo utilizador com password obrigatória
                ps = conn.prepareStatement(
                    "INSERT INTO utilizador (nome, email, username, password, perfil, estado) VALUES (?,?,?,MD5(?),?,?)");
                ps.setString(1, nome);
                ps.setString(2, email);
                ps.setString(3, username);
                ps.setString(4, password);
                ps.setString(5, perfil);
                ps.setString(6, estado);
            }

            ps.executeUpdate();
            response.sendRedirect("admin_utilizadores.jsp?msg=Utilizador+guardado+com+sucesso!");
            return;

        } catch (Exception e) {
            mensagem = "Erro ao guardar utilizador: " + e.getMessage();
        } finally {
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar à listagem de utilizadores --%>
    <a class="link-voltar" href="admin_utilizadores.jsp">Gestão de Utilizadores</a>

    <h2><%= isEditar ? "✏️ Editar" : "➕ Novo" %> Utilizador</h2>

    <%-- Mensagem de erro se houver --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="mensagem-erro"><%= mensagem %></div>
    <% } %>

    <%-- Formulário de criar/editar utilizador --%>
    <form method="POST" action="admin_utilizador_form.jsp<%= isEditar ? "?id=" + idParam : "" %>" class="form-perfil">
        <div class="form-secao">
            <h3>👤 Dados Pessoais</h3>

            <div class="form-campo">
                <label>Nome</label>
                <input type="text" name="nome" value="<%= nome %>" required placeholder="Nome completo...">
            </div>

            <div class="form-campo">
                <label>Email</label>
                <input type="email" name="email" value="<%= email %>" placeholder="email@exemplo.com">
            </div>

            <div class="form-campo">
                <label>Username</label>
                <input type="text" name="username" value="<%= username %>" required placeholder="Username...">
            </div>
        </div>

        <div class="form-secao">
            <h3>🔒 Acesso</h3>

            <div class="form-campo">
                <label>Password <%= isEditar ? "(deixar em branco para não alterar)" : "" %></label>
                <input type="password" name="password" <%= isEditar ? "" : "required" %> placeholder="••••••••">
            </div>

            <div class="form-campo">
                <label>Perfil</label>
                <select name="perfil" class="form-filtros" style="width:100%; max-width:100%;">
                    <option value="cliente" <%= perfil.equals("cliente") ? "selected" : "" %>>Cliente</option>
                    <option value="funcionario" <%= perfil.equals("funcionario") ? "selected" : "" %>>Funcionário</option>
                    <option value="admin" <%= perfil.equals("admin") ? "selected" : "" %>>Admin</option>
                </select>
            </div>

            <div class="form-campo">
                <label>Estado</label>
                <select name="estado" class="form-filtros" style="width:100%; max-width:100%;">
                    <option value="ativo" <%= estado.equals("ativo") ? "selected" : "" %>>Ativo</option>
                    <option value="inativo" <%= estado.equals("inativo") ? "selected" : "" %>>Inativo</option>
                </select>
            </div>
        </div>

        <%-- Botões de ação --%>
        <button type="submit"><%= isEditar ? "💾 Guardar Alterações" : "✅ Criar Utilizador" %></button>
        <a href="admin_utilizadores.jsp" class="btn btn-secundario">Cancelar</a>

    </form>

</div>

<%@ include file="rodape.jsp" %>