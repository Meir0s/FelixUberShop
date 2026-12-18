<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>


<%
    /*
     * Controlo de acesso — apenas clientes autenticados podem ver as suas encomendas.
     * Se o utilizador nao estiver em sessao ou nao for cliente, redireciona para login.
     */
    String pageTitle = "As Minhas Encomendas";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta        = (String) session.getAttribute("TipoConta");
    Integer idUtilizador    = (Integer) session.getAttribute("id_utilizador");

    if (utilizadorLogado == null || !tipoConta.equals("cliente")) {
        response.sendRedirect("login.jsp");
        return;
    }

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>


<%@ include file="cabecalho.jsp" %>


<div class="container">

    <a class="link-voltar" href="index.jsp">Página Inicial</a>

    <h2>📦 As Minhas Encomendas</h2>

    <%--
        LISTAGEM DE ENCOMENDAS
        Mostra todas as encomendas do cliente com estado diferente de 'pendente'.
        As encomendas pendentes sao geridas no carrinho.
        Ordenadas da mais recente para a mais antiga.
    --%>
    <table>
        <tr>
            <th>Identificador</th>
            <th>Valor Total</th>
            <th>Estado</th>
        </tr>
        <%
            try {
                conn = connectBD();
                ps = conn.prepareStatement(
                    "SELECT identificador_unico, valor_total, estado " +
                    "FROM encomenda " +
                    "WHERE id_utilizador = ? AND estado != 'pendente' " +
                    "ORDER BY data_encomenda DESC");
                ps.setInt(1, idUtilizador);
                rs = ps.executeQuery();

                int count = 0;
                while (rs.next()) {
                    count++;
                    String identificador = rs.getString("identificador_unico");
                    double valorTotal    = rs.getDouble("valor_total");
                    String estado        = rs.getString("estado");
        %>
            <tr>
                <td><code><%= identificador %></code></td>
                <td><strong><%= String.format("%.2f", valorTotal) %> €</strong></td>
                <td>
                    <span class="badge badge-<%= estado %>">
                        <%= estado.toUpperCase() %>
                    </span>
                </td>
            </tr>
        <%
                }
                if (count == 0) {
        %>
            <tr>
                <td colspan="3" style="text-align:center;">Ainda não realizou nenhuma encomenda.</td>
            </tr>
        <%
                }
            } catch (Exception e) {
                out.println("<tr><td colspan='3' class='mensagem-erro'>Erro: " + e.getMessage() + "</td></tr>");
            } finally {
                if (rs != null) rs.close();
                if (ps != null) ps.close();
                if (conn != null) conn.close();
            }
        %>
    </table>

    <%-- Acoes rapidas --%>
    <div class="acoes-rapidas">
        <a href="carrinho.jsp" class="btn">🛒 Ver Carrinho</a>
    </div>

</div>


<%@ include file="rodape.jsp" %>