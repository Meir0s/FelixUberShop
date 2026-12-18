<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>


<%
    String pageTitle = "Carteira";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta = (String) session.getAttribute("TipoConta");
    Integer idUtilizador = (Integer) session.getAttribute("id_utilizador");

    if (utilizadorLogado == null || tipoConta == null ||
        (!tipoConta.equals("cliente") && !tipoConta.equals("admin"))) {
        response.sendRedirect("login.jsp");
        return;
    }

    String mensagem = "";
    double saldoAtual = 0.00;
    double saldoLoja = 0.00;
    int idCarteira = 0;

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>


<%-- Ir buscar o saldo atual e id da carteira --%>
<%
    try {
        conn = connectBD();

        if (tipoConta.equals("cliente")) {
            ps = conn.prepareStatement(
                "SELECT id_carteira, saldo FROM carteira WHERE id_utilizador = ?");
            ps.setInt(1, idUtilizador);
            rs = ps.executeQuery();
            if (rs.next()) {
                idCarteira = rs.getInt("id_carteira");
                saldoAtual = rs.getDouble("saldo");
            }
            rs.close(); ps.close();

        } else if (tipoConta.equals("admin")) {
            ps = conn.prepareStatement(
                "SELECT saldo FROM carteira WHERE tipo = 'loja'");
            rs = ps.executeQuery();
            if (rs.next()) saldoLoja = rs.getDouble("saldo");
            rs.close(); ps.close();
        }

    } catch (Exception e) {
        mensagem = "Erro ao carregar carteira: " + e.getMessage();
    } finally {
        if (rs != null) rs.close();
        if (ps != null) ps.close();
        if (conn != null) conn.close();
    }
%>


<%-- Processar formularios — apenas para clientes --%>
<%
    String acao = request.getParameter("acao");
    if (acao != null && tipoConta.equals("cliente") && idCarteira != 0) {
        double valor = Double.parseDouble(request.getParameter("valor"));

        try {
            conn = connectBD();

            if (acao.equals("adicionar")) {
                ps = conn.prepareStatement(
                    "UPDATE carteira SET saldo = saldo + ? WHERE id_carteira = ?");
                ps.setDouble(1, valor);
                ps.setInt(2, idCarteira);
                ps.executeUpdate(); ps.close();

                ps = conn.prepareStatement(
                    "INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                    "VALUES (NOW(), 'adicionar_saldo', ?, NULL, ?, ?)");
                ps.setDouble(1, valor);
                ps.setInt(2, idCarteira);
                ps.setInt(3, idUtilizador);
                ps.executeUpdate(); ps.close();

                mensagem = "Saldo adicionado com sucesso!";

            } else if (acao.equals("retirar")) {
                if (saldoAtual >= valor) {
                    ps = conn.prepareStatement(
                        "UPDATE carteira SET saldo = saldo - ? WHERE id_carteira = ?");
                    ps.setDouble(1, valor);
                    ps.setInt(2, idCarteira);
                    ps.executeUpdate(); ps.close();

                    ps = conn.prepareStatement(
                        "INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                        "VALUES (NOW(), 'levantar_saldo', ?, ?, NULL, ?)");
                    ps.setDouble(1, valor);
                    ps.setInt(2, idCarteira);
                    ps.setInt(3, idUtilizador);
                    ps.executeUpdate(); ps.close();

                    mensagem = "Saldo retirado com sucesso!";
                } else {
                    mensagem = "Saldo insuficiente para levantar!";
                }
            }

            response.sendRedirect("carteira.jsp");
            return;

        } catch (Exception e) {
            mensagem = "Erro na operação: " + e.getMessage();
        } finally {
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>


<%@ include file="cabecalho.jsp" %>


<div class="container">

    <a class="link-voltar" href="<%= tipoConta.equals("admin") ? "admin_dashboard.jsp" : "index.jsp" %>">
        <%= tipoConta.equals("admin") ? "Dashboard" : "Página Inicial" %>
    </a>

    <h2>
        <% if (tipoConta.equals("admin")) { %>
            💰 Carteira FelixUberShop
        <% } else { %>
            💳 A Minha Carteira
        <% } %>
    </h2>

    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("sucesso") ? "mensagem-sucesso" : "mensagem-erro" %>">
            <%= mensagem %>
        </div>
    <% } %>

    <% if (tipoConta.equals("cliente")) { %>

        <%-- Saldo atual --%>
        <div class="carteira-saldo">
            <span class="carteira-saldo-label">Saldo disponível</span>
            <span class="carteira-saldo-valor"><%= String.format("%.2f", saldoAtual) %> €</span>
        </div>

        <%-- Adicionar saldo --%>
        <h3>Adicionar Saldo</h3>
        <form method="POST" action="carteira.jsp" class="form-grupo">
            <input type="hidden" name="acao" value="adicionar">
            <label>Valor a adicionar (€)</label>
            <input type="number" step="0.01" name="valor" min="0.01" placeholder="0.00" required>
            <br><br>
            <button type="submit">Adicionar</button>
        </form>

        <hr class="divisor">

        <%-- Levantar saldo --%>
        <h3>Levantar Saldo</h3>
        <form method="POST" action="carteira.jsp" class="form-grupo">
            <input type="hidden" name="acao" value="retirar">
            <label>Valor a levantar (€)</label>
            <input type="number" step="0.01" name="valor" min="0.01" placeholder="0.00" required>
            <br><br>
            <button type="submit">Levantar</button>
        </form>

    <% } else if (tipoConta.equals("admin")) { %>

        <div class="carteira-saldo">
            <span class="carteira-saldo-label">Saldo da loja</span>
            <span class="carteira-saldo-valor"><%= String.format("%.2f", saldoLoja) %> €</span>
        </div>

    <% } %>

</div>


<%@ include file="rodape.jsp" %>