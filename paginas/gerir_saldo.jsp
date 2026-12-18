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

    // Verificar se foi passado um ID de cliente válido
    String idParam = request.getParameter("id");
    if (idParam == null || idParam.isEmpty()) {
        response.sendRedirect("gerir_carteira.jsp");
        return;
    }

    // Declaração de variáveis globais da página
    int idCliente = Integer.parseInt(idParam);
    String mensagem = "";
    String nomeCliente = "";
    String usernameCliente  = "";
    double saldoAtual = 0.0;
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = "Gerir Saldo";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs   = null;
%>

<%-- Carregar dados do cliente e saldo atual via GET --%>
<%
    if (request.getMethod().equalsIgnoreCase("GET")) {
        try {
            conn = connectBD();
            ps = conn.prepareStatement(
                "SELECT u.nome, u.username, c.saldo " +
                "FROM utilizador u " +
                "INNER JOIN carteira c ON u.id_utilizador = c.id_utilizador " +
                "WHERE u.id_utilizador = ?");
            ps.setInt(1, idCliente);
            rs = ps.executeQuery();

            // Se o cliente não existir, redirecionar para a listagem
            if (rs.next()) {
                nomeCliente = rs.getString("nome");
                usernameCliente = rs.getString("username");
                saldoAtual = rs.getDouble("saldo");
            } else {
                response.sendRedirect("gerir_carteira.jsp");
                return;
            }
        } catch (Exception e) {
            mensagem = "Erro ao carregar dados: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%-- Processar operação de saldo via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String operacao   = request.getParameter("operacao");
        String valorParam = request.getParameter("valor");

        try {
            double valor = Double.parseDouble(valorParam);

            if (valor <= 0) {
                mensagem = "O valor tem de ser maior que zero!";
            } else {
                conn = connectBD();

                // Carregar saldo atual e ID da carteira do cliente
                ps = conn.prepareStatement(
                    "SELECT c.saldo, c.id_carteira, u.nome, u.username " +
                    "FROM carteira c " +
                    "INNER JOIN utilizador u ON c.id_utilizador = u.id_utilizador " +
                    "WHERE c.id_utilizador = ?");
                ps.setInt(1, idCliente);
                rs = ps.executeQuery();

                if (rs.next()) {
                    saldoAtual = rs.getDouble("saldo");
                    int idCarteira  = rs.getInt("id_carteira");
                    nomeCliente = rs.getString("nome");
                    usernameCliente = rs.getString("username");
                    rs.close(); ps.close();

                    // Validar saldo suficiente para levantamento
                    if (operacao.equals("levantar") && valor > saldoAtual) {
                        mensagem = "Saldo insuficiente!";
                    } else {
                        // Calcular novo saldo consoante a operação
                        double novoSaldo = operacao.equals("adicionar") ? saldoAtual + valor : saldoAtual - valor;

                        // Atualizar saldo na carteira do cliente
                        ps = conn.prepareStatement(
                            "UPDATE carteira SET saldo=? WHERE id_utilizador=?");
                        ps.setDouble(1, novoSaldo);
                        ps.setInt(2, idCliente);
                        ps.executeUpdate(); ps.close();

                        // Registar operação no histórico de auditoria
                        ps = conn.prepareStatement(
                            "INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                            "VALUES (NOW(), ?, ?, ?, ?, ?)");
                        ps.setString(1, operacao.equals("adicionar") ? "adicionar_saldo" : "levantar_saldo");
                        ps.setDouble(2, valor);

                        // Levantar: origem = carteira do cliente, destino = NULL
                        // Adicionar: origem = NULL, destino = carteira do cliente
                        if (operacao.equals("levantar")) {
                            ps.setInt(3, idCarteira);
                            ps.setNull(4, java.sql.Types.INTEGER);
                        } else {
                            ps.setNull(3, java.sql.Types.INTEGER);
                            ps.setInt(4, idCarteira);
                        }
                        ps.setInt(5, idCliente);
                        ps.executeUpdate(); ps.close();

                        saldoAtual = novoSaldo;
                        mensagem = "Saldo atualizado com sucesso!";
                    }
                }
            }
        } catch (Exception e) {
            mensagem = "Erro ao atualizar saldo: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar à listagem de carteiras --%>
    <a class="link-voltar" href="gerir_carteira.jsp">Gerir Carteira</a>

    <h2>💳 Gerir Saldo — <%= nomeCliente %> (<%= usernameCliente %>)</h2>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("sucesso") ? "mensagem-sucesso" : "mensagem-erro" %>">
            <%= mensagem %>
        </div>
    <% } %>

    <%-- Saldo atual do cliente --%>
    <div class="carteira-saldo">
        <span class="carteira-saldo-label">Saldo Atual</span>
        <span class="carteira-saldo-valor"><%= String.format("%.2f", saldoAtual) %> €</span>
    </div>

    <%-- Formulário de adicionar saldo — igual ao da carteira.jsp --%>
    <h3>Adicionar Saldo</h3>
    <form method="POST" action="gerir_saldo.jsp?id=<%= idCliente %>" class="form-grupo">
        <input type="hidden" name="operacao" value="adicionar">
        <label>Valor a adicionar (€)</label>
        <input type="number" step="0.01" name="valor" min="0.01" placeholder="0.00" required>
        <br><br>
        <button type="submit">Adicionar</button>
    </form>

    <hr class="divisor">

    <%-- Formulário de levantar saldo — igual ao da carteira.jsp --%>
    <h3>Levantar Saldo</h3>
    <form method="POST" action="gerir_saldo.jsp?id=<%= idCliente %>" class="form-grupo">
        <input type="hidden" name="operacao" value="levantar">
        <label>Valor a levantar (€)</label>
        <input type="number" step="0.01" name="valor" min="0.01" placeholder="0.00" required>
        <br><br>
        <button type="submit">Levantar</button>
    </form>

</div>

<%@ include file="rodape.jsp" %>