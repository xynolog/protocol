open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "MemoryLimit"
    (Author.schema ~title:"MemoryLimit"
       ~description:
         "The memory ceiling: a whole number of gigabytes or megabytes, `8G` \
          or `512M`."
       ~type_:[ String ] ~pattern:"^[1-9][0-9]*[GM]$" ())
