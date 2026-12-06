open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Browser"
    (Author.schema ~title:"Browser"
       ~description:
         "The shared Browser: one viewer for every knowledge base the machine \
          reaches. It belongs to no knowledge base, so its document is kept in \
          the launcher's state home, in `stack/browser.yaml`, not in a \
          knowledge base's repository."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ] ~const:(String_literal "Browser")
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema ~description:"How the Browser runs."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                   ("resources", Author.schema ~ref_:(Author.ref Resources.v) ());
                   ( "port",
                     Author.schema
                       ~description:
                         "The port the Browser is published on, on this \
                          machine's loopback: where a person opens it, and the \
                          origin the issuer's realm allows its sign-in from."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
                 ]
               ~required:[ "image"; "resources"; "port" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
