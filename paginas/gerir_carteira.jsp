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
    String pageTitle        = "Gerir Carteira";

    // Obter parâmetro de filtro da querystring
    String filtroNome = request.getParameter("filtroNome");
    if (filtroNome == null) filtroNome = "";

    Connection        conn = null;
    PreparedStatement ps   = null;
    ResultSet         rs   = null;
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar ao dashboard consoante o tipo de conta --%>
    <a class="link-voltar" href="<%= tipoConta.equals("admin") ? "admin_dashboard.jsp" : "funcionario_dashboard.jsp" %>">
        Dashboard
    </a>

    <h2>💳 Gerir Carteira de Clientes</h2>

    <%-- Formulário de pesquisa de clientes --%>
    <form method="GET" action="gerir_carteira.jsp" class="form-filtros">
        <label>Cliente</label>
        <input type="text" name="filtroNome" value="<%= filtroNome %>" placeholder="Nome ou username...">
        <button type="submit">🔍 Pesquisar</button>
        <a href="gerir_carteira.jsp" class="btn btn-secundario">Limpar</a>
    </form>

    <%-- Tabela de clientes com saldo --%>
    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Nome</th>
                <th>Username</th>
                <th>Saldo Atual</th>
                <th>Ações</th>
            </tr>
        </thead>
        <tbody>
            <%
                try {
                    conn = connectBD();

                    // Buscar clientes com carteira filtrados por nome ou username
                    ps = conn.prepareStatement(
                        "SELECT u.id_utilizador, u.nome, u.username, c.saldo " +
                        "FROM utilizador u " +
                        "INNER JOIN carteira c ON u.id_utilizador = c.id_utilizador " +
                        "WHERE u.perfil = 'cliente' " +
                        "AND (u.nome LIKE ? OR u.username LIKE ?) " +
                        "ORDER BY u.nome ASC");
                    ps.setString(1, "%" + filtroNome + "%");
                    ps.setString(2, "%" + filtroNome + "%");
                    rs = ps.executeQuery();

                    int count = 0;
                    while (rs.next()) {
                        count++;
                        %>
                        <tr>
                            <td><%= rs.getInt("id_utilizador") %></td>
                            <td><%= rs.getString("nome") %></td>
                            <td><%= rs.getString("username") %></td>
                            <td><strong><%= String.format("%.2f", rs.getDouble("saldo")) %> €</strong></td>
                            <td>
                                <a href="gerir_saldo.jsp?id=<%= rs.getInt("id_utilizador") %>" class="btn btn-secundario" style="padding:6px 12px; font-size:13px;">
                                    💳 Gerir Saldo
                                </a>
                            </td>
                        </tr>
                        <%
                    }
                    // Mensagem quando não há resultados
                    if (count == 0) {
                        %>
                        <tr>
                            <td colspan="5" style="text-align:center; color:var(--texto-suave); padding:40px;">
                                Nenhum cliente encontrado.
                            </td>
                        </tr>
                        <%
                    }
                } catch (Exception e) {
                    out.println("<tr><td colspan='5' class='mensagem-erro'>Erro: " + e.getMessage() + "</td></tr>");
                } finally {
                    // Fechar ligações para não sobrecarregar o servidor
                    if (rs   != null) rs.close();
                    if (ps   != null) ps.close();
                    if (conn != null) conn.close();
                }
            %>
        </tbody>
    </table>

</div>

<%@ include file="rodape.jsp" %>