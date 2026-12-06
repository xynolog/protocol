open Xynolog_protocol_schema

let v =
  Author.schema_file "follower" "FollowerFollowing"
    (Author.schema
       ~description:
         "How far a follower of the record has followed it, as every follower \
          says it at its health port (WEAVER.md § Health, SMELTER.md § \
          Health)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "sweep",
             Author.schema
               ~description:
                 "The latest sweep's phase: `pending` before its stream first \
                  opens, `running`, `done`, or `due` where the record could \
                  not be listed and the sweep is tried again."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "pending";
                   String_literal "running";
                   String_literal "done";
                   String_literal "due";
                 ]
               () );
           ( "stopped",
             Author.schema
               ~description:
                 "How many resources' logs a failed taking has stopped until \
                  the next sweep."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "refused",
             Author.schema
               ~description:
                 "How many events it refused as recorded since it started."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "streamDrops",
             Author.schema
               ~description:
                 "How many times its stream has dropped since it started."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "sweep"; "stopped"; "refused"; "streamDrops" ]
       ~additional_properties:(Boolean_schema false) ())
