open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourceViewedEvent"
    (Author.schema
       ~description:
         "REPORT that a resource has loaded in a viewer — emitted on arrival \
          by ANY means: a followed cue, an in-app link, the back button, a \
          typed URL. Deliberately distinct from the imperative \
          browse:resource-open: drive and report never share a channel, or the \
          driver hears its own commands and one viewer's arrival steers \
          another's page."
       ~type_:[ Object ]
       ~properties:
         [ ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ()) ]
       ~required:[ "resourceId" ] ())
