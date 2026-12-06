open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Runner"
    (Author.schema ~title:"Runner"
       ~description:
         "Who runs a daemon: the launcher, from `image` with `resources`, or \
          somebody else, reached at `external`. Exactly one of the two."
       ~type_:[ Object ]
       ~one_of:
         [
           Author.schema ~required:[ "image"; "resources" ]
             ~not_:(Author.schema ~required:[ "external" ] ())
             ();
           Author.schema ~required:[ "external" ]
             ~not_:
               (Author.schema
                  ~any_of:
                    [
                      Author.schema ~required:[ "image" ] ();
                      Author.schema ~required:[ "resources" ] ();
                    ]
                  ())
             ();
         ]
       ())
