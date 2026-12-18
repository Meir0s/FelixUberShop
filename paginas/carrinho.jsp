<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page import="java.util.Date" %>
<%@ include file="../basedados/basedados.h" %>

<%
    // Proteção: apenas clientes autenticados podem aceder ao carrinho
    String pageTitle = "Carrinho";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta = (String) session.getAttribute("TipoConta");
    Integer idUtilizador = (Integer) session.getAttribute("id_utilizador");

    if (utilizadorLogado == null || tipoConta == null || !tipoConta.equals("cliente")) {
        response.sendRedirect("login.jsp");
        return;
    }

    // Variáveis globais da página
    String mensagem = "";
    String acao = request.getParameter("acao");

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Processar ações submetidas via POST --%>
<%
    if (acao != null) {
        try {
            conn = connectBD();

            // Ação: remover produto do carrinho
            if (acao.equals("remover_produto")) {
                int idEncomenda = Integer.parseInt(request.getParameter("id_encomenda"));
                int idProduto = Integer.parseInt(request.getParameter("id_produto"));

                ps = conn.prepareStatement(
                    "DELETE FROM encomenda_produto WHERE id_encomenda = ? AND id_produto = ?");
                ps.setInt(1, idEncomenda);
                ps.setInt(2, idProduto);
                ps.executeUpdate();
                ps.close();

                mensagem = "Produto removido do carrinho!";

            // Ação: alterar quantidade de um produto
            } else if (acao.equals("alterar_quantidade")) {
                int idEncomenda = Integer.parseInt(request.getParameter("id_encomenda"));
                int idProduto = Integer.parseInt(request.getParameter("id_produto"));
                int novaQtd = Integer.parseInt(request.getParameter("nova_quantidade"));

                if (novaQtd > 0) {
                    ps = conn.prepareStatement(
                        "UPDATE encomenda_produto SET quantidade = ? WHERE id_encomenda = ? AND id_produto = ?");
                    ps.setInt(1, novaQtd);
                    ps.setInt(2, idEncomenda);
                    ps.setInt(3, idProduto);
                    ps.executeUpdate();
                    ps.close();
                }

                mensagem = "Quantidade atualizada!";

            // Ação: confirmar e pagar encomenda
            } else if (acao.equals("confirmar")) {
                int idEncomenda = Integer.parseInt(request.getParameter("id_encomenda"));

                // Obter total da encomenda e dados da carteira do cliente
                ps = conn.prepareStatement(
                    "SELECT e.valor_total, c.id_carteira, c.saldo " +
                    "FROM encomenda e " +
                    "JOIN carteira c ON c.id_utilizador = e.id_utilizador " +
                    "WHERE e.id_encomenda = ? AND e.estado = 'pendente'");
                ps.setInt(1, idEncomenda);
                rs = ps.executeQuery();

                double total = 0;
                int idCarteiraCliente = 0;
                double saldoCliente = 0;

                if (rs.next()) {
                    total = rs.getDouble("valor_total");
                    idCarteiraCliente = rs.getInt("id_carteira");
                    saldoCliente = rs.getDouble("saldo");
                }
                rs.close();
                ps.close();

                // Obter carteira da loja
                ps = conn.prepareStatement(
                    "SELECT id_carteira FROM carteira WHERE tipo = 'loja'");
                rs = ps.executeQuery();

                int idCarteiraLoja = 0;
                if (rs.next()) {
                    idCarteiraLoja = rs.getInt("id_carteira");
                }
                rs.close();
                ps.close();

                // Validar saldo e efetuar pagamento
                if (saldoCliente >= total && total > 0) {
                    ps = conn.prepareStatement(
                        "UPDATE carteira SET saldo = saldo - ? WHERE id_carteira = ?");
                    ps.setDouble(1, total);
                    ps.setInt(2, idCarteiraCliente);
                    ps.executeUpdate();
                    ps.close();

                    ps = conn.prepareStatement(
                        "UPDATE carteira SET saldo = saldo + ? WHERE id_carteira = ?");
                    ps.setDouble(1, total);
                    ps.setInt(2, idCarteiraLoja);
                    ps.executeUpdate();
                    ps.close();

                    // Registo de auditoria
                    ps = conn.prepareStatement(
                        "INSERT INTO historico_carteira " +
                        "(data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                        "VALUES (NOW(), 'pagamento_encomenda', ?, ?, ?, ?)");
                    ps.setDouble(1, total);
                    ps.setInt(2, idCarteiraCliente);
                    ps.setInt(3, idCarteiraLoja);
                    ps.setInt(4, idUtilizador);
                    ps.executeUpdate();
                    ps.close();

                    // Gerar identificador único da encomenda
                    String dataAtual = new SimpleDateFormat("yyyyMMdd-HHmmss").format(new Date());
                    String idUnico = idUtilizador + "-" + dataAtual + "-" + total;

                    // Confirmar encomenda
                    ps = conn.prepareStatement(
                        "UPDATE encomenda SET estado = 'ativa', identificador_unico = ?, data_encomenda = NOW() " +
                        "WHERE id_encomenda = ?");
                    ps.setString(1, idUnico);
                    ps.setInt(2, idEncomenda);
                    ps.executeUpdate();
                    ps.close();

                    mensagem = "Encomenda confirmada! Código: " + idUnico;
                } else {
                    mensagem = "Saldo insuficiente para confirmar a encomenda!";
                }

            // Ação: limpar carrinho
            } else if (acao.equals("limpar")) {
                int idEncomenda = Integer.parseInt(request.getParameter("id_encomenda"));

                ps = conn.prepareStatement(
                    "DELETE FROM encomenda_produto WHERE id_encomenda = ?");
                ps.setInt(1, idEncomenda);
                ps.executeUpdate();
                ps.close();

                ps = conn.prepareStatement(
                    "DELETE FROM encomenda WHERE id_encomenda = ? AND estado = 'pendente'");
                ps.setInt(1, idEncomenda);
                ps.executeUpdate();
                ps.close();

                mensagem = "Carrinho esvaziado!";
            }

        } catch (Exception e) {
            mensagem = "Erro: " + e.getMessage();
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    }
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <a class="link-voltar" href="index.jsp">Página Inicial</a>

    <h2>🛒 O Meu Carrinho</h2>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("confirmada") || mensagem.contains("atualizada") || mensagem.contains("removido") || mensagem.contains("esvaziado") ? "mensagem-sucesso" : "mensagem-erro" %>">
            <%= mensagem %>
        </div>
    <% } %>

    <%-- Carregar a encomenda pendente do cliente --%>
    <%
        try {
            conn = connectBD();

            ps = conn.prepareStatement(
                "SELECT * FROM encomenda WHERE id_utilizador = ? AND estado = 'pendente'");
            ps.setInt(1, idUtilizador);
            rs = ps.executeQuery();

            if (rs.next()) {
                int idCarrinho = rs.getInt("id_encomenda");
                double valorTotal = rs.getDouble("valor_total");
                rs.close();
                ps.close();

                if (valorTotal == 0) {
    %>
                    <%-- Estado vazio --%>
                    <div class="carrinho-vazio">
                        <span class="carrinho-vazio-icon">🛒</span>
                        <p>O seu carrinho ficou vazio.</p>
                        <a href="index.jsp" class="btn">Ver Produtos</a>
                    </div>
    <%
                } else {
                    // Listar produtos do carrinho com promoção aplicada
                    ps = conn.prepareStatement(
                        "SELECT ep.id_produto, p.nome, ep.quantidade, ep.preco_unitario, " +
                        "prc.percentagem AS desconto, prc.id_promocao " +
                        "FROM encomenda_produto ep " +
                        "JOIN produto p ON ep.id_produto = p.id_produto " +
                        "LEFT JOIN promocao prc ON prc.id_produto = p.id_produto AND prc.estado = 'ativa' " +
                        "WHERE ep.id_encomenda = ?");
                    ps.setInt(1, idCarrinho);
                    rs = ps.executeQuery();
    %>
                    <%-- Tabela de produtos --%>
                    <table>
                        <thead>
                            <tr>
                                <th>Produto</th>
                                <th>Preço Unit.</th>
                                <th>Promoção</th>
                                <th>Quantidade</th>
                                <th>Subtotal</th>
                                <th>Remover</th>
                            </tr>
                        </thead>
                        <tbody>
                            <%
                                while (rs.next()) {
                                    int idProduto = rs.getInt("id_produto");
                                    String nomeProduto = rs.getString("nome");
                                    int qtd = rs.getInt("quantidade");
                                    double precoU = rs.getDouble("preco_unitario");
                                    Double desconto = rs.getObject("desconto") != null ? rs.getDouble("desconto") : null;
                                    double precoFinalUnit = (desconto != null) ? precoU * (1 - (desconto / 100)) : precoU;
                                    double sub = precoFinalUnit * qtd;
                            %>
                            <tr>
                                <td><strong><%= nomeProduto %></strong></td>
                                <td>
                                    <% if (desconto != null) { %>
                                        <span style="text-decoration:line-through; color:var(--texto-suave);"><%= String.format("%.2f", precoU) %> €</span><br>
                                        <strong><%= String.format("%.2f", precoFinalUnit) %> €</strong>
                                    <% } else { %>
                                        <%= String.format("%.2f", precoU) %> €
                                    <% } %>
                                </td>
                                <td>
                                    <% if (desconto != null) { %>
                                        <span class="badge badge-ativa"><%= String.format("%.0f", desconto) %>%</span>
                                    <% } else { %>
                                        —
                                    <% } %>
                                </td>
                                <td>
                                    <%-- Formulário para alterar a quantidade --%>
                                    <form method="POST" action="carrinho.jsp" style="display:inline;">
                                        <input type="hidden" name="acao" value="alterar_quantidade">
                                        <input type="hidden" name="id_encomenda" value="<%= idCarrinho %>">
                                        <input type="hidden" name="id_produto" value="<%= idProduto %>">
                                        <input type="number" name="nova_quantidade" min="1" value="<%= qtd %>" required>
                                        <button type="submit">Alterar</button>
                                    </form>
                                </td>
                                <td><strong><%= String.format("%.2f", sub) %> €</strong></td>
                                <td>
                                    <%-- Formulário para remover o produto --%>
                                    <form method="POST" action="carrinho.jsp" style="display:inline;">
                                        <input type="hidden" name="acao" value="remover_produto">
                                        <input type="hidden" name="id_encomenda" value="<%= idCarrinho %>">
                                        <input type="hidden" name="id_produto" value="<%= idProduto %>">
                                        <button type="submit" class="btn-remover" title="Remover">✕</button>
                                    </form>
                                </td>
                            </tr>
                            <%
                                }
                                rs.close();
                                ps.close();
                            %>
                        </tbody>
                    </table>

                    <%-- Total da encomenda --%>
                    <div class="carrinho-total">
                        <span class="carrinho-total-label">Total a pagar</span>
                        <span class="carrinho-total-valor"><%= String.format("%.2f", valorTotal) %> €</span>
                    </div>

                    <%-- Ações principais --%>
                    <div class="carrinho-acoes">
                        <form method="POST" action="carrinho.jsp" style="display:inline;">
                            <input type="hidden" name="acao" value="confirmar">
                            <input type="hidden" name="id_encomenda" value="<%= idCarrinho %>">
                            <button type="submit">✔️ Confirmar e Pagar</button>
                        </form>

                        <form method="POST" action="carrinho.jsp" style="display:inline;">
                            <input type="hidden" name="acao" value="limpar">
                            <input type="hidden" name="id_encomenda" value="<%= idCarrinho %>">
                            <button type="submit" class="btn-perigo">🗑️ Limpar Tudo</button>
                        </form>
                    </div>
    <%
                }

            } else {
                rs.close();
                ps.close();
    %>
                <%-- Carrinho sem encomenda pendente --%>
                <div class="carrinho-vazio">
                    <span class="carrinho-vazio-icon">🛒</span>
                    <p>O seu carrinho está vazio.</p>
                    <a href="index.jsp" class="btn">Ver Produtos</a>
                </div>
    <%
            }
        } catch (Exception e) {
            out.println("<p class='mensagem-erro'>Erro a carregar o carrinho: " + e.getMessage() + "</p>");
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }
    %>

</div>

<%@ include file="rodape.jsp" %>