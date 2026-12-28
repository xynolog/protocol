open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Gateway_response_headers

let v =
  Author.table "gateway" "response-headers" ~stamp
    {
      comment =
        "The headers the gateway puts on every response it sends \
         (TRANSPORT-HTTP.md § Every response): on every route, whatever its \
         status, a success, an error, bytes and a stream alike. `every` is \
         each header every response carries, with its value, exactly: the \
         security headers, and CORS that is open to every origin and lets its \
         pages read each header an answer is declared to carry \
         (`Access-Control-Expose-Headers`: a browser hides from them all but \
         the few it shows to any page). `requestId` is the header that names \
         the request: a new UUID for each request, in lower case with hyphens, \
         which each line the gateway logs while it answers the request carries \
         as its `requestId` \
         (definitions/tables/service_telemetry/log_lines.ml). `absent` is each \
         header no response carries: the API is bearer-only, so no origin can \
         ride a browser's ambient credentials. `preflight` is how the gateway \
         answers an `OPTIONS` request, before it routes it and whatever its \
         path: with its `status` and no body, every header of `every` and \
         `requestId`, each of its `headers`, and, when the request carries the \
         header an `echoes` entry names, that entry's header with the request \
         header's value, and then a `Vary` of `vary`.";
      every =
        [
          { name = "Access-Control-Allow-Origin"; value = "*" };
          {
            name = "Access-Control-Expose-Headers";
            value =
              "Accept-Ranges, Content-Location, Content-Range, Link, \
               Retry-After, Vary, WWW-Authenticate, X-Request-ID";
          };
          { name = "X-Frame-Options"; value = "DENY" };
          { name = "X-Content-Type-Options"; value = "nosniff" };
          {
            name = "Strict-Transport-Security";
            value = "max-age=31536000; includeSubDomains";
          };
          {
            name = "Content-Security-Policy";
            value =
              "default-src 'none'; frame-ancestors 'none'; base-uri 'none'; \
               form-action 'none'";
          };
          { name = "X-XSS-Protection"; value = "1; mode=block" };
          { name = "Referrer-Policy"; value = "no-referrer" };
          {
            name = "Permissions-Policy";
            value =
              "camera=(), geolocation=(), microphone=(), payment=(), usb=(), \
               interest-cohort=()";
          };
        ];
      request_id = "X-Request-ID";
      absent = [ "Access-Control-Allow-Credentials" ];
      preflight =
        {
          status = 204;
          headers =
            [
              {
                name = "Access-Control-Allow-Methods";
                value = "GET,HEAD,PUT,POST,DELETE,PATCH";
              };
            ];
          echoes =
            [
              {
                name = "Access-Control-Allow-Headers";
                of_ = "Access-Control-Request-Headers";
              };
            ];
          vary = "Access-Control-Request-Headers";
        };
    }
