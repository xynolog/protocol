open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryState"
    (Author.schema ~title:"DiscoveryState"
       ~description:
         "What a launcher's discovery document says, told apart by `kind`: no \
          launcher was found, or the knowledge bases one manages. A launcher \
          that manages none is not an absent one."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Discovery_absent.v) ();
           Author.schema ~ref_:(Author.ref Discovery_managed.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("absent", Discovery_absent.v); ("managed", Discovery_managed.v);
              ]
            "kind")
       ())
