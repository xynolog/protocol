open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "RepresentationNotFound"
    (Author.schema
       ~description:
         "The Archivist's 404 for a resource's bytes: an ErrorResponse whose \
          `code` says which half of the lookup failed — `resource` when the \
          record holds no such resource, `representation` when it holds the \
          resource but not its bytes, or no representation with the checksum \
          asked for. Each reader answers the two differently."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Error_response.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "code",
                   Author.schema ~type_:[ String ]
                     ~enum:
                       [
                         String_literal "resource";
                         String_literal "representation";
                       ]
                     () );
               ]
             ~required:[ "code" ] ();
         ]
       ())
