open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourceOpenEvent"
    (Author.schema
       ~description:
         "Domain intent to open a resource in the viewer: emitted locally by \
          in-app link handlers and remotely by another participant or a \
          script; the viewer translates it to host routing (nav:push), which \
          never crosses the wire. Deliberately not named 'navigate' — that \
          word and the nav:* prefix belong to the host-local framework layer."
       ~type_:[ Object ]
       ~properties:
         [ ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ()) ]
       ~required:[ "resourceId" ] ())
