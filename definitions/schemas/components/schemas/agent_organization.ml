open Xynolog_protocol_schema

let v =
  Author.component "AgentOrganization"
    (Author.schema
       ~description:"An organization — the Organization branch of Agent."
       ~type_:[ Object ]
       ~properties:
         [
           ( "@type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "Organization" ]
               () );
           ("@id", Author.schema ~type_:[ String ] ~format:Uri ());
           ("name", Author.schema ~type_:[ String ] ());
           ("homepage", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "@type"; "name" ]
       ~additional_properties:(Boolean_schema true) ())
