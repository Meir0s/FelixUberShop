<%@ page contentType="text/html; charset=UTF-8" %>
<%
    // Limpa todas as variáveis de sessão
    session.invalidate();
    
    // Redireciona para a página principal (que vamos criar a seguir)
    response.sendRedirect("index.jsp");
%>