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

    String mensagem = "";
    String titulo = "";
    String descricao = "";
    String percentagem = "";
    String idProduto = "";
    String estado = "ativa";
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = isEditar ? "Editar Promoção" : "Nova Promoção";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Carregar dados da promoção se for editar --%>
<%
    if (isEditar && request.getMethod().equalsIgnoreCase("GET")) {
        try {
            conn = connectBD();
            ps = conn.prepareStatement("SELECT * FROM promocao WHERE id_promocao=?");
            ps.setInt(1, Integer.parseInt(idParam));
            rs = ps.executeQuery();
            if (rs.next()) {
                titulo = rs.getString("titulo");
                descricao = rs.getString("descricao");
                percentagem = String.valueOf(rs.getDouble("percentagem"));
                idProduto = String.valueOf(rs.getInt("id_produto"));
                estado = rs.getString("estado");
            }
        } catch (Exception e) {
            mensagem = "Erro ao carregar promoção: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%-- Processar formulário via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        titulo = request.getParameter("titulo");
        descricao = request.getParameter("descricao");
        percentagem = request.getParameter("percentagem");
        idProduto = request.getParameter("id_produto");
        estado = request.getParameter("estado");

        try {
            conn = connectBD();

            if (isEditar) {
                // Atualizar promoção existente
                ps = conn.prepareStatement(
                    "UPDATE promocao SET titulo=?, descricao=?, percentagem=?, id_produto=?, estado=? WHERE id_promocao=?");
                ps.setString(1, titulo);
                ps.setString(2, descricao);
                ps.setDouble(3, Double.parseDouble(percentagem));
                ps.setInt(4, Integer.parseInt(idProduto));
                ps.setString(5, estado);
                ps.setInt(6, Integer.parseInt(idParam));
            } else {
                // Inserir nova promoção
                ps = conn.prepareStatement(
                    "INSERT INTO promocao (titulo, descricao, percentagem, id_produto, estado) VALUES (?,?,?,?,?)");
                ps.setString(1, titulo);
                ps.setString(2, descricao);
                ps.setDouble(3, Double.parseDouble(percentagem));
                ps.setInt(4, Integer.parseInt(idProduto));
                ps.setString(5, estado);
            }

            ps.executeUpdate();
            response.sendRedirect("admin_promocoes.jsp?msg=Promo%C3%A7%C3%A3o+guardada+com+sucesso!");
            return;

        } catch (Exception e) {
            mensagem = "Erro ao guardar promoção: " + e.getMessage();
        } finally {
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar à listagem --%>
    <a class="link-voltar" href="admin_promocoes.jsp">Gestão de Promoções</a>

    <h2><%= isEditar ? "✏️ Editar" : "➕ Nova" %> Promoção</h2>

    <%-- Mensagem de erro se houver --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="mensagem-erro"><%= mensagem %></div>
    <% } %>

    <%-- Formulário de criar/editar promoção --%>
    <form method="POST" action="admin_promocao_form.jsp<%= isEditar ? "?id=" + idParam : "" %>" class="form-perfil">
        <div class="form-secao">
            <h3>🏷️ Dados da Promoção</h3>

            <div class="form-campo">
                <label>Título</label>
                <input type="text" name="titulo" value="<%= titulo %>" required placeholder="Título da promoção...">
            </div>

            <div class="form-campo">
                <label>Descrição</label>
                <input type="text" name="descricao" value="<%= descricao %>" placeholder="Descrição breve...">
            </div>

            <div class="form-campo">
                <label>Desconto (%)</label>
                <input type="number" name="percentagem" value="<%= percentagem %>" step="0.01" min="0" max="100" required placeholder="Ex: 10.00">
            </div>

            <div class="form-campo">
                <label>Produto</label>
                <select name="id_produto" class="form-filtros" style="width:100%; max-width:100%;" required>
                    <option value="">-- Seleciona um produto --</option>
                    <%
                        // Listar produtos ativos para seleção
                        try {
                            conn = connectBD();
                            ps = conn.prepareStatement(
                                "SELECT id_produto, nome FROM produto WHERE estado='ativo' ORDER BY nome ASC");
                            rs = ps.executeQuery();
                            while (rs.next()) {
                                int id = rs.getInt("id_produto");
                                %>
                                <option value="<%= id %>" <%= idProduto.equals(String.valueOf(id)) ? "selected" : "" %>>
                                    <%= rs.getString("nome") %>
                                </option>
                                <%
                            }
                        } catch (Exception e) {
                            /* erro silencioso no select */
                        } finally {
                            if (rs != null) rs.close();
                            if (ps != null) ps.close();
                            if (conn != null) conn.close();
                        }
                    %>
                </select>
            </div>

            <div class="form-campo">
                <label>Estado</label>
                <select name="estado" class="form-filtros" style="width:100%; max-width:100%;">
                    <option value="ativa" <%= estado.equals("ativa") ? "selected" : "" %>>Ativa</option>
                    <option value="inativa" <%= estado.equals("inativa") ? "selected" : "" %>>Inativa</option>
                </select>
            </div>
        </div>

        <%-- Botões de ação --%>
        <button type="submit"><%= isEditar ? "💾 Guardar Alterações" : "✅ Criar Promoção" %></button>
        <a href="admin_promocoes.jsp" class="btn btn-secundario">Cancelar</a>

    </form>

</div>

<%@ include file="rodape.jsp" %>