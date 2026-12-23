open Xynolog_protocol_schema

let v =
  Author.component "ResourceOrigin"
    (Author.schema
       ~description:
         "The address a resource came from, and how that address was learned. \
          A whole page and a passage of it have the same one: nothing here \
          says which the resource is. It is the word of whoever yielded the \
          resource: the knowledge base records it and does not check it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "address",
             Author.schema
               ~description:
                 "Where the content was: any absolute URI, a web page's \
                  (`https:`) or a mail message's (`message:`) among them. A \
                  reader makes a link of it only when it knows the scheme to \
                  be safe to open."
               ~type_:[ String ] ~format:Uri () );
           ("learned", Author.schema ~ref_:(Author.ref Origin_learned.v) ());
         ]
       ~required:[ "address"; "learned" ]
       ~additional_properties:(Boolean_schema false) ())
