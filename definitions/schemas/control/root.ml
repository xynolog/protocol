open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Root"
    (Author.schema ~title:"Root"
       ~description:
         "One knowledge base this machine knows: a local clone that is \
          registered or has a stack recorded here, or a codespace stack \
          recorded here. Registration, the directory, the stack and the \
          forward are separate facts, each stated as it is. Told apart by \
          `placement`, a KbPlacement: a local root names its clone's path, and \
          a codespace root its repository and codespace."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Local_root.v) ();
           Author.schema ~ref_:(Author.ref Codespace_root.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [ ("local", Local_root.v); ("codespace", Codespace_root.v) ]
            "placement")
       ())
