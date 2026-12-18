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

    // Verificar se foi passado um ID de encomenda válido
    String idParam = request.getParameter("id");
    if (idParam == null || idParam.isEmpty()) {
        response.sendRedirect("gerir_encomendas.jsp");
        return;
    }

    // Declaração de variáveis globais da página
    int idEncomenda = Integer.parseInt(idParam);
    String mensagem = "";
    String identificador = "";
    String dataEncomenda = "";
    double valorTotal = 0;
    String estadoAtual = "";
    String nomeCliente = "";
    int idCliente = 0;
    int idCarteira = 0;
    String utilizadorLogado = (String) session.getAttribute("login");
    String pageTitle = "Editar Encomenda";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%-- Processar ações submetidas via POST --%>
<%
    if (request.getMethod().equalsIgnoreCase("POST")) {
        String acao = request.getParameter("acao");

        try {
            conn = connectBD();

            // Carregar estado atual e dados financeiros da encomenda
            ps = conn.prepareStatement(
                "SELECT e.estado, e.valor_total, e.id_utilizador, c.id_carteira " +
                "FROM encomenda e " +
                "INNER JOIN carteira c ON e.id_utilizador = c.id_utilizador " +
                "WHERE e.id_encomenda = ?");
            ps.setInt(1, idEncomenda);
            rs = ps.executeQuery();
            if (rs.next()) {
                estadoAtual = rs.getString("estado");
                valorTotal = rs.getDouble("valor_total");
                idCliente = rs.getInt("id_utilizador");
                idCarteira = rs.getInt("id_carteira");
            }
            rs.close(); ps.close();

            // Ação: mudar o estado da encomenda
            if (acao.equals("mudar_estado")) {
                String novoEstado = request.getParameter("novo_estado");

                // Atualizar o estado na base de dados
                ps = conn.prepareStatement(
                    "UPDATE encomenda SET estado=? WHERE id_encomenda=?");
                ps.setString(1, novoEstado);
                ps.setInt(2, idEncomenda);
                ps.executeUpdate(); ps.close();

                // Só devolve saldo se era ativa e passou a cancelada
                if (estadoAtual.equals("ativa") && novoEstado.equals("cancelada")) {

                    // Creditar saldo na carteira do cliente
                    ps = conn.prepareStatement(
                        "UPDATE carteira SET saldo=saldo+? WHERE id_utilizador=?");
                    ps.setDouble(1, valorTotal);
                    ps.setInt(2, idCliente);
                    ps.executeUpdate(); ps.close();

                    // Debitar saldo da carteira da loja
                    ps = conn.prepareStatement(
                        "UPDATE carteira SET saldo=saldo-? WHERE tipo='loja'");
                    ps.setDouble(1, valorTotal);
                    ps.executeUpdate(); ps.close();

                    // Obter ID da carteira da loja para o histórico
                    ps = conn.prepareStatement(
                        "SELECT id_carteira FROM carteira WHERE tipo='loja'");
                    rs = ps.executeQuery();
                    int idCarteiraLoja = 0;
                    if (rs.next()) idCarteiraLoja = rs.getInt("id_carteira");
                    rs.close(); ps.close();

                    // Registar a devolução no histórico de carteira
                    ps = conn.prepareStatement(
                        "INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                        "VALUES (NOW(), 'devolucao_encomenda', ?, ?, ?, ?)");
                    ps.setDouble(1, valorTotal);
                    ps.setInt(2, idCarteiraLoja);
                    ps.setInt(3, idCarteira);
                    ps.setInt(4, idCliente);
                    ps.executeUpdate(); ps.close();

                    mensagem = "Encomenda cancelada e saldo devolvido ao cliente!";
                } else {
                    mensagem = "Estado atualizado com sucesso!";
                }
                estadoAtual = novoEstado;

            // Ação: editar produtos — permitido em qualquer estado exceto cancelada
            } else if (acao.equals("editar") && !estadoAtual.equals("cancelada")) {
                String[] produtos = request.getParameterValues("id_produto");
                String[] quantidades = request.getParameterValues("quantidade");
                double novoValor = 0;
                double[] precos = new double[produtos.length];

                // Calcular novo valor total com base nas quantidades submetidas
                for (int i = 0; i < produtos.length; i++) {
                    int qty = Integer.parseInt(quantidades[i]);
                    if (qty <= 0) continue;
                    ps = conn.prepareStatement(
                        "SELECT preco FROM produto WHERE id_produto=?");
                    ps.setInt(1, Integer.parseInt(produtos[i]));
                    rs = ps.executeQuery();
                    if (rs.next()) {
                        precos[i]  = rs.getDouble("preco");
                        novoValor += precos[i] * qty;
                    }
                    rs.close(); ps.close();
                }

                if (novoValor <= 0) {
                    mensagem = "A encomenda tem de ter pelo menos um produto!";
                } else {
                    double diferenca = novoValor - valorTotal;

                    // Apagar todos os produtos atuais da encomenda
                    ps = conn.prepareStatement(
                        "DELETE FROM encomenda_produto WHERE id_encomenda=?");
                    ps.setInt(1, idEncomenda);
                    ps.executeUpdate(); ps.close();

                    // Reinserir os produtos com as novas quantidades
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

                    // Atualizar o valor total da encomenda
                    ps = conn.prepareStatement(
                        "UPDATE encomenda SET valor_total=? WHERE id_encomenda=?");
                    ps.setDouble(1, novoValor);
                    ps.setInt(2, idEncomenda);
                    ps.executeUpdate(); ps.close();

                    // Ajustar carteiras apenas se a encomenda já estava ativa (já foi paga)
                    if (estadoAtual.equals("ativa") || estadoAtual.equals("concluida")) {

                        // Debitar ou creditar a diferença na carteira do cliente
                        ps = conn.prepareStatement(
                            "UPDATE carteira SET saldo=saldo-? WHERE id_utilizador=?");
                        ps.setDouble(1, diferenca);
                        ps.setInt(2, idCliente);
                        ps.executeUpdate(); ps.close();

                        // Ajustar a carteira da loja no sentido oposto
                        ps = conn.prepareStatement(
                            "UPDATE carteira SET saldo=saldo+? WHERE tipo='loja'");
                        ps.setDouble(1, diferenca);
                        ps.executeUpdate(); ps.close();

                        // Obter ID da carteira da loja para o histórico
                        ps = conn.prepareStatement(
                            "SELECT id_carteira FROM carteira WHERE tipo='loja'");
                        rs = ps.executeQuery();
                        int idCarteiraLoja = 0;
                        if (rs.next()) idCarteiraLoja = rs.getInt("id_carteira");
                        rs.close(); ps.close();

                        // Registar o ajuste no histórico de carteira
                        ps = conn.prepareStatement(
                            "INSERT INTO historico_carteira (data_operacao, tipo_operacao, valor, id_carteira_origem, id_carteira_destino, id_utilizador) " +
                            "VALUES (NOW(), 'ajuste_encomenda', ?, ?, ?, ?)");
                        ps.setDouble(1, Math.abs(diferenca));
                        ps.setInt(2, diferenca >= 0 ? idCarteira : idCarteiraLoja);
                        ps.setInt(3, diferenca >= 0 ? idCarteiraLoja : idCarteira);
                        ps.setInt(4, idCliente);
                        ps.executeUpdate(); ps.close();
                    }

                    valorTotal = novoValor;
                    mensagem   = "Produtos atualizados com sucesso!";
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
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <a class="link-voltar" href="gerir_encomendas.jsp">Gerir Encomendas</a>

    <%-- Carregar dados atuais da encomenda para apresentação --%>
    <%
        try {
            conn = connectBD();
            ps = conn.prepareStatement(
                "SELECT e.identificador_unico, e.data_encomenda, e.valor_total, e.estado, " +
                "u.nome, u.username, e.id_utilizador " +
                "FROM encomenda e " +
                "INNER JOIN utilizador u ON e.id_utilizador = u.id_utilizador " +
                "WHERE e.id_encomenda = ?");
            ps.setInt(1, idEncomenda);
            rs = ps.executeQuery();
            if (rs.next()) {
                identificador = rs.getString("identificador_unico");
                dataEncomenda = rs.getString("data_encomenda");
                valorTotal = rs.getDouble("valor_total");
                estadoAtual = rs.getString("estado");
                nomeCliente = rs.getString("nome") + " (" + rs.getString("username") + ")";
                idCliente = rs.getInt("id_utilizador");
            }
        } catch (Exception e) {
            out.println("<div class='mensagem-erro'>Erro ao carregar encomenda: " + e.getMessage() + "</div>");
        } finally {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        }

        // Definir a classe do badge consoante o estado
        String badgeClass = "badge ";
        if (estadoAtual.equals("ativa")) badgeClass += "badge-ativa";
        else if (estadoAtual.equals("cancelada")) badgeClass += "badge-cancelada";
        else if (estadoAtual.equals("concluida")) badgeClass += "badge-entregue";
        else badgeClass += "badge-ativa";
    %>

    <h2>📦 Encomenda — <%= identificador %></h2>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
        <div class="<%= mensagem.contains("Erro") ? "mensagem-erro" : "mensagem-sucesso" %>">
            <%= mensagem %>
        </div>
    <% } %>

    <%-- Resumo da encomenda --%>
    <div class="form-secao" style="margin-bottom:24px; max-width:520px;">
        <h3>📋 Resumo</h3>
        <div style="display:grid; grid-template-columns:140px 1fr; gap:10px 16px; font-size:14px;">
            <span style="color:var(--texto-suave); font-weight:600;">Cliente</span>
            <span><%= nomeCliente %></span>
            <span style="color:var(--texto-suave); font-weight:600;">Data</span>
            <span><%= dataEncomenda %></span>
            <span style="color:var(--texto-suave); font-weight:600;">Valor Total</span>
            <span><strong><%= String.format("%.2f", valorTotal) %> €</strong></span>
            <span style="color:var(--texto-suave); font-weight:600;">Estado</span>
            <span><span class="<%= badgeClass %>"><%= estadoAtual %></span></span>
        </div>
    </div>

    <%-- Secção de produtos — editável em todos os estados exceto cancelada --%>
    <h3>🛒 Produtos</h3>

    <% if (!estadoAtual.equals("cancelada")) { %>

        <%-- Formulário de edição de produtos --%>
        <form method="POST" action="editar_encomenda.jsp?id=<%= idEncomenda %>">
            <input type="hidden" name="acao" value="editar">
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
                        // Listar todos os produtos ativos com a quantidade atual na encomenda
                        try {
                            conn = connectBD();
                            ps = conn.prepareStatement(
                                "SELECT p.id_produto, p.nome, p.preco, IFNULL(ep.quantidade, 0) AS quantidade " +
                                "FROM produto p " +
                                "LEFT JOIN encomenda_produto ep ON p.id_produto = ep.id_produto AND ep.id_encomenda = ? " +
                                "WHERE p.estado = 'ativo' ORDER BY p.nome ASC");
                            ps.setInt(1, idEncomenda);
                            rs = ps.executeQuery();
                            while (rs.next()) {
                                %>
                                <tr>
                                    <td>
                                        <input type="hidden" name="id_produto" value="<%= rs.getInt("id_produto") %>">
                                        <%= rs.getString("nome") %>
                                    </td>
                                    <td><%= String.format("%.2f", rs.getDouble("preco")) %> €</td>
                                    <td><input type="number" name="quantidade" value="<%= rs.getInt("quantidade") %>" min="0"></td>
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
                </tbody>
            </table>
            <div style="margin-top:16px;">
                <button type="submit">💾 Guardar Produtos</button>
            </div>
        </form>

    <% } else { %>

        <%-- Tabela só de leitura para encomendas canceladas --%>
        <table>
            <thead>
                <tr>
                    <th>Produto</th>
                    <th>Quantidade</th>
                    <th>Preço Unit.</th>
                    <th>Subtotal</th>
                </tr>
            </thead>
            <tbody>
                <%
                    // Listar os produtos sem possibilidade de edição
                    try {
                        conn = connectBD();
                        ps = conn.prepareStatement(
                            "SELECT p.nome, ep.quantidade, ep.preco_unitario " +
                            "FROM encomenda_produto ep " +
                            "INNER JOIN produto p ON ep.id_produto = p.id_produto " +
                            "WHERE ep.id_encomenda = ?");
                        ps.setInt(1, idEncomenda);
                        rs = ps.executeQuery();
                        while (rs.next()) {
                            double sub = rs.getInt("quantidade") * rs.getDouble("preco_unitario");
                %>
                <tr>
                    <td><%= rs.getString("nome") %></td>
                    <td><%= rs.getInt("quantidade") %></td>
                    <td><%= String.format("%.2f", rs.getDouble("preco_unitario")) %> €</td>
                    <td><strong><%= String.format("%.2f", sub) %> €</strong></td>
                </tr>
                <%
                        }
                    } catch (Exception e) {
                        out.println("<tr><td colspan='4' class='mensagem-erro'>Erro: " + e.getMessage() + "</td></tr>");
                    } finally {
                        if (rs != null) rs.close();
                        if (ps != null) ps.close();
                        if (conn != null) conn.close();
                    }
                %>
            </tbody>
        </table>

    <% } %>

    <%-- Secção de alteração de estado: apenas para encomendas ainda alteráveis --%>
    <% if (!estadoAtual.equals("cancelada") && !estadoAtual.equals("concluida")) { %>
        <div class="divisor"></div>
        <h3>🔄 Alterar Estado</h3>
        <form method="POST" action="editar_encomenda.jsp?id=<%= idEncomenda %>"
              style="display:flex; gap:12px; align-items:center; flex-wrap:wrap;">
            <input type="hidden" name="acao" value="mudar_estado">
            <select name="novo_estado">
                <%-- Opções disponíveis dependem do estado atual --%>

                <% if (estadoAtual.equals("ativa")) { %>
                    <option value="concluida">Concluída</option>
                    <option value="cancelada">Cancelada (devolve saldo)</option>
                <% } %>
            </select>
            <button type="submit">✅ Confirmar</button>
            <a href="gerir_encomendas.jsp" class="btn btn-secundario">Cancelar</a>
        </form>

    <%-- Encomenda cancelada ou concluída — sem mais ações disponíveis --%>
    <% } else { %>
        <div class="mensagem-sucesso" style="margin-top:24px;">
            Esta encomenda já não pode ser alterada — estado: <strong><%= estadoAtual %></strong>.
        </div>
    <% } %>

</div>

<%@ include file="rodape.jsp" %>