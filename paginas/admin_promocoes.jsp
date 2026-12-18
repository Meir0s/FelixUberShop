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
    String pageTitle = "Gestão de Promoções";

    // Mensagem de feedback vinda de outra página
    String msg = request.getParameter("msg");
    if (msg == null) msg = "";

    // Filtros
    String filtroEstado = request.getParameter("filtroEstado");
    String filtroNome = request.getParameter("filtroNome");
    if (filtroEstado == null) filtroEstado = "";
    if (filtroNome == null) filtroNome = "";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Processar ativação/inativação e apagar via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String acao = request.getParameter("acao");
        String idStr = request.getParameter("id_promocao");

        if (idStr != null && !idStr.isEmpty()) {
            int idPromocao = Integer.parseInt(idStr);
            try {
                conn = connectBD();

                if (acao.equals("ativar") || acao.equals("inativar")) {
                    ps = conn.prepareStatement("UPDATE promocao SET estado=? WHERE id_promocao=?");
                    ps.setString(1, acao.equals("ativar") ? "ativa" : "inativa");
                    ps.setInt(2, idPromocao);
                    ps.executeUpdate();
                    ps.close();
                    msg = "Estado da promoção atualizado!";
                } else if (acao.equals("apagar")) {
                    ps = conn.prepareStatement("DELETE FROM promocao WHERE id_promocao=?");
                    ps.setInt(1, idPromocao);
                    ps.executeUpdate();
                    ps.close();
                    msg = "Promoção apagada com sucesso!";
                }

            } catch (Exception e) {
                msg = "Erro: " + e.getMessage();
            } finally {
                if (ps != null) ps.close();
                if (conn != null) conn.close();
            }
        }
        response.sendRedirect("admin_promocoes.jsp?msg=" + java.net.URLEncoder.encode(msg, "UTF-8"));
        return;
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <a class="link-voltar" href="admin_dashboard.jsp">Dashboard</a>

    <h2>🏷️ Gestão de Promoções</h2>

    <% if (!msg.isEmpty()) { %>
        <div class="<%= msg.contains("Erro") ? "mensagem-erro" : "mensagem-sucesso" %>">
            <%= msg %>
        </div>
    <% } %>

    <form method="GET" action="admin_promocoes.jsp" class="form-filtros form-promocoes-inline">
        <div style="display:flex; flex-direction:column; gap:4px;">
            <label>Título</label>
            <input type="text" name="filtroNome" value="<%= filtroNome %>" placeholder="Pesquisar por título...">
        </div>

        <div style="display:flex; flex-direction:column; gap:4px;">
            <label>Estado</label>
            <select name="filtroEstado">
                <option value="">Todos</option>
                <option value="ativa" <%= filtroEstado.equals("ativa") ? "selected" : "" %>>Ativa</option>
                <option value="inativa" <%= filtroEstado.equals("inativa") ? "selected" : "" %>>Inativa</option>
            </select>
        </div>

        <div style="display:flex; gap:8px; align-items:flex-end;">
            <button type="submit">🔍 Filtrar</button>
            <a href="admin_promocoes.jsp" class="btn btn-secundario">Limpar</a>
            <a href="admin_promocao_form.jsp" class="btn">+ Nova Promoção</a>
        </div>
    </form>

    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Título</th>
                <th>Produto</th>
                <th>Desconto</th>
                <th>Descrição</th>
                <th>Estado</th>
                <th>Ações</th>
            </tr>
        </thead>
        <tbody>
            <%
                try {
                    conn = connectBD();

                    String sql =
                        "SELECT p.id_promocao, p.titulo, p.descricao, p.percentagem, p.estado, " +
                        "pr.nome AS nome_produto " +
                        "FROM promocao p " +
                        "INNER JOIN produto pr ON p.id_produto = pr.id_produto " +
                        "WHERE p.titulo LIKE ? ";
                    if (!filtroEstado.isEmpty()) sql += "AND p.estado = ? ";
                    sql += "ORDER BY p.id_promocao DESC";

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
                            <td><%= rs.getInt("id_promocao") %></td>
                            <td><strong><%= rs.getString("titulo") %></strong></td>
                            <td><%= rs.getString("nome_produto") %></td>
                            <td><strong style="color:var(--verde);"><%= String.format("%.0f", rs.getDouble("percentagem")) %>%</strong></td>
                            <td style="color:var(--texto-suave); font-size:13px;"><%= rs.getString("descricao") %></td>
                            <td>
                                <span class="badge <%= estado.equals("ativa") ? "badge-ativa" : "badge-cancelada" %>">
                                    <%= estado %>
                                </span>
                            </td>
                            <td>
                                <div class="promocao-botoes">
                                    <a href="admin_promocao_form.jsp?id=<%= rs.getInt("id_promocao") %>" class="btn btn-secundario btn-promocao">✏️ Editar</a>

                                    <form method="POST" action="admin_promocoes.jsp" style="margin:0;">
                                        <input type="hidden" name="id_promocao" value="<%= rs.getInt("id_promocao") %>">
                                        <input type="hidden" name="acao" value="<%= estado.equals("ativa") ? "inativar" : "ativar" %>">
                                        <button type="submit" class="btn-promocao <%= estado.equals("ativa") ? "btn-inativar" : "btn-ativar" %>">
                                            <%= estado.equals("ativa") ? "⏸ Inativar" : "▶ Ativar" %>
                                        </button>
                                    </form>

                                    <form method="POST" action="admin_promocoes.jsp" style="margin:0;" onsubmit="return confirm('Tens a certeza que queres apagar esta promoção?');">
                                        <input type="hidden" name="id_promocao" value="<%= rs.getInt("id_promocao") %>">
                                        <input type="hidden" name="acao" value="apagar">
                                        <button type="submit" class="btn btn-perigo btn-promocao">🗑 Apagar</button>
                                    </form>
                                </div>
                            </td>
                        </tr>
                        <%
                    }
                    if (count == 0) {
                        %>
                        <tr>
                            <td colspan="7" style="text-align:center; color:var(--texto-suave); padding:40px;">
                                Nenhuma promoção encontrada.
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