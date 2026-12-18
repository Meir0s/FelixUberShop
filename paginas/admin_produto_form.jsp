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
    String  idParam = request.getParameter("id");
    boolean isEditar = (idParam != null && !idParam.isEmpty());

    String mensagem  = "";
    String nome = "";
    String descricao = "";
    String preco = "";
    String estado = "ativo";
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = isEditar ? "Editar Produto" : "Novo Produto";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Carregar dados do produto se for editar --%>
<%
    if (isEditar && request.getMethod().equalsIgnoreCase("GET")) {
        try {
            conn = connectBD();
            ps = conn.prepareStatement("SELECT * FROM produto WHERE id_produto=?");
            ps.setInt(1, Integer.parseInt(idParam));
            rs = ps.executeQuery();
            if (rs.next()) {
                nome = rs.getString("nome");
                descricao = rs.getString("descricao");
                preco = String.valueOf(rs.getDouble("preco"));
                estado = rs.getString("estado");
            }
        } catch (Exception e) {
            mensagem = "Erro ao carregar produto: " + e.getMessage();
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
        descricao = request.getParameter("descricao");
        preco = request.getParameter("preco");
        estado = request.getParameter("estado");

        try {
            conn = connectBD();

            if (isEditar) {
                // Atualizar produto existente
                ps = conn.prepareStatement(
                    "UPDATE produto SET nome=?, descricao=?, preco=?, estado=? WHERE id_produto=?");
                ps.setString(1, nome);
                ps.setString(2, descricao);
                ps.setDouble(3, Double.parseDouble(preco));
                ps.setString(4, estado);
                ps.setInt(5, Integer.parseInt(idParam));
            } else {
                // Inserir novo produto
                ps = conn.prepareStatement(
                    "INSERT INTO produto (nome, descricao, preco, estado) VALUES (?,?,?,?)");
                ps.setString(1, nome);
                ps.setString(2, descricao);
                ps.setDouble(3, Double.parseDouble(preco));
                ps.setString(4, estado);
            }

            ps.executeUpdate();
            response.sendRedirect("admin_produtos.jsp?msg=Produto+guardado+com+sucesso!");
            return;

        } catch (Exception e) {
            mensagem = "Erro ao guardar produto: " + e.getMessage();
        } finally {
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar à listagem de produtos --%>
    <a class="link-voltar" href="admin_produtos.jsp">Gestão de Produtos</a>

    <h2><%= isEditar ? "✏️ Editar" : "➕ Novo" %> Produto</h2>

    <%-- Mensagem de erro se houver --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="mensagem-erro"><%= mensagem %></div>
    <% } %>

    <%-- Formulário de criar/editar produto --%>
    <form method="POST" action="admin_produto_form.jsp<%= isEditar ? "?id=" + idParam : "" %>" class="form-perfil">
        <div class="form-secao">
            <h3>📋 Dados do Produto</h3>

            <div class="form-campo">
                <label>Nome</label>
                <input type="text" name="nome" value="<%= nome %>" required placeholder="Nome do produto...">
            </div>

            <div class="form-campo">
                <label>Descrição</label>
                <input type="text" name="descricao" value="<%= descricao %>" placeholder="Descrição breve...">
            </div>

            <div class="form-campo">
                <label>Preço (€)</label>
                <input type="number" name="preco" value="<%= preco %>" step="0.01" min="0" required placeholder="0.00">
            </div>

            <div class="form-campo">
                <label>Estado</label>
                <select name="estado" class="form-filtros" style="width:100%; max-width:100%;">
                    <option value="ativo"   <%= estado.equals("ativo")   ? "selected" : "" %>>Ativo</option>
                    <option value="inativo" <%= estado.equals("inativo") ? "selected" : "" %>>Inativo</option>
                </select>
            </div>
        </div>

        <%-- Botões de ação --%>
        <button type="submit"><%= isEditar ? "💾 Guardar Alterações" : "✅ Criar Produto" %></button>
        <a href="admin_produtos.jsp" class="btn btn-secundario">Cancelar</a>

    </form>

</div>

<%@ include file="rodape.jsp" %>