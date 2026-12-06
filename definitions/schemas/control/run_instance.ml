open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RunInstance"
    (Author.schema ~title:"RunInstance"
       ~description:
         "A run's instance, by the name its caller gave it: unique among the \
          target's instances that run on this machine. A second dispatcher \
          beside the first is another instance. The launcher names the \
          instance's container from the target's key and this name."
       ~type_:[ String ] ~pattern:"^[a-z0-9]+(-[a-z0-9]+)*$" ())
