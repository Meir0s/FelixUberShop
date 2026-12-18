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
    String pageTitle = "Gestão de Utilizadores";

    // Mensagem de feedback vinda de outra página
    String msg = request.getParameter("msg");
    if (msg == null) msg = "";

    // Obter parâmetros de filtro
    String filtroNome = request.getParameter("filtroNome");
    String filtroPerfil = request.getParameter("filtroPerfil");
    String filtroEstado = request.getParameter("filtroEstado");
    if (filtroNome == null) filtroNome = "";
    if (filtroPerfil == null) filtroPerfil = "";
    if (filtroEstado == null) filtroEstado = "";

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
%>

<%@ include file="cabecalho.jsp" %>

<div class="container">

    <%-- Link de voltar ao dashboard --%>
    <a class="link-voltar" href="admin_dashboard.jsp">Dashboard</a>

    <h2>👥 Gestão de Utilizadores</h2>

    <%-- Mensagem de feedback vinda de redirecionamento --%>
    <% if (!msg.isEmpty()) { %>
        <div class="mensagem-sucesso"><%= msg %></div>
    <% } %>

    <%-- Formulário de filtros --%>
    <form method="GET" action="admin_utilizadores.jsp" class="form-filtros" style="align-items:flex-end;">

        <div style="display:flex; flex-direction:column; gap:4px;">
            <label>Utilizador</label>
            <input type="text" name="filtroNome" value="<%= filtroNome %>" placeholder="Nome ou username...">
        </div>

        <div style="display:flex; flex-direction:column; gap:4px;">
            <label>Perfil</label>
            <select name="filtroPerfil">
                <option value="">Todos</option>
                <option value="cliente" <%= filtroPerfil.equals("cliente") ? "selected" : "" %>>Cliente</option>
                <option value="funcionario" <%= filtroPerfil.equals("funcionario") ? "selected" : "" %>>Funcionário</option>
                <option value="admin" <%= filtroPerfil.equals("admin") ? "selected" : "" %>>Admin</option>
            </select>
        </div>

        <div style="display:flex; flex-direction:column; gap:4px;">
            <label>Estado</label>
            <select name="filtroEstado">
                <option value="">Todos</option>
                <option value="ativo" <%= filtroEstado.equals("ativo") ? "selected" : "" %>>Ativo</option>
                <option value="inativo" <%= filtroEstado.equals("inativo") ? "selected" : "" %>>Inativo</option>
            </select>
        </div>

        <button type="submit">🔍 Pesquisar</button>
        <a href="admin_utilizadores.jsp" class="btn btn-secundario">Limpar</a>
        <a href="admin_utilizador_form.jsp" class="btn">+ Novo Utilizador</a>

    </form>

    <%-- Tabela de listagem de utilizadores --%>
    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Nome</th>
                <th>Username</th>
                <th>Email</th>
                <th>Perfil</th>
                <th>Estado</th>
                <th>Ações</th>
            </tr>
        </thead>
        <tbody>
            <%
                try {
                    conn = connectBD();

                    // Query com filtros opcionais por nome/username, perfil e estado
                    String sql = "SELECT * FROM utilizador WHERE (nome LIKE ? OR username LIKE ?) ";
                    if (!filtroPerfil.isEmpty()) sql += "AND perfil = ? ";
                    if (!filtroEstado.isEmpty()) sql += "AND estado = ? ";
                    sql += "ORDER BY nome ASC";

                    ps = conn.prepareStatement(sql);
                    ps.setString(1, "%" + filtroNome + "%");
                    ps.setString(2, "%" + filtroNome + "%");

                    int paramIndex = 3;
                    if (!filtroPerfil.isEmpty()) ps.setString(paramIndex++, filtroPerfil);
                    if (!filtroEstado.isEmpty()) ps.setString(paramIndex++, filtroEstado);

                    rs = ps.executeQuery();
                    int count = 0;

                    while (rs.next()) {
                        count++;
                        String estado = rs.getString("estado");
                        String perfil = rs.getString("perfil");
                        %>
                        <tr>
                            <td><%= rs.getInt("id_utilizador") %></td>
                            <td><strong><%= rs.getString("nome") %></strong></td>
                            <td style="color:var(--texto-suave);"><%= rs.getString("username") %></td>
                            <td style="color:var(--texto-suave); font-size:13px;"><%= rs.getString("email") %></td>
                            <td>
                                <span class="badge <%= perfil.equals("admin") ? "badge-entregue" : perfil.equals("funcionario") ? "badge-ativa" : "" %>"
                                    style="<%= perfil.equals("cliente") ? "background:var(--cinza-claro); color:var(--texto-suave); border:1px solid var(--cinza-borda);" : "" %>">
                                    <%= perfil %>
                                </span>
                            </td>
                            <td>
                                <span class="badge <%= estado.equals("ativo") ? "badge-ativa" : "badge-cancelada" %>">
                                    <%= estado %>
                                </span>
                            </td>
                            <td>
                                <a href="admin_utilizador_form.jsp?id=<%= rs.getInt("id_utilizador") %>" class="btn btn-secundario" style="padding:6px 12px; font-size:13px;">
                                    ✏️ Editar
                                </a>
                            </td>
                        </tr>
                        <%
                                }
                    // Mensagem quando não há resultados
                    if (count == 0) {
                        %>
                        <tr>
                            <td colspan="7" style="text-align:center; color:var(--texto-suave); padding:40px;">
                                Nenhum utilizador encontrado.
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