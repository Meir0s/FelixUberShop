<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page import="java.util.Date" %>
<%@ include file="../basedados/basedados.h" %>
<%
    // Proteção: apenas admin e funcionario acedem a esta página
    String tipoConta = (String) session.getAttribute("TipoConta");
    if (tipoConta == null || (!tipoConta.equals("admin") && !tipoConta.equals("funcionario"))) {
        response.sendRedirect("login.jsp");
        return;
    }
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = "Nova Encomenda";

    String mensagem = "";
    int idCliente = 0;

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Processar criação de nova encomenda via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String idClienteParam = request.getParameter("id_cliente");
        String[] produtos = request.getParameterValues("id_produto");
        String[] quantidades = request.getParameterValues("quantidade");

        // Validar se foi selecionado um cliente
        if (idClienteParam == null || idClienteParam.isEmpty()) {
            mensagem = "Seleciona um cliente!";

        // Validar se foram enviados produtos
        } else if (produtos == null) {
            mensagem = "Seleciona pelo menos um produto!";

        } else {
            idCliente = Integer.parseInt(idClienteParam);

            try {
                conn = connectBD();

                // Calcular o valor total com base nas quantidades submetidas
                double valorTotal = 0;
                double[] precos = new double[produtos.length];

                for (int i = 0; i < produtos.length; i++) {
                    int qty = Integer.parseInt(quantidades[i]);
                    if (qty <= 0) continue;
                    ps = conn.prepareStatement(
                        "SELECT preco FROM produto WHERE id_produto=?");
                    ps.setInt(1, Integer.parseInt(produtos[i]));
                    rs = ps.executeQuery();
                    if (rs.next()) {
                        precos[i] = rs.getDouble("preco");
                        valorTotal += precos[i] * qty;
                    }
                    rs.close(); ps.close();
                }

                if (valorTotal <= 0) {
                    mensagem = "Seleciona pelo menos um produto com quantidade válida!";
                } else {

                    // Verificar saldo disponível na carteira do cliente
                    ps = conn.prepareStatement(
                        "SELECT saldo, id_carteira FROM carteira WHERE id_utilizador=?");
                    ps.setInt(1, idCliente);
                    rs = ps.executeQuery();
                    double saldoCliente = 0;
                    int idCarteira = 0;
                    if (rs.next()) {
                        saldoCliente = rs.getDouble("saldo");
                        idCarteira = rs.getInt("id_carteira");
                    }
                    rs.close(); ps.close();

                    if (saldoCliente < valorTotal) {
                        mensagem = "Saldo insuficiente! Saldo atual do cliente: " + String.format("%.2f", saldoCliente) + " €";
                    } else {

                        // Gerar identificador único para a encomenda
                        String dataAtual = new SimpleDateFormat("yyyy-MM-dd").format(new Date());
                        String identificador = idCliente + "-" + dataAtual + "-" + String.format("%.2f", valorTotal);

                        // Inserir a encomenda com estado ativo
                        ps = conn.prepareStatement(
                            "INSERT INTO encomenda (identificador_unico, data_encomenda, valor_total, estado, id_utilizador) " +
                            "VALUES (?, NOW(), ?, 'ativa', ?)",
                            PreparedStatement.RETURN_GENERATED_KEYS);
                        ps.setString(1, identificador);
                        ps.setDouble(2, valorTotal);
                        ps.setInt(3, idCliente);
                        ps.executeUpdate();
                        rs = ps.getGeneratedKeys();
                        int idEncomenda = 0;
                        if (rs.next()) idEncomenda = rs.getInt(1);
                        rs.close(); ps.close();

                        // Inserir os produtos associados à encomenda
                        for (int i = 0; i < produtos.length; i++) {
                            int qty = Integer.parseInt(quantidades[i]);
                            if (qty <= 0) continue;
                            ps = conn.prepareStatement(
                                "INSERT INTO encomenda_produto (id_encomenda, id_produto, quantidade, preco_unitario) " +
                                "VALUES (?,?,?,?)");
                            ps.setInt(1, idEncomenda);
                            ps.setInt(2, Integer.parseInt(produtos[i]));
                            ps.setInt(3, qty);
                            ps.setDouble(4, precos[i]);
                            ps.executeUpdate(); ps.close();
                        }

                        // Debitar o valor total da carteira do cliente
                        ps = conn.prepareStatement(
                            "UPDATE carteira SET saldo=saldo-? WHERE id_utilizador=?");
                        ps.setDouble(1, valorTotal);
                        ps.setInt(2, idCliente);
                        ps.executeUpdate(); ps.close();

                        // Creditar o valor total na carteira da loja
                        ps = conn.prepareStatement(
                            "UPDATE carteira SET saldo=saldo+? WHERE tipo='loja'");
                        ps.setDouble(1, valorTotal);
                        ps.executeUpdate(); ps.close();

                        // Obter o ID da carteira da loja para o histórico
                        ps = conn.prepareStatement(
                            "SELECT id_carteira FROM carteira WHERE tipo='loja'");
                        rs = ps.executeQuery();
                        int idCarteiraLoja = 0;
                        if (rs.next()) idCarteiraLoja = rs.getInt("id_carteira");
                        rs.close(); ps.close();

                        // Registar o pagamento no histórico de carteira
                        ps = conn.prepareStatement(
                            "INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                            "VALUES (NOW(), 'pagamento_encomenda', ?, ?, ?, ?)");
                        ps.setDouble(1, valorTotal);
                        ps.setInt(2, idCarteira);
                        ps.setInt(3, idCarteiraLoja);
                        ps.setInt(4, idCliente);
                        ps.executeUpdate(); ps.close();

                        mensagem = "Encomenda criada com sucesso! Referência: " + identificador;
                    }
                }
            } catch (Exception e) {
                mensagem = "Erro: " + e.getMessage();
            } finally {
                if (rs != null) rs.close();
                if (ps != null) ps.close();
                if (conn != null) conn.close();
            }
        }
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar às encomendas --%>
    <a class="link-voltar" href="gerir_encomendas.jsp">Gerir Encomendas</a>

    <h2>➕ Nova Encomenda</h2>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("Erro") || mensagem.contains("insuficiente") || mensagem.contains("Seleciona") ? "mensagem-erro" : "mensagem-sucesso" %>">
            <%= mensagem %>
        </div>
    <% } %>

    <%-- Formulário de criação de encomenda --%>
    <form method="POST" action="nova_encomenda.jsp" class="form-perfil">

        <%-- Secção de seleção de cliente --%>
        <div class="form-secao">
            <h3>👤 Cliente</h3>
            <div class="form-campo">
                <label>Selecionar Cliente</label>
                <select name="id_cliente" required>
                    <option value="">-- Seleciona um cliente --</option>
                    <%
                        // Listar todos os clientes ativos com o saldo disponível
                        try {
                            conn = connectBD();
                            ps = conn.prepareStatement(
                                "SELECT u.id_utilizador, u.nome, u.username, c.saldo " +
                                "FROM utilizador u " +
                                "INNER JOIN carteira c ON u.id_utilizador = c.id_utilizador " +
                                "WHERE u.perfil = 'cliente' AND u.estado = 'ativo' " +
                                "ORDER BY u.nome ASC");
                            rs = ps.executeQuery();
                            while (rs.next()) {
                                int id = rs.getInt("id_utilizador");
                                %>
                                <option value="<%= id %>" <%= id == idCliente ? "selected" : "" %>>
                                    <%= rs.getString("nome") %> (<%= rs.getString("username") %>) — Saldo: <%= String.format("%.2f", rs.getDouble("saldo")) %> €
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
        </div>

        <%-- Secção de seleção de produtos --%>
        <div class="form-secao">
            <h3>🛒 Produtos</h3>
            <table>
                <thead>
                    <tr>
                        <th>Produto</th>
                        <th>Preço Unit.</th>
                        <th>Quantidade</th>
                    </tr>
                </thead>
                <tbody>
                    <%
                        // Listar todos os produtos ativos para seleção
                        try {
                            conn = connectBD();
                            ps = conn.prepareStatement(
                                "SELECT id_produto, nome, preco FROM produto WHERE estado='ativo' ORDER BY nome ASC");
                            rs = ps.executeQuery();
                            while (rs.next()) {
                                %>
                                <tr>
                                    <td>
                                        <input type="hidden" name="id_produto" value="<%= rs.getInt("id_produto") %>">
                                        <%= rs.getString("nome") %>
                                    </td>
                                    <td><%= String.format("%.2f", rs.getDouble("preco")) %> €</td>
                                    <td><input type="number" name="quantidade" value="0" min="0"></td>
                                </tr>
                                <%
                            }
                        } catch (Exception e) {
                            /* erro silencioso na tabela */
                        } finally {
                            if (rs != null) rs.close();
                            if (ps != null) ps.close();
                            if (conn != null) conn.close();
                        }
                    %>
                </tbody>
            </table>
        </div>

        <%-- Botões de ação --%>
        <button type="submit">✅ Criar Encomenda</button>
        <a href="gerir_encomendas.jsp" class="btn btn-secundario">Cancelar</a>

    </form>

</div>

<%@ include file="rodape.jsp" %>