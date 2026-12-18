<%@ page import="java.sql.Connection" %>
<%@ page import="java.sql.DriverManager" %>
<%@ page import="java.sql.SQLException" %>
<%!

    /*
     * Modulo de ligacao a base de dados FelixUberShop
     * Todas as ligacoes ao MySQL sao feitas exclusivamente por este modulo
     */

    private static final String DB_HOST     = "localhost:3306";
    private static final String DB_NAME     = "FelixUberShop";
    private static final String DB_USER     = "root";
    private static final String DB_PASSWORD = "";
    private static final String DB_CHARSET  = "utf8mb4";
    private static final String DB_URL      = "jdbc:mysql://" + DB_HOST + "/" + DB_NAME;

    /*
     * Funcao que cria e devolve uma ligacao a base de dados
     */
    public Connection connectBD() throws SQLException {
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("Driver JDBC do MySQL nao encontrado.");
        }
        return DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
    }
%>