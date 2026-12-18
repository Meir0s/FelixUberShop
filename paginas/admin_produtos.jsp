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
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = "Gestão de Produtos";

    // Mensagem de feedback vinda de outra página
    String msg = request.getParameter("msg");
    if (msg == null) msg = "";

    // Obter parâmetros de filtro e ordenação
    String filtroNome = request.getParameter("filtroNome");
    String filtroEstado = request.getParameter("filtroEstado");
    String ordem = request.getParameter("ordem");
    if (filtroNome == null) filtroNome = "";
    if (filtroEstado == null) filtroEstado = "";
    if (ordem == null) ordem = "nome_asc";

    // Definir ordenação SQL consoante o parâmetro recebido
    String orderBy;
    if (ordem.equals("nome_desc")) orderBy = "nome DESC";
    else if (ordem.equals("preco_asc")) orderBy = "preco ASC";
    else if (ordem.equals("preco_desc")) orderBy = "preco DESC";
    else orderBy = "nome ASC";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar ao dashboard --%>
    <a class="link-voltar" href="admin_dashboard.jsp">Dashboard</a>

    <h2>🍏 Gestão de Produtos</h2>

    <%-- Mensagem de feedback vinda de redirecionamento --%>
    <% if (!msg.isEmpty()) { %>
        <div class="mensagem-sucesso"><%= msg %></div>
    <% } %>

    <%-- Formulário de filtros e ordenação --%>
    <form method="GET" action="admin_produtos.jsp" class="form-filtros">
        <input type="text" name="filtroNome" value="<%= filtroNome %>" placeholder="Nome...">

        <label>Estado</label>
        <select name="filtroEstado">
            <option value="">Todos</option>
            <option value="ativo" <%= filtroEstado.equals("ativo") ? "selected" : "" %>>Ativo</option>
            <option value="inativo" <%= filtroEstado.equals("inativo") ? "selected" : "" %>>Inativo</option>
        </select>

        <label>Ordenar</label>
        <select name="ordem">
            <option value="nome_asc" <%= ordem.equals("nome_asc")  ? "selected" : "" %>>Nome (A-Z)</option>
            <option value="nome_desc" <%= ordem.equals("nome_desc") ? "selected" : "" %>>Nome (Z-A)</option>
            <option value="preco_asc" <%= ordem.equals("preco_asc") ? "selected" : "" %>>Preço (menor)</option>
            <option value="preco_desc"<%= ordem.equals("preco_desc")? "selected" : "" %>>Preço (maior)</option>
        </select>

        <button type="submit">🔍 Filtrar</button>
        <a href="admin_produtos.jsp" class="btn btn-secundario">Limpar</a>
        <a href="admin_produto_form.jsp" class="btn" style="margin-left:auto;">+ Novo Produto</a>
    </form>

    <%-- Tabela de listagem de produtos --%>
    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Nome</th>
                <th>Descrição</th>
                <th>Preço</th>
                <th>Estado</th>
                <th>Ações</th>
            </tr>
        </thead>
        <tbody>
            <%
                try {
                    conn = connectBD();

                    // Query com filtro de nome e estado opcionais
                    String sql = "SELECT * FROM produto WHERE nome LIKE ? ";
                    if (!filtroEstado.isEmpty()) sql += "AND estado = ? ";
                    sql += "ORDER BY " + orderBy;

                    ps = conn.prepareStatement(sql);
                    ps.setString(1, "%" + filtroNome + "%");
                    if (!filtroEstado.isEmpty()) ps.setString(2, filtroEstado);

                    rs = ps.executeQuery();
                    int count = 0;

                    while (rs.next()) {
                        count++;
                        String estado = rs.getString("estado");
                        %>
                        <tr>
                            <td><%= rs.getInt("id_produto") %></td>
                            <td><strong><%= rs.getString("nome") %></strong></td>
                            <td style="color:var(--texto-suave); font-size:13px;"><%= rs.getString("descricao") %></td>
                            <td><strong><%= String.format("%.2f", rs.getDouble("preco")) %> €</strong></td>
                            <td>
                                <span class="badge <%= estado.equals("ativo") ? "badge-ativa" : "badge-cancelada" %>">
                                    <%= estado %>
                                </span>
                            </td>
                            <td>
                                <a href="admin_produto_form.jsp?id=<%= rs.getInt("id_produto") %>" class="btn btn-secundario" style="padding:6px 12px; font-size:13px;">
                                    ✏️ Editar
                                </a>
                            </td>
                        </tr>
                        <%
                    }
                    // Mensagem quando não há resultados
                    if (count == 0) {
                        %>
                        <tr>
                            <td colspan="6" style="text-align:center; color:var(--texto-suave); padding:40px;">
                                Nenhum produto encontrado.
                            </td>
                        </tr>
                        <%
                    }
                } catch (Exception e) {
                    out.println("<tr><td colspan='6' class='mensagem-erro'>Erro: " + e.getMessage() + "</td></tr>");
                } finally {
                    // Fechar ligações para não sobrecarregar o servidor
                    if (rs != null) rs.close();
                    if (ps != null) ps.close();
                    if (conn != null) conn.close();
                }
            %>
        </tbody>
    </table>

</div>

<%@ include file="rodape.jsp" %>