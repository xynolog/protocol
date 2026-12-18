open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "Neo4jUri"
    (Author.schema
       ~description:
         "Where a Neo4j listens, and how it is reached: the scheme picks the \
          connection. `bolt://` is Bolt (`bolt://host:7687`); `bolt+s://` is \
          Bolt encrypted, with the server's certificate verified. There is no \
          `bolt+ssc://`: a server's certificate is verified or the connection \
          is refused, since encryption to a server nobody verified proves \
          nothing about who answers. A private certificate authority is \
          trusted through the system certificates of the container that \
          connects. `http://` or `https://` is the server's Query API \
          (`http://host:7474`). The Python Weaver and Librarian speak Bolt \
          only, and refuse an HTTP address when they start."
       ~type_:[ String ] ~pattern:"^(bolt|bolt\\+s|http|https)://\\S+$" ())
