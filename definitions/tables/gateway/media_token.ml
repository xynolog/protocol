open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Gateway_media_token

let v =
  Author.table "gateway" "media-token" ~stamp
    {
      comment =
        "The media token (the `mediaToken` scheme of the gateway's document): \
         what `POST /api/tokens/media` answers, and the one credential `GET \
         /api/resources/{id}` takes in its `token` query parameter. It is a \
         JSON Web Token with `header`, signed by HS256 with the first key of \
         the gateway's `JWT_SECRET` ring, which signs nothing else; it is \
         accepted under any key of the ring. Its claims are `claims`, with \
         `{domain}` the domain the gateway's document names, `{resourceId}` \
         the resource it was asked for and `{checksum}` the checksum of the \
         one file of it that it was asked for, and `iat`, the second it was \
         minted, and `exp`, `lifetimeSeconds` later. The gateway accepts one \
         with no leeway on `exp`, whose `purpose`, `iss`, `sub` and `checksum` \
         are these, `sub` the resource the path names and `checksum` the one \
         the query names; anything else is refused \
         (definitions/tables/gateway/messages.ml, `refused-media-token`), and \
         anywhere else a media token is no credential.";
      header = ();
      claims = ();
      lifetime_seconds = 3600;
    }
