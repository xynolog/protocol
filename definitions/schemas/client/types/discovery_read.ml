open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryRead"
    (Author.schema ~title:"DiscoveryRead"
       ~description:
         "What one read of a launcher's discovery document gave: a \
          DiscoveryState's absent or managed, or that nothing changed since \
          the last read. Told apart by `kind`, as DiscoveryState's are."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Discovery_absent.v) ();
           Author.schema ~ref_:(Author.ref Discovery_managed.v) ();
           Author.schema ~ref_:(Author.ref Discovery_unchanged.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("absent", Discovery_absent.v);
                ("managed", Discovery_managed.v);
                ("unchanged", Discovery_unchanged.v);
              ]
            "kind")
       ())
