open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "WorkerName"
    (Author.schema ~title:"WorkerName"
       ~description:
         "What a worker is called: one to forty lower-case letters, digits and \
          inner hyphens. It names one worker of a machine, its container \
          there, and its account at each knowledge base it serves, whose \
          issuer calls it by this name."
       ~type_:[ String ] ~pattern:"^[a-z0-9]([a-z0-9-]{0,38}[a-z0-9])?$" ())
