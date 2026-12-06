open Xynolog_protocol_schema

let v =
  Author.component "ResourceErrorEvent"
    (Author.schema
       ~description:
         "A client-local notice that a command on a resource failed, for a UI \
          to show: the payload of `mark:create-error`, `mark:delete-error` and \
          `bind:body-error`. Emitted by the caller that awaited the command, \
          which knows whose command failed on which resource. The `*-failed` \
          wire replies are correlation plumbing and are not for this."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource the command addressed." () );
           ( "message",
             Author.schema ~description:"Human-readable error message."
               ~type_:[ String ] () );
         ]
       ~required:[ "resourceId"; "message" ]
       ())
