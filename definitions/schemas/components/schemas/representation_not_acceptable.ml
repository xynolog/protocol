open Xynolog_protocol_schema

let codes = [ "not-yet"; "no-such-type" ]

let v =
  Author.component "RepresentationNotAcceptable"
    (Author.schema
       ~description:
         "The 406 of a read of a resource's bytes: an ErrorResponse whose \
          `code` says why none of the resource's representations is of a media \
          type the read's `Accept` allows, and so whether to come back.\n\n\
          `not-yet` — an anchored text would do, the resource's display is of \
          a type whose text is derived by reading it, and nobody has added a \
          text read from its present bytes. The same read is answered once \
          somebody has.\n\n\
          `no-such-type` — the resource has nothing the read allows, and no \
          text to wait for."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Error_response.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "code",
                   Author.schema ~type_:[ String ]
                     ~enum:
                       (List.map (fun code -> Schema.String_literal code) codes)
                     () );
               ]
             ~required:[ "code" ] ();
         ]
       ())
