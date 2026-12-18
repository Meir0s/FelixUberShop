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
    String pageTitle = "Registo de Auditoria";

    // Obter parâmetros de filtro e ordenação
    String filtroTipo = request.getParameter("filtroTipo");
    String filtroUser = request.getParameter("filtroUser");
    String filtroData = request.getParameter("filtroData");
    String ordem = request.getParameter("ordem");
    if (filtroTipo == null) filtroTipo = "";
    if (filtroUser == null) filtroUser = "";
    if (filtroData == null) filtroData = "";
    if (ordem == null) ordem = "data_desc";

    // Definir ordenação SQL consoante o parâmetro recebido
    String orderBy;
    if (ordem.equals("data_asc")) orderBy = "h.data_operacao ASC";
    else if (ordem.equals("valor_asc")) orderBy = "h.valor ASC";
    else if (ordem.equals("valor_desc")) orderBy = "h.valor DESC";
    else orderBy = "h.data_operacao DESC";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar ao dashboard --%>
    <a class="link-voltar" href="admin_dashboard.jsp">Dashboard</a>

    <h2>🔍 Registo de Auditoria</h2>

    <%-- Formulário de filtros, pesquisa e ordenação --%>
    <form method="GET" action="admin_historico_carteira.jsp" class="form-filtros" style="align-items:flex-end; flex-wrap:nowrap; overflow-x:auto;">

        <div style="display:flex; flex-direction:column; gap:4px; min-width:120px;">
            <label>Utilizador</label>
            <input type="text" name="filtroUser" value="<%= filtroUser %>" placeholder="Username..." style="width:120px;">
        </div>

        <div style="display:flex; flex-direction:column; gap:4px; min-width:160px;">
            <label>Tipo de Operação</label>
            <select name="filtroTipo" style="width:160px;">
                <option value="">Todos</option>
                <option value="pagamento_encomenda" <%= filtroTipo.equals("pagamento_encomenda")  ? "selected" : "" %>>Pagamento Encomenda</option>
                <option value="devolucao_encomenda" <%= filtroTipo.equals("devolucao_encomenda")  ? "selected" : "" %>>Devolução Encomenda</option>
                <option value="ajuste_encomenda" <%= filtroTipo.equals("ajuste_encomenda") ? "selected" : "" %>>Ajuste Encomenda</option>
                <option value="adicionar_saldo" <%= filtroTipo.equals("adicionar_saldo") ? "selected" : "" %>>Adicionar Saldo</option>
                <option value="levantar_saldo" <%= filtroTipo.equals("levantar_saldo") ? "selected" : "" %>>Levantar Saldo</option>
            </select>
        </div>

        <div style="display:flex; flex-direction:column; gap:4px; min-width:130px;">
            <label>Data (a partir de)</label>
            <input type="date" name="filtroData" value="<%= filtroData %>" style="width:130px;">
        </div>

        <div style="display:flex; flex-direction:column; gap:4px; min-width:140px;">
            <label>Ordenar</label>
            <select name="ordem" style="width:140px;">
                <option value="data_desc" <%= ordem.equals("data_desc") ? "selected" : "" %>>Data (mais recente)</option>
                <option value="data_asc"  <%= ordem.equals("data_asc")  ? "selected" : "" %>>Data (mais antiga)</option>
                <option value="valor_asc" <%= ordem.equals("valor_asc") ? "selected" : "" %>>Valor (menor)</option>
                <option value="valor_desc"<%= ordem.equals("valor_desc")? "selected" : "" %>>Valor (maior)</option>
            </select>
        </div>

        <div style="display:flex; gap:8px; align-items:flex-end;">
            <button type="submit">🔍 Filtrar</button>
            <a href="admin_historico_carteira.jsp" class="btn btn-secundario">Limpar</a>
        </div>

    </form>

    <%-- Tabela do histórico de operações --%>
    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Data</th>
                <th>Tipo Operação</th>
                <th>Valor</th>
                <th>Utilizador</th>
                <th>Origem</th>
                <th>Destino</th>
            </tr>
        </thead>
        <tbody>
            <%
                try {
                    conn = connectBD();

                    // Query com JOINs para mostrar usernames das carteiras origem e destino
                    String sql =
                        "SELECT h.id_historico, h.data_operacao, h.tipo_operacao, h.valor, " +
                        "h.id_carteira_origem, h.id_carteira_destino, " +
                        "u.username AS username_operacao, " +
                        "u_orig.username AS username_origem, " +
                        "u_dest.username AS username_destino " +
                        "FROM historico_carteira h " +
                        "LEFT JOIN utilizador u ON h.id_utilizador = u.id_utilizador " +
                        "LEFT JOIN carteira c_orig ON h.id_carteira_origem = c_orig.id_carteira " +
                        "LEFT JOIN utilizador u_orig ON c_orig.id_utilizador = u_orig.id_utilizador " +
                        "LEFT JOIN carteira c_dest ON h.id_carteira_destino = c_dest.id_carteira " +
                        "LEFT JOIN utilizador u_dest ON c_dest.id_utilizador = u_dest.id_utilizador " +
                        "WHERE 1=1 ";

                    // Aplicar filtros opcionais
                    if (!filtroUser.isEmpty()) sql += "AND u.username LIKE ? ";
                    if (!filtroTipo.isEmpty()) sql += "AND h.tipo_operacao = ? ";
                    if (!filtroData.isEmpty()) sql += "AND DATE(h.data_operacao) >= ? ";
                    sql += "ORDER BY " + orderBy;

                    ps = conn.prepareStatement(sql);

                    // Definir parâmetros na ordem certa
                    int paramIndex = 1;
                    if (!filtroUser.isEmpty()) ps.setString(paramIndex++, "%" + filtroUser + "%");
                    if (!filtroTipo.isEmpty()) ps.setString(paramIndex++, filtroTipo);
                    if (!filtroData.isEmpty()) ps.setString(paramIndex++, filtroData);

                    rs = ps.executeQuery();
                    int count = 0;

                    while (rs.next()) {
                        count++;

                        String tipoOp = rs.getString("tipo_operacao");
                        String userOperacao = rs.getString("username_operacao");
                        String userOrigem = rs.getString("username_origem");
                        String userDestino  = rs.getString("username_destino");

                        // Carteira Origem: NULL = sem origem | sem utilizador = loja
                        if (rs.getObject("id_carteira_origem") == null) 
                            userOrigem = "—";
                        else if (userOrigem == null) 
                            userOrigem = "FelixUberShop";

                        // Carteira Destino: NULL = sem destino | sem utilizador = loja
                        if (rs.getObject("id_carteira_destino") == null) 
                            userDestino = "—";
                        else if (userDestino == null) 
                            userDestino = "FelixUberShop";

                        if (userOperacao == null) 
                            userOperacao = "—";
                        %>
                        <tr>
                            <td><%= rs.getInt("id_historico") %></td>
                            <td style="font-size:13px; color:var(--texto-suave);"><%= rs.getString("data_operacao") %></td>
                            <td><span class="badge <%= tipoOp.contains("pagamento") ? "badge-ativa" : tipoOp.contains("devolucao") || tipoOp.contains("levantar") ? "badge-cancelada" : "badge-entregue" %>"><%= tipoOp %></span></td>
                            <td><strong><%= String.format("%.2f", rs.getDouble("valor")) %> €</strong></td>
                            <td><%= userOperacao %></td>
                            <td style="color:var(--texto-suave); font-size:13px;"><%= userOrigem %></td>
                            <td style="color:var(--texto-suave); font-size:13px;"><%= userDestino %></td>
                        </tr>
                        <%
                    }
                    // Mensagem quando não há resultados
                    if (count == 0) {
                        %>
                        <tr>
                            <td colspan="7" style="text-align:center; color:var(--texto-suave); padding:40px;">
                                Nenhum registo encontrado.
                            </td>
                        </tr>
                        <%
                    }
                } catch (Exception e) {
                    out.println("<tr><td colspan='7' class='mensagem-erro'>Erro: " + e.getMessage() + "</td></tr>");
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