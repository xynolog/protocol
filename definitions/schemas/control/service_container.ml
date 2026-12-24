open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceContainer"
    (Author.schema ~title:"ServiceContainer"
       ~description:
         "The container a service runs in, as the launcher recorded it when it \
          started it: not as the stack's documents describe it now, which may \
          have changed since. These four members are all that is said of it. \
          The launcher passes secrets in a container's environment, so no \
          answer holds its environment, its mounts or its arguments."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:"The container's name, as its runtime lists it."
               ~type_:[ String ] ~min_length:1 () );
           ( "image",
             Author.schema ~ref_:(Author.ref Image.v)
               ~description:
                 "The image it was started from, with its digest when the \
                  launcher was given one or verified one."
               () );
           ( "memory",
             Author.schema
               ~ref_:(Author.ref Memory_limit.v)
               ~description:"The most memory it may use." () );
           ( "startedAt",
             Author.schema ~description:"When the launcher recorded its start."
               ~type_:[ String ] ~format:Date_time () );
         ]
       ~required:[ "name"; "image"; "memory"; "startedAt" ]
       ~additional_properties:(Boolean_schema false) ())
