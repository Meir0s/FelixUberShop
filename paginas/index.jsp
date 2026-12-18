<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ include file="../basedados/basedados.h" %>


<%
    /*
     * Inicializacao — variaveis de sessao, filtros e ordenacao do catalogo.
     * Utilizado em toda a pagina para controlo de acesso e listagem de produtos.
     */
    String pageTitle = "Início";
    String utilizadorLogado = (String) session.getAttribute("login");
    String tipoConta = (String) session.getAttribute("TipoConta");
    Integer idUtilizador = (Integer) session.getAttribute("id_utilizador");

    String mensagem = "";
    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    String ordem = request.getParameter("ordem");
    String pesquisa = request.getParameter("pesquisa");
    if (ordem == null) ordem = "nome_asc";
    if (pesquisa == null) pesquisa = "";

    String orderBy;
    if (ordem.equals("nome_asc"))        orderBy = "nome ASC";
    else if (ordem.equals("nome_desc"))  orderBy = "nome DESC";
    else if (ordem.equals("preco_asc"))  orderBy = "preco ASC";
    else if (ordem.equals("preco_desc")) orderBy = "preco DESC";
    else                                 orderBy = "nome ASC";
%>


<%-- Processar adicionar ao carrinho --%>
<%
    /*
     * ACAO: ADICIONAR AO CARRINHO
     * Verifica se ja existe um carrinho pendente para o cliente.
     * Se existir, soma a quantidade; se nao, cria um novo carrinho e insere o produto.
     * No final recalcula o valor total da encomenda pendente.
     */
    String acao = request.getParameter("acao");
    if (acao != null && acao.equals("adicionar_carrinho") && idUtilizador != null) {
        int idProduto = Integer.parseInt(request.getParameter("id_produto"));
        int quantidade = Integer.parseInt(request.getParameter("quantidade"));

        try {
            conn = connectBD();

            /* Ir buscar o preco atual do produto */
            ps = conn.prepareStatement(
                "SELECT preco FROM produto WHERE id_produto = ?");
            ps.setInt(1, idProduto);
            rs = ps.executeQuery();
            double preco = 0;
            if (rs.next()) preco = rs.getDouble("preco");
            rs.close(); ps.close();

            /* Verificar se ja existe um carrinho pendente para este cliente */
            ps = conn.prepareStatement(
                "SELECT id_encomenda FROM encomenda WHERE id_utilizador = ? AND estado = 'pendente'");
            ps.setInt(1, idUtilizador);
            rs = ps.executeQuery();
            int idCarrinho = 0;

            if (rs.next()) {
                /* Carrinho ja existe — reutilizar */
                idCarrinho = rs.getInt("id_encomenda");
                rs.close(); ps.close();
            } else {
                /* Criar novo carrinho com identificador temporario */
                rs.close(); ps.close();
                String idTemp = "CART-" + idUtilizador + "-" + System.currentTimeMillis();
                ps = conn.prepareStatement(
                    "INSERT INTO encomenda (identificador_unico, data_encomenda, valor_total, estado, id_utilizador) " +
                    "VALUES (?, NOW(), 0, 'pendente', ?)",
                    Statement.RETURN_GENERATED_KEYS);
                ps.setString(1, idTemp);
                ps.setInt(2, idUtilizador);
                ps.executeUpdate();
                rs = ps.getGeneratedKeys();
                if (rs.next()) idCarrinho = rs.getInt(1);
                rs.close(); ps.close();
            }

            /* Verificar se o produto ja existe no carrinho */
            ps = conn.prepareStatement(
                "SELECT quantidade FROM encomenda_produto WHERE id_encomenda = ? AND id_produto = ?");
            ps.setInt(1, idCarrinho);
            ps.setInt(2, idProduto);
            rs = ps.executeQuery();

            if (rs.next()) {
                /* Produto ja existe — somar quantidade */
                int qtdAtual = rs.getInt("quantidade");
                rs.close(); ps.close();
                ps = conn.prepareStatement(
                    "UPDATE encomenda_produto SET quantidade = ? WHERE id_encomenda = ? AND id_produto = ?");
                ps.setInt(1, qtdAtual + quantidade);
                ps.setInt(2, idCarrinho);
                ps.setInt(3, idProduto);
                ps.executeUpdate(); ps.close();
            } else {
                /* Produto novo — inserir no carrinho */
                rs.close(); ps.close();
                ps = conn.prepareStatement(
                    "INSERT INTO encomenda_produto (id_encomenda, id_produto, quantidade, preco_unitario) " +
                    "VALUES (?, ?, ?, ?)");
                ps.setInt(1, idCarrinho);
                ps.setInt(2, idProduto);
                ps.setInt(3, quantidade);
                ps.setDouble(4, preco);
                ps.executeUpdate(); ps.close();
            }

            /* Recalcular valor total do carrinho */
            ps = conn.prepareStatement(
                "UPDATE encomenda SET valor_total = " +
                "(SELECT COALESCE(SUM(quantidade * preco_unitario), 0) FROM encomenda_produto WHERE id_encomenda = ?) " +
                "WHERE id_encomenda = ?");
            ps.setInt(1, idCarrinho);
            ps.setInt(2, idCarrinho);
            ps.executeUpdate(); ps.close();

            mensagem = "Produto adicionado ao carrinho com sucesso!";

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

    <%-- Alertas de promocoes ativas --%>
    <%
        /*
         * ALERTAS E PROMOCOES
         * Vai buscar promocoes com estado 'ativa' e apresenta-as no topo da pagina.
         * A zona de alertas so e mostrada se existir pelo menos uma promocao ativa.
         */
        Connection connAlert = null;
        PreparedStatement psAlert = null;
        ResultSet rsAlert = null;
        try {
            connAlert = connectBD();
            psAlert = connAlert.prepareStatement(
                "SELECT titulo, descricao FROM promocao WHERE estado = 'ativa'");
            rsAlert = psAlert.executeQuery();
            if (rsAlert.next()) {
    %>
    <div class="alerta-promocoes">
        <h3>⚠️ Alertas e Promoções</h3>
        <ul>
            <% do { %>
            <li><strong><%= rsAlert.getString("titulo") %></strong>: <%= rsAlert.getString("descricao") %></li>
            <% } while (rsAlert.next()); %>
        </ul>
    </div>
    <%
            }
        } catch (Exception e) {
            out.println("<p class='mensagem-erro'>Erro ao carregar alertas: " + e.getMessage() + "</p>");
        } finally {
            if (rsAlert != null) rsAlert.close();
            if (psAlert != null) psAlert.close();
            if (connAlert != null) connAlert.close();
        }
    %>

    <%-- Mensagem de feedback ao utilizador --%>
    <% if (!mensagem.isEmpty()) { %>
    <div class="mensagem-sucesso"><%= mensagem %></div>
    <% } %>

    <h2>Catálogo de Produtos</h2>

    <%-- Formulario de pesquisa e ordenacao --%>
    <form method="GET" action="index.jsp" class="form-filtros">
        Nome:
        <input type="text" name="pesquisa" value="<%= pesquisa %>" placeholder="Nome do produto...">
        &nbsp;
        Ordenar:
        <select name="ordem">
            <option value="nome_asc"   <%= ordem.equals("nome_asc")   ? "selected" : "" %>>Nome (A-Z)</option>
            <option value="nome_desc"  <%= ordem.equals("nome_desc")  ? "selected" : "" %>>Nome (Z-A)</option>
            <option value="preco_asc"  <%= ordem.equals("preco_asc")  ? "selected" : "" %>>Preço (menor)</option>
            <option value="preco_desc" <%= ordem.equals("preco_desc") ? "selected" : "" %>>Preço (maior)</option>
        </select>
        &nbsp;<button type="submit">Pesquisar</button>
        &nbsp;<a href="index.jsp" class="btn btn-secundario">Limpar</a>
    </form>
    <br>

    <%-- Tabela de produtos --%>
    <table>
        <tr>
            <th>Nome</th>
            <th>Descrição</th>
            <th>Preço</th>
            <th>Ação</th>
        </tr>
        <%
            /*
             * LISTAGEM DE PRODUTOS
             * Lista os produtos ativos filtrados pelo nome e ordenados pelo criterio escolhido.
             * Clientes autenticados podem adicionar ao carrinho.
             * Visitantes veem um link para login.
             * Admins e funcionarios veem apenas um traco.
             */
            try {
                conn = connectBD();
                ps = conn.prepareStatement(
                    "SELECT id_produto, nome, descricao, preco FROM produto " +
                    "WHERE estado = 'ativo' AND nome LIKE ? ORDER BY " + orderBy);
                ps.setString(1, "%" + pesquisa + "%");
                rs = ps.executeQuery();

                int count = 0;
                while (rs.next()) {
                    count++;
                    %>
                    <tr>
                        <td><strong><%= rs.getString("nome") %></strong></td>
                        <td><%= rs.getString("descricao") %></td>
                        <td><strong><%= String.format("%.2f", rs.getDouble("preco")) %> €</strong></td>
                        <td>
                            <% if (utilizadorLogado != null && tipoConta.equals("cliente")) { %>
                            <%-- Formulario para adicionar o produto ao carrinho --%>
                            <form method="POST" action="index.jsp" style="display:inline;">
                                <input type="hidden" name="acao" value="adicionar_carrinho">
                                <input type="hidden" name="id_produto" value="<%= rs.getInt("id_produto") %>">
                                <input type="number" name="quantidade" min="1" value="1" style="width:55px;">
                                <button type="submit">Adicionar 🛒</button>
                            </form>
                            <% } else if (utilizadorLogado == null) { %>
                            <a href="login.jsp">Faça login para comprar</a>
                            <% } else { %>
                            <span>—</span>
                            <% } %>
                        </td>
                    </tr>
                    <%
                }
                if (count == 0) {
                    %>
                    <tr>
                        <td colspan="4" style="text-align:center;">Nenhum produto encontrado na mercearia.</td>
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
    </table>
</div>


<%@ include file="rodape.jsp" %>