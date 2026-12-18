<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>
<%
    // Proteção: apenas admin e funcionario acedem a esta página
    String tipoConta = (String) session.getAttribute("TipoConta");
    if (tipoConta == null || (!tipoConta.equals("admin") && !tipoConta.equals("funcionario"))) {
        response.sendRedirect("login.jsp");
        return;
    }
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = "Gerir Encomendas";

    // Obter parâmetros de filtro da querystring
    String filtroCliente = request.getParameter("filtroCliente");
    String filtroEstado  = request.getParameter("filtroEstado");
    if (filtroCliente == null) filtroCliente = "";
    if (filtroEstado  == null) filtroEstado  = "";

    Connection conn = null;
    PreparedStatement ps   = null;
    ResultSet rs   = null;
%>

<%-- Processar marcação como concluída via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String acao = request.getParameter("acao");
        String idEncParam = request.getParameter("id_encomenda");

        // Marcar encomenda ativa como concluída
        if ("concluir".equals(acao) && idEncParam != null) {
            try {
                conn = connectBD();
                ps = conn.prepareStatement(
                    "UPDATE encomenda SET estado='concluida' WHERE id_encomenda=? AND estado='ativa'");
                ps.setInt(1, Integer.parseInt(idEncParam));
                ps.executeUpdate();
            } catch (Exception e) {
                /* erro silencioso na listagem */
            } finally {
                if (ps != null) ps.close();
                if (conn != null) conn.close();
            }
        }

        // Redirecionar preservando os filtros ativos
        String fc = request.getParameter("filtroCliente");
        String fe = request.getParameter("filtroEstado");
        String redirect = "gerir_encomendas.jsp";
        if (fc != null && !fc.isEmpty()) redirect += "?filtroCliente=" + fc;
        if (fe != null && !fe.isEmpty()) redirect += (redirect.contains("?") ? "&" : "?") + "filtroEstado=" + fe;
        response.sendRedirect(redirect);
        return;
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar ao dashboard consoante o tipo de conta --%>
    <a class="link-voltar" href="<%= tipoConta.equals("admin") ? "admin_dashboard.jsp" : "funcionario_dashboard.jsp" %>">
        Dashboard
    </a>

    <h2>📦 Gerir Encomendas</h2>

    <%-- Formulário de filtros de pesquisa --%>
    <form method="GET" action="gerir_encomendas.jsp" class="form-filtros">
        <label>Cliente</label>
        <input type="text" name="filtroCliente" value="<%= filtroCliente %>" placeholder="Nome ou username...">

        <label>Estado</label>
        <select name="filtroEstado">
            <option value="">Todos</option>
            <option value="ativa" <%= filtroEstado.equals("ativa") ? "selected" : "" %>>Ativa</option>
            <option value="concluida" <%= filtroEstado.equals("concluida") ? "selected" : "" %>>Concluída</option>
            <option value="cancelada" <%= filtroEstado.equals("cancelada") ? "selected" : "" %>>Cancelada</option>
        </select>

        <button type="submit">🔍 Pesquisar</button>
        <a href="gerir_encomendas.jsp" class="btn btn-secundario">Limpar</a>
        <a href="nova_encomenda.jsp" class="btn" style="margin-left:auto;">+ Nova Encomenda</a>
    </form>

    <%-- Tabela de listagem de encomendas --%>
    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Referência</th>
                <th>Cliente</th>
                <th>Data</th>
                <th>Total</th>
                <th>Estado</th>
                <th>Ações</th>
            </tr>
        </thead>
        <tbody>
            <%
            try {
                conn = connectBD();

                // Construir query com filtro de estado opcional — excluir sempre pendentes
                String sql =
                    "SELECT e.id_encomenda, e.identificador_unico, e.data_encomenda, " +
                    "e.valor_total, e.estado, u.nome, u.username " +
                    "FROM encomenda e " +
                    "INNER JOIN utilizador u ON e.id_utilizador = u.id_utilizador " +
                    "WHERE (u.nome LIKE ? OR u.username LIKE ?) " +
                    "AND e.estado != 'pendente' ";
                if (!filtroEstado.isEmpty()) sql += "AND e.estado = ? ";
                sql += "ORDER BY e.data_encomenda DESC";

                ps = conn.prepareStatement(sql);
                ps.setString(1, "%" + filtroCliente + "%");
                ps.setString(2, "%" + filtroCliente + "%");
                if (!filtroEstado.isEmpty()) ps.setString(3, filtroEstado);

                rs = ps.executeQuery();
                int count = 0;

                while (rs.next()) {
                    count++;
                    String estado = rs.getString("estado");
                    int    idEnc  = rs.getInt("id_encomenda");

                    // Definir badge de estado consoante o valor
                    String badgeClass = "badge ";
                    if (estado.equals("ativa")) badgeClass += "badge-ativa";
                    else if (estado.equals("cancelada"))  badgeClass += "badge-cancelada";
                    else if (estado.equals("concluida"))  badgeClass += "badge-entregue";
                %>
                <tr>
                    <td><%= idEnc %></td>
                    <td><strong><%= rs.getString("identificador_unico") %></strong></td>
                    <td><%= rs.getString("nome") %> <span style="color:var(--texto-suave);font-size:12px;">(<%= rs.getString("username") %>)</span></td>
                    <td><%= rs.getString("data_encomenda") %></td>
                    <td><strong><%= String.format("%.2f", rs.getDouble("valor_total")) %> €</strong></td>
                    <td><span class="<%= badgeClass %>"><%= estado %></span></td>
                    <td>
                        <div style="display:flex; gap:8px; align-items:center; flex-wrap:wrap;">

                            <%-- Botão editar ou ver consoante o estado --%>
                            <a href="editar_encomenda.jsp?id=<%= idEnc %>" class="btn btn-secundario" style="padding:6px 12px; font-size:13px;">
                                <%= estado.equals("ativa") ? "✏️ Editar" : "👁 Ver" %>
                            </a>

                            <%-- Botão marcar como entregue apenas para encomendas ativas --%>
                            <% if (estado.equals("ativa")) { %>
                                <form method="POST" action="gerir_encomendas.jsp" style="margin:0;">
                                    <input type="hidden" name="acao" value="concluir">
                                    <input type="hidden" name="id_encomenda" value="<%= idEnc %>">
                                    <input type="hidden" name="filtroCliente" value="<%= filtroCliente %>">
                                    <input type="hidden" name="filtroEstado" value="<%= filtroEstado %>">
                                    <button type="submit" style="padding:6px 12px; font-size:13px;">✅ Entregue</button>
                                </form>
                            <% } %>

                        </div>
                    </td>
                </tr>
                <%
                }
                // Mensagem quando não há resultados
                if (count == 0) {
                %>
                    <tr>
                        <td colspan="7" style="text-align:center; color:var(--texto-suave); padding:40px;">
                            Nenhuma encomenda encontrada.
                        </td>
                    </tr>
                <%
                }
            } catch (Exception e) {
                out.println("<tr><td colspan='7' class='mensagem-erro'>Erro: " + e.getMessage() + "</td></tr>");
            } finally {
                if (rs != null) rs.close();
                if (ps != null) ps.close();
                if (conn != null) conn.close();
            }
            %>
        </tbody>
    </table>

</div>

<%@ include file="rodape.jsp" %>