open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Metadata"
    (Author.schema ~title:"Metadata"
       ~description:
         "What names a document, as Kubernetes names an object. Documents \
          refer to one another by `name`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "The document's name: lower-case letters, digits and `-`, \
                  beginning and ending with a letter or digit. It names the \
                  document, never the knowledge base."
               ~type_:[ String ] ~max_length:63
               ~pattern:"^[a-z0-9]([-a-z0-9]*[a-z0-9])?$" () );
           ( "namespace",
             Author.schema
               ~description:
                 "The Kubernetes namespace the document belongs in. The \
                  launcher reads none."
               ~type_:[ String ] ~max_length:63
               ~pattern:"^[a-z0-9]([-a-z0-9]*[a-z0-9])?$" () );
           ( "labels",
             Author.schema
               ~description:"Kubernetes labels. The launcher reads none."
               ~type_:[ Object ]
               ~additional_properties:(Author.schema ~type_:[ String ] ())
               () );
           ( "annotations",
             Author.schema
               ~description:"Kubernetes annotations. The launcher reads none."
               ~type_:[ Object ]
               ~additional_properties:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "name" ] ~additional_properties:(Boolean_schema false) ())
